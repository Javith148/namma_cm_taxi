<?php

namespace App\Http\Controllers\api;

use App\Http\Controllers\Controller;
use App\Models\NammaDriverRegister;
use App\Models\NammaRide;
use App\Models\NammaUserRegister;
use App\Services\JwtService;
use Illuminate\Http\Request;
use Illuminate\Support\Facades\Validator;

class RideController extends Controller
{
    /**
     * Standardize vehicle category / ID into slug: auto, bike, mini, sedan, suv
     */
    private function normalizeVehicleSlug(?string $input): string
    {
        $val = strtolower(trim($input ?? ''));
        if (str_contains($val, 'auto') || str_contains($val, 'rickshaw')) {
            return 'auto';
        }
        if (str_contains($val, 'bike') || str_contains($val, 'moto') || str_contains($val, 'two')) {
            return 'bike';
        }
        if (str_contains($val, 'suv') || str_contains($val, 'xl') || str_contains($val, 'innova')) {
            return 'suv';
        }
        if (str_contains($val, 'sedan') || str_contains($val, 'prime_sedan') || str_contains($val, 'dzire')) {
            return 'sedan';
        }
        return 'mini';
    }

    /**
     * Haversine great-circle distance in kilometers
     */
    private function haversineKm(float $lat1, float $lng1, float $lat2, float $lng2): float
    {
        $earthRadiusKm = 6371.0;
        $dLat = deg2rad($lat2 - $lat1);
        $dLng = deg2rad($lng2 - $lng1);
        $a = sin($dLat / 2) * sin($dLat / 2) +
            cos(deg2rad($lat1)) * cos(deg2rad($lat2)) *
            sin($dLng / 2) * sin($dLng / 2);
        $c = 2 * atan2(sqrt($a), sqrt(1 - $a));
        return round($earthRadiusKm * $c, 2);
    }

    /**
     * Resolve authenticated driver from Bearer JWT, driver_id, phone, or X-Driver-Phone
     */
    private function resolveDriver(Request $request): ?NammaDriverRegister
    {
        $token = JwtService::getBearerTokenFromHeader($request->header('Authorization'));
        if ($token) {
            $decoded = JwtService::decodeToken($token);
            if ($decoded && isset($decoded->sub)) {
                $driver = NammaDriverRegister::find($decoded->sub);
                if ($driver) return $driver;
            }
        }

        $driverId = $request->input('driver_id') ?? $request->query('driver_id');
        if (!empty($driverId)) {
            $driver = NammaDriverRegister::where('driver_id', $driverId)
                ->orWhere('id', $driverId)
                ->first();
            if ($driver) return $driver;
        }

        $phone = $request->input('phone')
            ?? $request->query('phone')
            ?? $request->header('X-Driver-Phone');
        if (!empty($phone)) {
            $digits = preg_replace('/\D/', '', $phone);
            $last10 = strlen($digits) >= 10 ? substr($digits, -10) : $digits;
            if (!empty($last10)) {
                $driver = NammaDriverRegister::where('phone', $last10)
                    ->orWhere('phone', 'LIKE', "%$last10%")
                    ->first();
                if ($driver) return $driver;
            }
        }

        return null;
    }

    /**
     * Find nearest online approved driver matching vehicle type within 5 km radius
     * Returns ['driver' => NammaDriverRegister, 'distance_km' => float] or null
     */
    private function findNearestMatchingDriver(
        float $pickupLat,
        float $pickupLng,
        string $vehicleSlug,
        array $excludeDriverIds = [],
        float $radiusKm = 5.0
    ): ?array {
        $busyDriverIds = NammaRide::whereIn('status', ['accepted', 'arrived', 'started'])
            ->whereNotNull('driver_id')
            ->pluck('driver_id')
            ->toArray();

        $excluded = array_unique(array_merge($excludeDriverIds, $busyDriverIds));

        $onlineDrivers = NammaDriverRegister::where('is_online', true)
            ->where('account_status', 'approved')
            ->whereNotNull('current_lat')
            ->whereNotNull('current_lng')
            ->get();

        $candidates = [];
        foreach ($onlineDrivers as $d) {
            $drvKey = $d->driver_id ?? (string) $d->id;
            if (in_array($drvKey, $excluded, true) || in_array((string) $d->id, $excluded, true)) {
                continue;
            }

            if ($d->vehicle_type_slug !== $vehicleSlug) {
                continue;
            }

            $distKm = $this->haversineKm(
                $pickupLat,
                $pickupLng,
                (float) $d->current_lat,
                (float) $d->current_lng
            );

            if ($distKm <= $radiusKm) {
                $candidates[] = [
                    'driver'      => $d,
                    'distance_km' => $distKm,
                ];
            }
        }

        if (empty($candidates)) {
            return null;
        }

        usort($candidates, fn($a, $b) => $a['distance_km'] <=> $b['distance_km']);
        return $candidates[0];
    }

