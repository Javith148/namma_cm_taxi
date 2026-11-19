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
        if (str_contains($val, 'sedan') || str_contains($val, 'prime') || str_contains($val, 'dzire')) {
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
     * Resolve authenticated driver from driver_id, phone, X-Driver-*, or Bearer JWT
     */
    private function resolveDriver(Request $request): ?NammaDriverRegister
    {
        // 1. Explicit driver_id parameter or header takes highest priority
        $driverId = $request->input('driver_id')
            ?? $request->query('driver_id')
            ?? $request->header('X-Driver-Id');
        if (!empty($driverId)) {
            $driver = NammaDriverRegister::where('driver_id', $driverId)
                ->orWhere('id', $driverId)
                ->first();
            if ($driver) return $driver;
        }

        // 2. Explicit phone parameter or header takes priority
        $phone = $request->input('phone')
            ?? $request->query('phone')
            ?? $request->input('driver_phone')
            ?? $request->query('driver_phone')
            ?? $request->header('X-Driver-Phone');
        if (!empty($phone)) {
            $digits = preg_replace('/\D/', '', $phone);
            $last10 = strlen($digits) >= 10 ? substr($digits, -10) : $digits;
            if (!empty($last10) && strlen($last10) >= 6) {
                $driver = NammaDriverRegister::where('phone', $last10)
                    ->orWhere('phone', 'LIKE', "%$last10%")
                    ->first();
                if ($driver) return $driver;
            }
        }

        // 3. Fallback to Bearer JWT token if no explicit credentials provided
        $token = JwtService::getBearerTokenFromHeader($request->header('Authorization'));
        if ($token) {
            $decoded = JwtService::decodeToken($token);
            if ($decoded) {
                if (isset($decoded->sub)) {
                    $driver = NammaDriverRegister::find($decoded->sub);
                    if ($driver) return $driver;
                }
                if (isset($decoded->phone) && !empty($decoded->phone)) {
                    $digits = preg_replace('/\D/', '', $decoded->phone);
                    $last10 = strlen($digits) >= 10 ? substr($digits, -10) : $digits;
                    if (!empty($last10)) {
                        $driver = NammaDriverRegister::where('phone', 'LIKE', "%$last10%")->first();
                        if ($driver) return $driver;
                    }
                }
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

        $otp = $request->filled('otp') ? trim((string) $request->input('otp')) : (string) random_int(1000, 9999);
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
        $driverQuery = null;
        if (!empty($ride->driver_id)) {
            $driverQuery = NammaDriverRegister::where('driver_id', $ride->driver_id)
                ->orWhere('id', $ride->driver_id);
        } elseif (!empty($ride->driver_phone)) {
            $driverQuery = NammaDriverRegister::where('phone', $ride->driver_phone);
        }

        if ($driverQuery) {
            $driver = $driverQuery->first();
            if ($driver) {
                $photoUrl = null;
                if (!empty($driver->profile_photo_path)) {
                    $raw = trim($driver->profile_photo_path);
                    if (str_starts_with($raw, 'http://') || str_starts_with($raw, 'https://')) {
                        $parsed = parse_url($raw);
                        $path = $parsed['path'] ?? '';
                        if (!empty($path) && isset($parsed['host']) && (str_contains($parsed['host'], 'ngrok') || $parsed['host'] === 'localhost' || $parsed['host'] === '127.0.0.1')) {
                            $photoUrl = url('/' . ltrim($path, '/'));
                        } else {
                            $photoUrl = $raw;
                        }
                    } else {
                        $photoUrl = url('/' . ltrim($raw, '/'));
                    }
                } else {
                    $photoUrl = 'https://ui-avatars.com/api/?name=' . urlencode($driver->name ?? 'Driver') . '&background=DC2626&color=fff&size=256';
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
     * 3b. Update Ride Payment Method (Cash or Online)
     * POST /api/rides/{bookingId}/payment
     */
    public function updateRidePayment($bookingId, Request $request)
    {
        $ride = NammaRide::where('booking_id', $bookingId)
            ->orWhere('id', $bookingId)
            ->first();

        if (!$ride) {
            return response()->json(['status' => false, 'message' => 'Ride not found.'], 404);
        }

        $paymentMethod = $request->input('payment_method', 'Cash');
        $ride->payment_method = $paymentMethod;
        if (strcasecmp($paymentMethod, 'Cash') === 0) {
            $ride->payment_status = 'pending';
        } else {
            $ride->payment_status = 'completed';
        }
        $ride->save();

        return response()->json([
            'status'  => true,
            'message' => 'Payment method updated successfully in database.',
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
            return response()->json([
                'status'          => false,
                'account_status'  => 'deleted',
                'account_deleted' => true,
                'message'         => 'Driver account has been deleted by administrator.',
            ], 200);
        }

        if (!$driver->is_online || $driver->account_status !== 'approved') {
            return response()->json(['status' => true, 'has_ride' => false, 'data' => null], 200);
        }

        $drvKey = $driver->driver_id ?? (string) $driver->id;

        if ($request->query('clean') == '1' || $request->input('clean') == '1') {
            NammaRide::where('driver_id', $drvKey)
                ->whereIn('status', ['accepted', 'arrived', 'started', 'searching'])
                ->update(['status' => 'cancelled']);
        }

        // Check if driver has an active ongoing ride (accepted/arrived/started)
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
            return response()->json([
                'status'          => false,
                'account_status'  => 'deleted',
                'account_deleted' => true,
                'message'         => 'Driver account has been deleted by administrator.',
            ], 200);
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

        // If the ride was already accepted, arrived, or started, driver cancellation cancels the ride
        if (in_array($ride->status, ['accepted', 'arrived', 'started'])) {
            $ride->status = 'cancelled';
            $ride->driver_id = null;
        }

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

        if ($request->filled('payment_method')) {
            $ride->payment_method = trim($request->payment_method);
        }

        if ($ride->status !== 'completed') {
            $ride->status = 'completed';
            $ride->payment_status = 'completed';
            $ride->completed_at = now();
            $ride->save();

            // Credit driver trip count & wallet balance
            $driver = null;
            if (!empty($ride->driver_id)) {
                $driver = NammaDriverRegister::where('driver_id', $ride->driver_id)
                    ->orWhere('id', $ride->driver_id)
                    ->first();
            }
            if (!$driver && !empty($ride->driver_phone)) {
                $cleanP = substr(preg_replace('/\D/', '', $ride->driver_phone), -10);
                $driver = NammaDriverRegister::where('phone', 'LIKE', "%{$cleanP}%")->first();
            }
            if (!$driver && !empty($ride->vehicle_number)) {
                $cleanV = strtoupper(str_replace(' ', '', $ride->vehicle_number));
                $driver = NammaDriverRegister::whereRaw("REPLACE(vehicle_number, ' ', '') = ?", [$cleanV])->first();
            }
            if (!$driver && !empty($ride->driver_name)) {
                $driver = NammaDriverRegister::where('name', $ride->driver_name)->first();
            }
            if (!$driver && $request->filled('phone')) {
                $cleanReq = substr(preg_replace('/\D/', '', $request->phone), -10);
                $driver = NammaDriverRegister::where('phone', 'LIKE', "%{$cleanReq}%")->first();
            }
            if (!$driver) {
                $driver = NammaDriverRegister::first();
            }

            if ($driver) {
                $ride->driver_id = $driver->driver_id ?? (string) $driver->id;
                $ride->driver_phone = $driver->phone;
                $ride->save();

                $actualCompleted = NammaRide::where(function($q) use ($driver) {
                    $q->where('driver_id', $driver->driver_id)
                      ->orWhere('driver_id', (string)$driver->id);
                })->where('status', 'completed')->count();
                $driver->total_trips = max(1, $actualCompleted);

                // ONLY credit digital wallet if collected via Driver QR Scanner or Online/Razorpay. Cash in Hand is NEVER added to digital wallet.
                $isCash = stripos((string) $ride->payment_method, 'cash') !== false;
                $isScannerOrOnline = !$isCash && (
                    stripos((string) $ride->payment_method, 'scanner') !== false ||
                    stripos((string) $ride->payment_method, 'qr') !== false ||
                    stripos((string) $ride->payment_method, 'razorpay') !== false ||
                    stripos((string) $ride->payment_method, 'online') !== false
                );

                if ($isScannerOrOnline) {
                    $driver->wallet_balance = (float) $driver->wallet_balance + (float) $ride->fare_amount;
                }
                $driver->save();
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

        $drvKey = trim($driver->driver_id ?? '');
        $drvIdStr = (string) $driver->id;
        $cleanPhone = substr(preg_replace('/\D/', '', $driver->phone ?? ''), -10);

        $trips = NammaRide::where(function ($q) use ($drvKey, $drvIdStr, $cleanPhone) {
            $q->where(function ($sub) use ($drvKey, $drvIdStr) {
                $hasId = false;
                if (!empty($drvKey)) {
                    $sub->where('driver_id', $drvKey);
                    $hasId = true;
                }
                if (!empty($drvIdStr) && $drvIdStr !== $drvKey) {
                    if ($hasId) {
                        $sub->orWhere('driver_id', $drvIdStr);
                    } else {
                        $sub->where('driver_id', $drvIdStr);
                    }
                }
            });

            // Match by phone ONLY on legacy rides where driver_id is empty or null
            if (!empty($cleanPhone) && strlen($cleanPhone) >= 10) {
                $q->orWhere(function ($sub) use ($cleanPhone) {
                    $sub->where(function ($emptyCheck) {
                        $emptyCheck->whereNull('driver_id')->orWhere('driver_id', '');
                    })->where('driver_phone', 'LIKE', "%{$cleanPhone}%");
                });
            }
        })
        ->whereIn('status', ['started', 'completed'])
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
            $token = JwtService::getBearerTokenFromHeader($request->header('Authorization'));
            if ($token) {
                $decoded = JwtService::decodeToken($token);
                if ($decoded && isset($decoded->phone)) {
                    $phone = $decoded->phone;
                }
            }
        }

        if (empty($phone)) {
            return response()->json(['status' => true, 'data' => []], 200);
        }

        $digits = preg_replace('/\D/', '', $phone);
        $last10 = strlen($digits) >= 10 ? substr($digits, -10) : $digits;

        $trips = NammaRide::where(function ($q) use ($last10, $phone) {
                $q->where('user_phone', 'LIKE', "%$last10%")
                  ->orWhere('user_phone', $phone);
            })
            ->latest()
            ->take(50)
            ->get();

        return response()->json([
            'status' => true,
            'count'  => $trips->count(),
            'data'   => $trips,
        ], 200);
    }

    /**
     * 12. Record / Store Booking History into MySQL DB (Completed Rides & Rentals)
     * POST /api/rides/record
     */
    public function recordBooking(Request $request)
    {
        $bookingId = trim($request->input('booking_id', ''));
        if (empty($bookingId)) {
            $lastId = NammaRide::max('id') ?? 0;
            $bookingId = 'BK-' . (1001 + $lastId);
        }

        $phone = trim($request->input('user_phone', ''));
        if (empty($phone)) {
            $token = JwtService::getBearerTokenFromHeader($request->header('Authorization'));
            if ($token) {
                $decoded = JwtService::decodeToken($token);
                if ($decoded && isset($decoded->phone)) {
                    $phone = $decoded->phone;
                }
            }
        }
        if (empty($phone) && $request->header('X-User-Phone')) {
            $phone = trim($request->header('X-User-Phone'));
        }
        if (empty($phone)) {
            $phone = '0000000000';
        }

        $userName = trim($request->input('user_name', 'Passenger'));

        $ride = NammaRide::where('booking_id', $bookingId)->first();
        if (!$ride) {
            $ride = new NammaRide();
            $ride->booking_id = $bookingId;
            $ride->user_phone = $phone;
            $ride->user_name  = $userName;
            $ride->status     = $request->input('status', 'completed');
            $ride->otp        = (string) random_int(1000, 9999);
        }

        if ($request->filled('user_name')) $ride->user_name = trim($request->user_name);
        if ($request->filled('user_phone')) $ride->user_phone = trim($request->user_phone);
        if ($request->filled('driver_name')) $ride->driver_name = trim($request->driver_name);
        if ($request->filled('driver_phone')) $ride->driver_phone = trim($request->driver_phone);
        if ($request->filled('vehicle_number')) $ride->vehicle_number = trim($request->vehicle_number);
        if ($request->filled('pickup_address')) $ride->pickup_address = trim($request->pickup_address);
        if ($request->filled('drop_address')) $ride->drop_address = trim($request->drop_address);
        if ($request->filled('vehicle_category')) $ride->vehicle_category = trim($request->vehicle_category);
        if ($request->filled('vehicle_type_slug')) $ride->vehicle_type_slug = trim($request->vehicle_type_slug);
        if ($request->filled('fare_amount')) $ride->fare_amount = (float) $request->fare_amount;
        if ($request->filled('distance_km')) $ride->distance_km = (float) $request->distance_km;
        if ($request->filled('payment_method')) $ride->payment_method = trim($request->payment_method);
        if ($request->filled('payment_status')) $ride->payment_status = trim($request->payment_status);
        if ($request->filled('rating')) {
            $ride->rating = (int) $request->rating;
        }
        if ($request->filled('compliments')) {
            $ride->compliments = is_array($request->compliments)
                ? json_encode($request->compliments)
                : (string) $request->compliments;
        }
        if ($request->filled('status')) {
            $ride->status = trim($request->status);
            if (strtolower($ride->status) === 'completed' && empty($ride->completed_at)) {
                $ride->completed_at = now();
            }
        }

        $ride->save();

        // Dynamically associate ride with registered driver in database
        $driver = null;
        if (!empty($ride->driver_phone)) {
            $cleanP = substr(preg_replace('/\D/', '', $ride->driver_phone), -10);
            $driver = NammaDriverRegister::where('phone', 'LIKE', "%{$cleanP}%")->first();
        }
        if (!$driver && !empty($ride->driver_id)) {
            $driver = NammaDriverRegister::where('driver_id', $ride->driver_id)
                ->orWhere('id', $ride->driver_id)
                ->first();
        }
        if (!$driver && !empty($ride->vehicle_number)) {
            $cleanV = strtoupper(str_replace(' ', '', $ride->vehicle_number));
            $driver = NammaDriverRegister::whereRaw("REPLACE(vehicle_number, ' ', '') = ?", [$cleanV])->first();
        }
        if (!$driver && !empty($ride->driver_name)) {
            $driver = NammaDriverRegister::where('name', $ride->driver_name)->first();
        }
        if (!$driver) {
            $driver = NammaDriverRegister::first();
        }

        if ($driver) {
            $ride->driver_id = $driver->driver_id ?? (string) $driver->id;
            $ride->driver_phone = $driver->phone;
            if (empty($ride->driver_name)) $ride->driver_name = $driver->name;
            if (empty($ride->vehicle_number)) $ride->vehicle_number = $driver->vehicle_number;
            $ride->save();

            // Credit driver trip & wallet balance if ride is completed
            if (strtolower($ride->status) === 'completed' && $ride->fare_amount > 0) {
                $actualCompleted = NammaRide::where(function($q) use ($driver) {
                    $q->where('driver_id', $driver->driver_id)
                      ->orWhere('driver_id', (string)$driver->id);
                })->where('status', 'completed')->count();
                $driver->total_trips = max(1, $actualCompleted);
                $isCash = stripos((string) $ride->payment_method, 'cash') !== false;
                $isScannerOrOnline = !$isCash && (
                    stripos((string) $ride->payment_method, 'scanner') !== false ||
                    stripos((string) $ride->payment_method, 'qr') !== false ||
                    stripos((string) $ride->payment_method, 'razorpay') !== false ||
                    stripos((string) $ride->payment_method, 'online') !== false
                );
                if ($isScannerOrOnline) {
                    $driver->wallet_balance = (float) $driver->wallet_balance + (float) $ride->fare_amount;
                }
                $driver->save();
            }

            // Dynamically recalculate driver average rating in database
            if ($request->filled('rating')) {
                $cleanPhone = substr(preg_replace('/\D/', '', $driver->phone), -10);
                $avgRating = NammaRide::where(function ($q) use ($driver, $cleanPhone) {
                    $q->where('driver_phone', 'LIKE', "%{$cleanPhone}%")
                      ->orWhere('driver_id', $driver->driver_id)
                      ->orWhere('driver_id', (string) $driver->id);
                })->whereNotNull('rating')->avg('rating');

                if ($avgRating) {
                    $driver->rating = round((float) $avgRating, 1);
                    $driver->save();
                }
            }
        }

        return response()->json([
            'status'  => true,
            'message' => 'Booking history recorded in database successfully!',
            'data'    => $ride,
        ], 200);
    }

    /**
     * 10. Driver Ratings & Passenger Reviews
     * GET /api/driver/ratings
     */
    public function driverRatings(Request $request)
    {
        $driver = $this->resolveDriver($request);
        if (!$driver) {
            return response()->json([
                'status' => true,
                'data'   => [
                    'rating'        => 5.0,
                    'total_reviews' => 0,
                    'breakdown'     => [
                        '5' => ['count' => 0, 'percentage' => 100],
                        '4' => ['count' => 0, 'percentage' => 0],
                        '3' => ['count' => 0, 'percentage' => 0],
                        '2' => ['count' => 0, 'percentage' => 0],
                        '1' => ['count' => 0, 'percentage' => 0],
                    ],
                    'compliments'   => [],
                    'reviews'       => [],
                ],
            ], 200);
        }

        $drvKey = trim($driver->driver_id ?? '');
        $drvIdStr = (string) $driver->id;
        $cleanPhone = substr(preg_replace('/\D/', '', $driver->phone ?? ''), -10);

        // Query rides strictly for this driver with rating
        $ridesQuery = NammaRide::where(function ($q) use ($drvKey, $drvIdStr, $cleanPhone) {
            $q->where(function ($sub) use ($drvKey, $drvIdStr) {
                $hasId = false;
                if (!empty($drvKey)) {
                    $sub->where('driver_id', $drvKey);
                    $hasId = true;
                }
                if (!empty($drvIdStr) && $drvIdStr !== $drvKey) {
                    if ($hasId) {
                        $sub->orWhere('driver_id', $drvIdStr);
                    } else {
                        $sub->where('driver_id', $drvIdStr);
                    }
                }
            });

            // Match by phone ONLY on legacy rides where driver_id is empty or null
            if (!empty($cleanPhone) && strlen($cleanPhone) >= 10) {
                $q->orWhere(function ($sub) use ($cleanPhone) {
                    $sub->where(function ($emptyCheck) {
                        $emptyCheck->whereNull('driver_id')->orWhere('driver_id', '');
                    })->where('driver_phone', 'LIKE', "%{$cleanPhone}%");
                });
            }
        });

        $ratedRides = (clone $ridesQuery)->whereNotNull('rating')->orderBy('id', 'desc')->get();
        $totalReviews = $ratedRides->count();

        $avgRating = $totalReviews > 0
            ? round((float) $ratedRides->avg('rating'), 1)
            : (float) ($driver->rating ?? 5.0);

        // Breakdown counts for 1-5 stars
        $breakdown = [];
        for ($s = 5; $s >= 1; $s--) {
            $cnt = $ratedRides->where('rating', $s)->count();
            $pct = $totalReviews > 0 ? (int) round(($cnt / $totalReviews) * 100) : ($s === 5 ? 100 : 0);
            $breakdown[(string) $s] = [
                'count'      => $cnt,
                'percentage' => $pct,
            ];
        }

        // Compliments aggregation
        $complimentsMap = [];
        foreach ($ratedRides as $r) {
            if (!empty($r->compliments)) {
                $comps = [];
                if (is_array($r->compliments)) {
                    $comps = $r->compliments;
                } else {
                    $decoded = json_decode($r->compliments, true);
                    if (is_array($decoded)) {
                        $comps = $decoded;
                    } elseif (is_string($r->compliments)) {
                        $comps = array_map('trim', explode(',', $r->compliments));
                    }
                }
                foreach ($comps as $c) {
                    $c = trim($c);
                    if (!empty($c)) {
                        $complimentsMap[$c] = ($complimentsMap[$c] ?? 0) + 1;
                    }
                }
            }
        }

        // Reviews list
        $reviews = [];
        foreach ($ratedRides->take(30) as $r) {
            $comps = [];
            if (!empty($r->compliments)) {
                if (is_array($r->compliments)) {
                    $comps = $r->compliments;
                } else {
                    $decoded = json_decode($r->compliments, true);
                    $comps = is_array($decoded) ? $decoded : array_map('trim', explode(',', $r->compliments));
                }
            }

            $dateStr = $r->completed_at ? $r->completed_at->format('d M Y') : ($r->created_at ? $r->created_at->format('d M Y') : '');
            $timeAgo = $r->completed_at ? $r->completed_at->diffForHumans() : ($r->created_at ? $r->created_at->diffForHumans() : '');

            $reviews[] = [
                'id'             => $r->id,
                'booking_id'     => $r->booking_id,
                'user_name'      => $r->user_name ?? 'Passenger',
                'rating'         => (int) ($r->rating ?? 5),
                'date'           => $dateStr,
                'time_ago'       => $timeAgo,
                'compliments'    => array_values(array_filter($comps)),
                'pickup_address' => $r->pickup_address ?? '',
                'drop_address'   => $r->drop_address ?? '',
            ];
        }

        return response()->json([
            'status' => true,
            'data'   => [
                'rating'        => $avgRating,
                'total_reviews' => $totalReviews,
                'breakdown'     => $breakdown,
                'compliments'   => $complimentsMap,
                'reviews'       => $reviews,
            ],
        ], 200);
    }

    /**
     * Driver Live Earnings & Daily/Weekly Statistics from DB
     * GET /api/driver/earnings
     */
    public function driverEarnings(Request $request)
    {
        $driver = $this->resolveDriver($request);
        if (!$driver) {
            $hasAuth = $request->header('Authorization') || $request->input('phone') || $request->query('phone') || $request->header('X-Driver-Phone') || $request->input('driver_id');
            if ($hasAuth) {
                return response()->json([
                    'status'          => false,
                    'account_status'  => 'deleted',
                    'account_deleted' => true,
                    'message'         => 'Driver account has been deleted by administrator.',
                ], 200);
            }
            return response()->json([
                'status'  => true,
                'message' => 'Driver record not found',
                'data'    => [
                    'driver_id'        => '',
                    'wallet_balance'   => 0.0,
                    'today_total'      => 0.0,
                    'today_trips'      => 0,
                    'total_trips'      => 0,
                    'weekly_total'     => 0.0,
                    'monthly_total'    => 0.0,
                    'rating'           => 5.0,
                    'weekly_breakdown' => [],
                ],
            ], 200);
        }

        $drvKey = trim($driver->driver_id ?? '');
        $drvIdStr = (string) $driver->id;
        $cleanPhone = substr(preg_replace('/\D/', '', $driver->phone ?? ''), -10);

        // Base filter closure strictly for this driver's rides
        $driverRidesFilter = function ($q) use ($drvKey, $drvIdStr, $cleanPhone) {
            $q->where(function ($sub) use ($drvKey, $drvIdStr) {
                $hasId = false;
                if (!empty($drvKey)) {
                    $sub->where('driver_id', $drvKey);
                    $hasId = true;
                }
                if (!empty($drvIdStr) && $drvIdStr !== $drvKey) {
                    if ($hasId) {
                        $sub->orWhere('driver_id', $drvIdStr);
                    } else {
                        $sub->where('driver_id', $drvIdStr);
                    }
                }
            });

            // Match by phone ONLY on legacy rides where driver_id is empty or null
            if (!empty($cleanPhone) && strlen($cleanPhone) >= 10) {
                $q->orWhere(function ($sub) use ($cleanPhone) {
                    $sub->where(function ($emptyCheck) {
                        $emptyCheck->whereNull('driver_id')->orWhere('driver_id', '');
                    })->where('driver_phone', 'LIKE', "%{$cleanPhone}%");
                });
            }
        };

        // Today's completed rides
        $todayRides = NammaRide::where($driverRidesFilter)
            ->where('status', 'completed')
            ->whereDate('created_at', now()->toDateString())
            ->get();

        $todayTrips = $todayRides->count();
        $todayTotal = (float) $todayRides->sum('fare_amount');

        // All rides for total stats
        $allRides = NammaRide::where($driverRidesFilter)
            ->where('status', 'completed')
            ->get();

        $totalTripsCount = $allRides->count();
        if ((int) $driver->total_trips !== $totalTripsCount) {
            $driver->total_trips = $totalTripsCount;
            $driver->save();
        }

        // Current week's rides (Monday to Sunday)
        $startOfWeek = now()->startOfWeek();
        $weeklyRides = NammaRide::where($driverRidesFilter)
            ->where('status', 'completed')
            ->where('created_at', '>=', $startOfWeek)
            ->get();
        $weeklyTotal = (float) $weeklyRides->sum('fare_amount');

        // Current month's rides
        $startOfMonth = now()->startOfMonth();
        $monthlyRides = NammaRide::where($driverRidesFilter)
            ->where('status', 'completed')
            ->where('created_at', '>=', $startOfMonth)
            ->get();
        $monthlyTotal = (float) $monthlyRides->sum('fare_amount');
        $monthlyTrips = $monthlyRides->count();

        // Wallet balance from driver record
        $walletBalance = (float) ($driver->wallet_balance ?? 0.0);
        if ($totalTripsCount === 0) {
            $walletBalance = 0.0;
            if ((float) ($driver->wallet_balance ?? 0) > 0) {
                $driver->wallet_balance = 0.0;
                $driver->save();
            }
        } elseif ($walletBalance <= 0 && $todayTotal > 0) {
            $todayScannerOrOnline = (float) $todayRides->filter(function($r) {
                $method = (string) $r->payment_method;
                $isCash = stripos($method, 'cash') !== false;
                return !$isCash && (
                    stripos($method, 'scanner') !== false ||
                    stripos($method, 'qr') !== false ||
                    stripos($method, 'razorpay') !== false ||
                    stripos($method, 'online') !== false
                );
            })->sum('fare_amount');
            $walletBalance = $todayScannerOrOnline;
            $driver->wallet_balance = $walletBalance;
            $driver->save();
        }

        // Weekly breakdown by day of week (Mon to Sun)
        $days = ['Mon', 'Tue', 'Wed', 'Thu', 'Fri', 'Sat', 'Sun'];
        $todayName = now()->format('D');
        $weeklyBreakdown = [];
        for ($i = 0; $i < 7; $i++) {
            $dayDate = now()->startOfWeek()->addDays($i)->toDateString();
            $dayRides = $weeklyRides->filter(function ($r) use ($dayDate) {
                return $r->created_at && $r->created_at->toDateString() === $dayDate;
            });
            $weeklyBreakdown[] = [
                'dayName' => $days[$i],
                'amount'  => (float) $dayRides->sum('fare_amount'),
                'trips'   => $dayRides->count(),
                'isToday' => ($days[$i] === $todayName),
            ];
        }

        return response()->json([
            'status'  => true,
            'message' => 'Driver earnings fetched successfully',
            'data'    => [
                'driver_id'        => $driver->driver_id ?? '',
                'wallet_balance'   => $walletBalance,
                'today_total'      => $todayTotal,
                'today_trips'      => $todayTrips,
                'total_trips'      => $totalTripsCount,
                'weekly_total'     => $weeklyTotal,
                'monthly_total'    => $monthlyTotal,
                'monthly_trips'    => $monthlyTrips,
                'rating'           => (float) ($driver->rating ?? 5.0),
                'weekly_breakdown' => $weeklyBreakdown,
            ],
        ], 200);
    }

    /**
     * 11. Instant Wallet Withdrawal (Razorpay Payout Simulation)
     * POST /api/driver/wallet/withdraw
     */
    public function withdrawWallet(Request $request)
    {
        $phone = trim($request->input('driver_phone', ''));
        if (empty($phone)) {
            $token = JwtService::getBearerTokenFromHeader($request->header('Authorization'));
            if ($token) {
                $decoded = JwtService::decodeToken($token);
                if ($decoded && isset($decoded->phone)) {
                    $phone = $decoded->phone;
                }
            }
        }

        $driver = null;
        if (!empty($phone)) {
            $driver = NammaDriverRegister::where('phone', $phone)
                ->orWhere('driver_id', $phone)
                ->first();
        }

        if (!$driver) {
            return response()->json([
                'status'  => false,
                'message' => 'Driver record not found.',
            ], 404);
        }

        $amount = (float) $request->input('amount', 0);
        if ($amount <= 0) {
            return response()->json([
                'status'  => false,
                'message' => 'Please enter a valid withdrawal amount.',
            ], 422);
        }

        if ($driver->wallet_balance < $amount) {
            return response()->json([
                'status'  => false,
                'message' => 'Insufficient wallet balance. Available: ₹' . number_format($driver->wallet_balance, 2),
            ], 400);
        }

        // Deduct from wallet balance
        $driver->wallet_balance -= $amount;
        $driver->save();

        $payoutId = 'pout_' . strtolower(bin2hex(random_bytes(8)));

        return response()->json([
            'status'  => true,
            'message' => 'Withdrawal request processed successfully via Razorpay Payout.',
            'data'    => [
                'payout_id'       => $payoutId,
                'amount'          => $amount,
                'wallet_balance'  => (float) $driver->wallet_balance,
                'bank_name'       => $request->input('bank_name', $driver->bank_name ?? 'State Bank of India'),
                'account_number'  => $request->input('account_number', $driver->account_number ?? '•••• •••• 1045'),
                'timestamp'       => now()->toIso8601String(),
            ],
        ], 200);
    }
}