    /**
     * 1. Book a Ride (User App)
     * POST /api/rides/book
     */
    public function bookRide(Request $request)
    {
        $validator = Validator::make($request->all(), [
            'pickup_address'   => 'required|string',
            'drop_address'     => 'required|string',
            'pickup_lat'       => 'required|numeric',
            'pickup_lng'       => 'required|numeric',
            'drop_lat'         => 'required|numeric',
            'drop_lng'         => 'required|numeric',
            'vehicle_category' => 'required|string',
            'fare_amount'      => 'required|numeric|min:0',
        ]);

        if ($validator->fails()) {
            return response()->json([
                'status'  => false,
                'message' => $validator->errors()->first(),
                'errors'  => $validator->errors(),
            ], 422);
        }

        // Resolve user details from JWT / phone / payload
        $userName = trim($request->input('user_name', 'Namma Passenger'));
        $userPhone = trim($request->input('user_phone', ''));
        $token = JwtService::getBearerTokenFromHeader($request->header('Authorization'));
        if ($token) {
            $decoded = JwtService::decodeToken($token);
            if ($decoded && isset($decoded->sub)) {
                $user = NammaUserRegister::find($decoded->sub);
                if ($user) {
                    $userName = $user->name;
                    $userPhone = $user->phone;
                }
            }
        }
        if (empty($userPhone) && $request->header('X-User-Phone')) {
            $userPhone = trim($request->header('X-User-Phone'));
        }
        if (empty($userPhone)) {
            $userPhone = '0000000000';
        }

        $vehicleSlug = $this->normalizeVehicleSlug(
            $request->input('vehicle_id', $request->input('vehicle_category'))
        );

        $pickupLat = (float) $request->pickup_lat;
        $pickupLng = (float) $request->pickup_lng;
        $dropLat = (float) $request->drop_lat;
        $dropLng = (float) $request->drop_lng;

        $distanceKm = $request->filled('distance_km')
            ? (float) $request->distance_km
            : max(0.5, $this->haversineKm($pickupLat, $pickupLng, $dropLat, $dropLng));

        // Cancel any lingering 'searching' rides for this same phone so user only has 1 active search
        NammaRide::where('user_phone', $userPhone)
            ->where('status', 'searching')
            ->update(['status' => 'cancelled']);

        $otp = (string) random_int(1000, 9999);
        $lastId = NammaRide::max('id') ?? 0;
        $bookingId = 'BK-' . (1001 + $lastId);

        // Search for nearest online matching driver within 5 km radius
        $match = $this->findNearestMatchingDriver($pickupLat, $pickupLng, $vehicleSlug, [], 5.0);
        $offeredDriverId = $match ? ($match['driver']->driver_id ?? (string) $match['driver']->id) : null;

        $ride = NammaRide::create([
            'booking_id'          => $bookingId,
            'user_name'           => $userName,
            'user_phone'          => $userPhone,
            'offered_driver_id'   => $offeredDriverId,
            'rejected_driver_ids' => json_encode([]),
            'otp'                 => $otp,
            'pickup_address'      => trim($request->pickup_address),
            'pickup_lat'          => $pickupLat,
            'pickup_lng'          => $pickupLng,
            'drop_address'        => trim($request->drop_address),
            'drop_lat'            => $dropLat,
            'drop_lng'            => $dropLng,
            'vehicle_category'    => trim($request->vehicle_category),
            'vehicle_type_slug'   => $vehicleSlug,
            'fare_amount'         => (float) $request->fare_amount,
            'distance_km'         => $distanceKm,
            'payment_method'      => $request->input('payment_method', 'UPI'),
            'payment_status'      => 'pending',
            'status'              => 'searching',
        ]);

        return response()->json([
            'status'               => true,
            'message'              => $match
                ? 'Ride request sent to nearest matching driver within 5 km!'
                : 'Searching for nearby online drivers within 5 km...',
            'driver_found_nearby'  => $match !== null,
            'offered_distance_km'  => $match ? $match['distance_km'] : null,
            'data'                 => $ride,
        ], 201);
    }

    /**
     * 2. Poll Live Ride Status & Driver Telemetry (User App)
     * GET /api/rides/{bookingId}/status
     */
    public function rideStatus($bookingId)
    {
        $ride = NammaRide::where('booking_id', $bookingId)
            ->orWhere('id', $bookingId)
            ->first();

        if (!$ride) {
            return response()->json([
                'status'  => false,
                'message' => 'Ride not found.',
            ], 404);
        }

        // If still searching and no driver is currently offered, look again within 5km radius
        if ($ride->status === 'searching' && empty($ride->offered_driver_id)) {
            $rejected = json_decode($ride->rejected_driver_ids ?? '[]', true) ?: [];
            $match = $this->findNearestMatchingDriver(
                (float) $ride->pickup_lat,
                (float) $ride->pickup_lng,
                $ride->vehicle_type_slug ?? $this->normalizeVehicleSlug($ride->vehicle_category),
                $rejected,
                5.0
            );
            if ($match) {
                $ride->offered_driver_id = $match['driver']->driver_id ?? (string) $match['driver']->id;
                $ride->save();
            }
        }

        $driverInfo = null;
        if (!empty($ride->driver_id)) {
            $driver = NammaDriverRegister::where('driver_id', $ride->driver_id)
                ->orWhere('id', $ride->driver_id)
                ->first();
            if ($driver) {
                $photoUrl = null;
                if (!empty($driver->profile_photo_path)) {
                    $raw = $driver->profile_photo_path;
                    $photoUrl = str_starts_with($raw, 'http') ? $raw : url(ltrim($raw, '/'));
                }

                $driverInfo = [
                    'driver_id'        => $driver->driver_id ?? "DRV-TN-{$driver->id}",
                    'name'             => $driver->name,
                    'phone'            => $driver->phone,
                    'photo'            => $photoUrl,
                    'profile_photo'    => $photoUrl,
                    'vehicle_category' => $driver->vehicle_category,
                    'vehicle_type'     => $driver->vehicle_type_slug,
                    'vehicle_model'    => $driver->vehicle_model,
                    'vehicle_number'   => $driver->vehicle_number,
                    'rating'           => (float) $driver->rating,
                    'current_lat'      => $driver->current_lat ? (float) $driver->current_lat : null,
                    'current_lng'      => $driver->current_lng ? (float) $driver->current_lng : null,
                    'heading'          => (float) ($driver->heading ?? 0),
                    'speed'            => (float) ($driver->speed ?? 0),
                ];
            }
        }

        return response()->json([
            'status' => true,
            'data'   => [
                'id'                => $ride->id,
                'booking_id'        => $ride->booking_id,
                'status'            => $ride->status,
                'otp'               => $ride->otp,
                'pickup_address'    => $ride->pickup_address,
                'pickup_lat'        => (float) $ride->pickup_lat,
                'pickup_lng'        => (float) $ride->pickup_lng,
                'drop_address'      => $ride->drop_address,
                'drop_lat'          => (float) $ride->drop_lat,
                'drop_lng'          => (float) $ride->drop_lng,
                'vehicle_category'  => $ride->vehicle_category,
                'vehicle_type_slug' => $ride->vehicle_type_slug,
                'fare_amount'       => (float) $ride->fare_amount,
                'distance_km'       => (float) $ride->distance_km,
                'payment_method'    => $ride->payment_method,
                'payment_status'    => $ride->payment_status,
                'driver'            => $driverInfo,
                'offered_driver_id' => $ride->offered_driver_id,
            ],
        ], 200);
    }

    /**
     * 3. Cancel Ride (User or Driver)
     * POST /api/rides/{bookingId}/cancel
     */
    public function cancelRide($bookingId)
    {
        $ride = NammaRide::where('booking_id', $bookingId)
            ->orWhere('id', $bookingId)
            ->first();

        if (!$ride) {
            return response()->json(['status' => false, 'message' => 'Ride not found.'], 404);
        }

        $ride->status = 'cancelled';
        $ride->offered_driver_id = null;
        $ride->save();

        return response()->json([
            'status'  => true,
            'message' => 'Ride cancelled successfully.',
            'data'    => $ride,
        ], 200);
    }

    /**
     * 4. Poll Incoming Ride Requests for Online Driver (5km radius + matching vehicle)
     * GET /api/driver/rides/incoming
     */
    public function pollIncomingRides(Request $request)
    {
        $driver = $this->resolveDriver($request);
        if (!$driver) {
            return response()->json(['status' => false, 'message' => 'Driver not authenticated.'], 401);
        }

        if (!$driver->is_online || $driver->account_status !== 'approved') {
            return response()->json(['status' => true, 'has_ride' => false, 'data' => null], 200);
        }

        $drvKey = $driver->driver_id ?? (string) $driver->id;

        // First check if driver already has an active ongoing ride (accepted/arrived/started)
        $activeRide = NammaRide::where('driver_id', $drvKey)
            ->whereIn('status', ['accepted', 'arrived', 'started'])
            ->latest()
            ->first();

        if ($activeRide) {
            return response()->json([
                'status'   => true,
                'has_ride' => true,
                'is_active'=> true,
                'data'     => $this->formatRideForDriver($activeRide, $driver),
            ], 200);
        }

        // Check searching rides already offered directly to this driver
        $offeredRide = NammaRide::where('status', 'searching')
            ->where('offered_driver_id', $drvKey)
            ->latest()
            ->first();

        if ($offeredRide) {
            return response()->json([
                'status'   => true,
                'has_ride' => true,
                'is_active'=> false,
                'data'     => $this->formatRideForDriver($offeredRide, $driver),
            ], 200);
        }

        // Otherwise check unassigned searching rides matching this driver's vehicle type within 5 km
        if ($driver->current_lat !== null && $driver->current_lng !== null) {
            $searchingRides = NammaRide::where('status', 'searching')
                ->whereNull('offered_driver_id')
                ->where('vehicle_type_slug', $driver->vehicle_type_slug)
                ->oldest()
                ->get();

            foreach ($searchingRides as $candidateRide) {
                $rejected = json_decode($candidateRide->rejected_driver_ids ?? '[]', true) ?: [];
                if (in_array($drvKey, $rejected, true) || in_array((string) $driver->id, $rejected, true)) {
                    continue;
                }
                if ($candidateRide->pickup_lat === null || $candidateRide->pickup_lng === null) {
                    continue;
                }
                $distKm = $this->haversineKm(
                    (float) $driver->current_lat,
                    (float) $driver->current_lng,
                    (float) $candidateRide->pickup_lat,
                    (float) $candidateRide->pickup_lng
                );
                if ($distKm <= 5.0) {
                    $candidateRide->offered_driver_id = $drvKey;
                    $candidateRide->save();
                    return response()->json([
                        'status'   => true,
                        'has_ride' => true,
                        'is_active'=> false,
                        'data'     => $this->formatRideForDriver($candidateRide, $driver),
                    ], 200);
                }
            }
        }

        return response()->json(['status' => true, 'has_ride' => false, 'data' => null], 200);
    }

    private function formatRideForDriver(NammaRide $ride, NammaDriverRegister $driver): array
    {
        $pickupDist = 0.8;
        if ($driver->current_lat !== null && $driver->current_lng !== null && $ride->pickup_lat !== null) {
            $pickupDist = max(0.1, $this->haversineKm(
                (float) $driver->current_lat,
                (float) $driver->current_lng,
                (float) $ride->pickup_lat,
                (float) $ride->pickup_lng
            ));
        }

        return [
            'id'                 => $ride->id,
            'booking_id'         => $ride->booking_id,
            'user_name'          => $ride->user_name,
            'user_phone'         => $ride->user_phone,
            'pickup_address'     => $ride->pickup_address,
            'pickup_lat'         => (float) $ride->pickup_lat,
            'pickup_lng'         => (float) $ride->pickup_lng,
            'drop_address'       => $ride->drop_address,
            'drop_lat'           => (float) $ride->drop_lat,
            'drop_lng'           => (float) $ride->drop_lng,
            'distance_km'        => (float) $ride->distance_km,
            'pickup_distance_km' => $pickupDist,
            'pickup_eta_mins'    => max(1, (int) ceil(($pickupDist / 25) * 60)),
            'fare_amount'        => (float) $ride->fare_amount,
            'payment_method'     => $ride->payment_method,
            'vehicle_category'   => $ride->vehicle_category,
            'status'             => $ride->status,
            'created_at'         => $ride->created_at ? $ride->created_at->toIso8601String() : null,
        ];
    }

    /**
     * 5. Driver Accepts Ride (Swipe Left to Accept)
     * POST /api/driver/rides/accept
     */
    public function acceptRide(Request $request)
    {
        $driver = $this->resolveDriver($request);
        if (!$driver) {
            return response()->json(['status' => false, 'message' => 'Driver not authenticated.'], 401);
        }

        $rideId = $request->input('booking_id') ?? $request->input('ride_id');
        $ride = NammaRide::where('booking_id', $rideId)->orWhere('id', $rideId)->first();

        if (!$ride) {
            return response()->json(['status' => false, 'message' => 'Ride not found.'], 404);
        }

        if ($ride->status !== 'searching') {
            return response()->json([
                'status'  => false,
                'message' => 'This ride is no longer available.',
            ], 409);
        }

        $drvKey = $driver->driver_id ?? (string) $driver->id;
        $ride->driver_id = $drvKey;
        $ride->driver_name = $driver->name;
        $ride->driver_phone = $driver->phone;
        $ride->offered_driver_id = null;
        $ride->status = 'accepted';
        $ride->accepted_at = now();
        $ride->save();

        return response()->json([
            'status'  => true,
            'message' => 'Ride accepted successfully!',
            'data'    => $this->formatRideForDriver($ride, $driver),
        ], 200);
    }

    /**
     * 6. Driver Declines Ride -> Offer to next nearest online driver within 5km
     * POST /api/driver/rides/decline
     */
    public function declineRide(Request $request)
    {
        $driver = $this->resolveDriver($request);
        $rideId = $request->input('booking_id') ?? $request->input('ride_id');
        $ride = NammaRide::where('booking_id', $rideId)->orWhere('id', $rideId)->first();

        if (!$ride) {
            return response()->json(['status' => false, 'message' => 'Ride not found.'], 404);
        }

        $rejected = json_decode($ride->rejected_driver_ids ?? '[]', true) ?: [];
        if ($driver) {
            $drvKey = $driver->driver_id ?? (string) $driver->id;
            if (!in_array($drvKey, $rejected, true)) {
                $rejected[] = $drvKey;
            }
        }

        $ride->rejected_driver_ids = json_encode($rejected);
        $ride->offered_driver_id = null;

        // Immediately offer to next nearest matching driver if available
        if ($ride->status === 'searching' && $ride->pickup_lat !== null) {
            $next = $this->findNearestMatchingDriver(
                (float) $ride->pickup_lat,
                (float) $ride->pickup_lng,
                $ride->vehicle_type_slug ?? $this->normalizeVehicleSlug($ride->vehicle_category),
                $rejected,
                5.0
            );
            if ($next) {
                $ride->offered_driver_id = $next['driver']->driver_id ?? (string) $next['driver']->id;
            }
        }

        $ride->save();

        return response()->json([
            'status'  => true,
            'message' => 'Ride declined.',
        ], 200);
    }

    /**
     * 7. Driver Marks Arrived at Pickup Location
     * POST /api/driver/rides/arrived
     */
    public function arrivedAtPickup(Request $request)
    {
        $rideId = $request->input('booking_id') ?? $request->input('ride_id');
        $ride = NammaRide::where('booking_id', $rideId)->orWhere('id', $rideId)->first();

        if (!$ride) {
            return response()->json(['status' => false, 'message' => 'Ride not found.'], 404);
        }

        $ride->status = 'arrived';
        $ride->arrived_at = now();
        $ride->save();

        return response()->json([
            'status'  => true,
            'message' => 'Marked arrived at pickup! Ask passenger for 4-digit OTP.',
            'data'    => $ride,
        ], 200);
    }

    /**
     * 8. Verify 4-digit User OTP & Start Ride to Drop Location
     * POST /api/driver/rides/verify-otp
     */
    public function verifyRideOtp(Request $request)
    {
        $rideId = $request->input('booking_id') ?? $request->input('ride_id');
        $otp = trim((string) $request->input('otp', ''));

        $ride = NammaRide::where('booking_id', $rideId)->orWhere('id', $rideId)->first();
        if (!$ride) {
            return response()->json(['status' => false, 'message' => 'Ride not found.'], 404);
        }

        if ($otp !== trim((string) $ride->otp)) {
            return response()->json([
                'status'  => false,
                'message' => 'Invalid OTP. Please ask the passenger for the 4-digit code shown in their app.',
            ], 422);
        }

        $ride->status = 'started';
        $ride->started_at = now();
        $ride->save();

        return response()->json([
            'status'  => true,
            'message' => 'OTP verified! Trip started toward drop location.',
            'data'    => $ride,
        ], 200);
    }

    /**
     * 9. Complete Ride at Drop Location
     * POST /api/driver/rides/complete
     */
    public function completeRide(Request $request)
    {
        $rideId = $request->input('booking_id') ?? $request->input('ride_id');
        $ride = NammaRide::where('booking_id', $rideId)->orWhere('id', $rideId)->first();

        if (!$ride) {
            return response()->json(['status' => false, 'message' => 'Ride not found.'], 404);
        }

        if ($ride->status !== 'completed') {
            $ride->status = 'completed';
            $ride->payment_status = 'completed';
            $ride->completed_at = now();
            $ride->save();

            // Credit driver trip count & wallet balance
            if (!empty($ride->driver_id)) {
                $driver = NammaDriverRegister::where('driver_id', $ride->driver_id)
                    ->orWhere('id', $ride->driver_id)
                    ->first();
                if ($driver) {
                    $driver->total_trips = (int) $driver->total_trips + 1;
                    $driver->wallet_balance = (float) $driver->wallet_balance + (float) $ride->fare_amount;
                    $driver->save();
                }
            }
        }

        return response()->json([
            'status'  => true,
            'message' => 'Ride completed successfully!',
            'data'    => $ride,
        ], 200);
    }

    /**
     * 10. Driver Trip History from MySQL DB
     * GET /api/driver/trips/history
     */
    public function driverTripHistory(Request $request)
    {
        $driver = $this->resolveDriver($request);
        if (!$driver) {
            return response()->json(['status' => true, 'data' => []], 200);
        }

        $drvKey = $driver->driver_id ?? (string) $driver->id;
        $trips = NammaRide::where('driver_id', $drvKey)
            ->where('status', 'completed')
            ->latest()
            ->take(50)
            ->get();

        return response()->json([
            'status' => true,
            'data'   => $trips,
        ], 200);
    }

    /**
     * 11. User Trip History from MySQL DB
     * GET /api/rides/history
     */
    public function userTripHistory(Request $request)
    {
        $phone = $request->query('phone') ?? $request->header('X-User-Phone');
        if (empty($phone)) {
            return response()->json(['status' => true, 'data' => []], 200);
        }

        $digits = preg_replace('/\D/', '', $phone);
        $last10 = strlen($digits) >= 10 ? substr($digits, -10) : $digits;

        $trips = NammaRide::where('user_phone', 'LIKE', "%$last10%")
            ->latest()
            ->take(50)
            ->get();

        return response()->json([
            'status' => true,
            'data'   => $trips,
        ], 200);
    }
}
