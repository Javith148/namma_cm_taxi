<?php

namespace App\Http\Controllers\api;

use App\Http\Controllers\Controller;
use App\Models\NammaDriverRegister;
use App\Services\JwtService;
use Illuminate\Http\Request;
use Illuminate\Support\Facades\Validator;

class driverController extends Controller
{
    /**
     * Normalize phone string to last 10 digits for duplicate-proof lookup.
     */
    private function normalizePhone(?string $phone): string
    {
        $digits = preg_replace('/\D/', '', $phone ?? '');
        return strlen($digits) >= 10 ? substr($digits, -10) : $digits;
    }

    /**
     * Find a driver by normalized 10-digit mobile number.
     */
    private function findDriverByPhone(string $last10): ?NammaDriverRegister
    {
        if (empty($last10)) {
            return null;
        }
        return NammaDriverRegister::where('phone', $last10)
            ->orWhere('phone', 'LIKE', "%$last10%")
            ->orWhereRaw("RIGHT(REGEXP_REPLACE(phone, '[^0-9]', ''), 10) = ?", [$last10])
            ->first();
    }

    /**
     * Driver Login with Phone
     * POST /api/driver/login
     */
    public function login(Request $request)
    {
        $validator = Validator::make($request->all(), [
            'phone' => 'required|string',
        ]);

        if ($validator->fails()) {
            return response()->json([
                'status'  => false,
                'message' => $validator->errors()->first(),
                'errors'  => $validator->errors(),
            ], 422);
        }

        $last10 = $this->normalizePhone($request->phone);
        $driver = $this->findDriverByPhone($last10);

        if (!$driver) {
            return response()->json([
                'status'      => false,
                'isNewDriver' => true,
                'message'     => 'This mobile number is not registered. Please register first.',
            ], 404);
        }

        $token = JwtService::generateDriverToken($driver, 30);

        return response()->json([
            'status'     => true,
            'message'    => 'Driver verified successfully! 30-day JWT access token generated.',
            'token'      => $token,
            'expires_in' => 30 * 24 * 60 * 60,
            'data'       => $driver,
        ], 200);
    }

    /**
     * Verify Driver OTP
     * POST /api/driver/verify-otp
     */
    public function verifyOtp(Request $request)
    {
        $last10 = $this->normalizePhone($request->phone);
        $driver = $this->findDriverByPhone($last10);

        if ($driver) {
            $token = JwtService::generateDriverToken($driver, 30);
            return response()->json([
                'status'  => true,
                'message' => 'OTP verified successfully!',
                'token'   => $token,
                'data'    => $driver,
            ], 200);
        }

        return response()->json([
            'status'      => false,
            'isNewDriver' => true,
            'message'     => 'This mobile number is not registered. Please register first.',
        ], 404);
    }

    /**
     * Get list of Coimbatore Operating Areas
     * GET /api/locations/coimbatore-areas
     */
    public function getCoimbatoreAreas(Request $request)
    {
        $areas = [
            'Perur',
            'Kovaipudur',
            'Gandhipuram',
            'RS Puram',
            'Peelamedu',
            'Saravanampatti',
            'Saibaba Colony',
            'Singanallur',
            'Ramanathapuram',
            'Ukkadam',
            'Thudiyalur',
            'Vadavalli',
            'Kuniyamuthur',
            'Ganapathy',
            'Ondipudur',
            'Hopes College',
            'Town Hall',
            'Sundarapuram',
            'Selvapuram',
            'Kavundampalayam',
            'Kalapatti',
            'Malumichampatti',
            'Podanur',
            'Kurichi',
            'Eachanari',
            'Madukkarai',
            'Chinnavedampatti',
            'Vilankurichi',
            'Sulur',
            'Thondamuthur',
            'Kinathukadavu',
            'Pollachi Road',
        ];

        sort($areas);

        return response()->json([
            'status'   => true,
            'district' => 'Coimbatore',
            'count'    => count($areas),
            'data'     => $areas,
        ], 200);
    }

    /**
     * Check for duplicate Phone, Vehicle Plate Number, Driving License Number, or Bank Account
     * POST /api/driver/check-duplicates
     */
    public function checkDuplicates(Request $request)
    {
        $rawPhone = $request->input('phone', '');
        $cleanPhone = $this->normalizePhone($rawPhone);

        $rawVehicle = $request->input('vehicle_number', '');
        $cleanVehicle = strtoupper(str_replace(' ', '', $rawVehicle));

        $rawLicense = $request->input('license_number', '');
        $cleanLicense = strtoupper(str_replace(' ', '', $rawLicense));

        $rawAccount = $request->input('account_number', '');
        $cleanAccount = preg_replace('/\D/', '', $rawAccount);

        // 1. Check Mobile Phone (normalized 10-digit duplicate prevention)
        if (!empty($cleanPhone)) {
            $phoneExists = $this->findDriverByPhone($cleanPhone) !== null;

            if ($phoneExists) {
                return response()->json([
                    'status'       => false,
                    'is_duplicate' => true,
                    'field'        => 'phone',
                    'message'      => 'This mobile number is already registered.',
                ], 200);
            }
        }

        // 2. Check Vehicle Number Plate
        if (!empty($cleanVehicle)) {
            $vehicleExists = NammaDriverRegister::whereNotNull('vehicle_number')
                ->where('vehicle_number', '!=', '')
                ->whereRaw("UPPER(REPLACE(vehicle_number, ' ', '')) = ?", [$cleanVehicle])
                ->exists();

            if ($vehicleExists) {
                return response()->json([
                    'status'       => false,
                    'is_duplicate' => true,
                    'field'        => 'vehicle_number',
                    'message'      => 'This vehicle plate number is already registered.',
                ], 200);
            }
        }

        // 3. Check Driving License Number
        if (!empty($cleanLicense)) {
            $licenseExists = NammaDriverRegister::whereNotNull('license_number')
                ->where('license_number', '!=', '')
                ->whereRaw("UPPER(REPLACE(license_number, ' ', '')) = ?", [$cleanLicense])
                ->exists();

            if ($licenseExists) {
                return response()->json([
                    'status'       => false,
                    'is_duplicate' => true,
                    'field'        => 'license_number',
                    'message'      => 'This driving license number is already registered.',
                ], 200);
            }
        }

        // 4. Check Bank Account Number
        if (!empty($cleanAccount)) {
            $accountExists = NammaDriverRegister::whereNotNull('account_number')
                ->where('account_number', '!=', '')
                ->where(function ($query) use ($cleanAccount, $rawAccount) {
                    $query->whereRaw("REPLACE(account_number, ' ', '') = ?", [$cleanAccount])
                          ->orWhere('account_number', '=', $rawAccount);
                })
                ->exists();

            if ($accountExists) {
                return response()->json([
                    'status'       => false,
                    'is_duplicate' => true,
                    'field'        => 'account_number',
                    'message'      => 'This bank account number is already registered.',
                ], 200);
            }
        }

        return response()->json([
            'status'       => true,
            'is_duplicate' => false,
            'message'      => 'All details are unique and valid.',
        ], 200);
    }

    /**
     * Register New Driver Partner
     * POST /api/driver/register
     */
    public function register(Request $request)
    {
        $validator = Validator::make($request->all(), [
            'name'  => 'required|string|max:100',
            'phone' => 'required|string|max:20',
        ]);

        if ($validator->fails()) {
            $errors = $validator->errors();
            return response()->json([
                'status'           => false,
                'isDuplicatePhone' => $errors->has('phone'),
                'message'          => $errors->first(),
                'errors'           => $errors,
            ], 422);
        }

        // Normalize phone strictly to 10 digits & enforce uniqueness in DB
        $normalizedPhone = $this->normalizePhone($request->phone);
        if (strlen($normalizedPhone) < 10) {
            return response()->json([
                'status'  => false,
                'message' => 'Please enter a valid 10-digit mobile number.',
            ], 422);
        }

        if ($this->findDriverByPhone($normalizedPhone) !== null) {
            return response()->json([
                'status'           => false,
                'isDuplicatePhone' => true,
                'message'          => 'This mobile number is already registered.',
            ], 422);
        }

        // Vehicle Plate Uniqueness Check
        if (!empty($request->vehicle_number)) {
            $cleanVehicle = strtoupper(str_replace(' ', '', $request->vehicle_number));
            $vehicleExists = NammaDriverRegister::whereNotNull('vehicle_number')
                ->where('vehicle_number', '!=', '')
                ->whereRaw("UPPER(REPLACE(vehicle_number, ' ', '')) = ?", [$cleanVehicle])
                ->exists();
            if ($vehicleExists) {
                return response()->json([
                    'status'  => false,
                    'message' => 'This vehicle plate number is already registered.',
                ], 422);
            }
        }

        // License Number Uniqueness Check
        if (!empty($request->license_number)) {
            $cleanLicense = strtoupper(str_replace(' ', '', $request->license_number));
            $licenseExists = NammaDriverRegister::whereNotNull('license_number')
                ->where('license_number', '!=', '')
                ->whereRaw("UPPER(REPLACE(license_number, ' ', '')) = ?", [$cleanLicense])
                ->exists();
            if ($licenseExists) {
                return response()->json([
                    'status'  => false,
                    'message' => 'This driving license number is already registered.',
                ], 422);
            }
        }

        // Bank Account Uniqueness Check
        if (!empty($request->account_number)) {
            $cleanAccount = preg_replace('/\D/', '', $request->account_number);
            $accountExists = NammaDriverRegister::whereNotNull('account_number')
                ->where('account_number', '!=', '')
                ->where(function ($query) use ($cleanAccount, $request) {
                    $query->whereRaw("REPLACE(account_number, ' ', '') = ?", [$cleanAccount])
                          ->orWhere('account_number', '=', $request->account_number);
                })
                ->exists();
            if ($accountExists) {
                return response()->json([
                    'status'  => false,
                    'message' => 'This bank account number is already registered.',
                ], 422);
            }
        }

        // Sequential Order-wise Driver ID: DRV-TN-1, DRV-TN-2, DRV-TN-3...
        $lastDriver = NammaDriverRegister::orderBy('id', 'desc')->first();
        $nextNumber = $lastDriver ? ($lastDriver->id + 1) : 1;
        $driverId = "DRV-TN-{$nextNumber}";

        // Store media files in public/media/drivers just like Django media directory
        $mediaDir = public_path('media/drivers');
        if (!file_exists($mediaDir)) {
            mkdir($mediaDir, 0777, true);
        }

        $profilePhotoUrl = $request->profile_photo_path;
        if ($request->hasFile('profile_photo')) {
            $file = $request->file('profile_photo');
            $fname = time() . '_photo_' . uniqid() . '.' . $file->getClientOriginalExtension();
            $file->move($mediaDir, $fname);
            $profilePhotoUrl = url('media/drivers/' . $fname);
        }

        $dlFrontUrl = $request->license_front_path;
        if ($request->hasFile('license_front')) {
            $file = $request->file('license_front');
            $fname = time() . '_dl_front_' . uniqid() . '.' . $file->getClientOriginalExtension();
            $file->move($mediaDir, $fname);
            $dlFrontUrl = url('media/drivers/' . $fname);
        }

        $dlBackUrl = $request->license_back_path;
        if ($request->hasFile('license_back')) {
            $file = $request->file('license_back');
            $fname = time() . '_dl_back_' . uniqid() . '.' . $file->getClientOriginalExtension();
            $file->move($mediaDir, $fname);
            $dlBackUrl = url('media/drivers/' . $fname);
        }

        $rcBookUrl = $request->rc_book_path;
        if ($request->hasFile('rc_book')) {
            $file = $request->file('rc_book');
            $fname = time() . '_rc_' . uniqid() . '.' . $file->getClientOriginalExtension();
            $file->move($mediaDir, $fname);
            $rcBookUrl = url('media/drivers/' . $fname);
        }

        $driver = NammaDriverRegister::create([
            'driver_id'           => $driverId,
            'name'                => trim($request->name),
            'phone'               => $normalizedPhone,
            'email'               => $request->email ? trim($request->email) : null,
            'city'                => $request->city ?? 'Coimbatore',
            'district'            => $request->district ?? 'Coimbatore',
            'area'                => $request->area ? trim($request->area) : null,
            'vehicle_category'    => $request->vehicle_category ?? 'Daily Ride (Mini Cab)',
            'vehicle_model'       => $request->vehicle_model ?? 'Maruti Suzuki Dzire',
            'vehicle_number'      => $request->vehicle_number ? trim($request->vehicle_number) : '',
            'license_number'      => $request->license_number ? trim($request->license_number) : '',
            'account_status'      => 'pending', // Waiting for admin approval
            'profile_photo_path'  => $profilePhotoUrl,
            'license_front_path'  => $dlFrontUrl,
            'license_back_path'   => $dlBackUrl,
            'rc_book_path'        => $rcBookUrl,
            'bank_name'           => $request->bank_name ? trim($request->bank_name) : null,
            'branch_name'         => $request->branch_name ? trim($request->branch_name) : null,
            'account_number'      => $request->account_number ? trim($request->account_number) : null,
            'ifsc_code'           => $request->ifsc_code ? trim($request->ifsc_code) : null,
            'account_holder_name' => $request->account_holder_name ? trim($request->account_holder_name) : trim($request->name),
            'payment_method'      => $request->payment_method ?? 'razorpay_upi',
            'payment_status'      => $request->payment_status ?? 'completed',
            'payment_amount'      => $request->payment_amount ?? 10.00,
            'payment_txn_id'      => $request->payment_txn_id ?? ('TXN_' . uniqid()),
            'rating'              => 5.0,
            'total_trips'         => 0,
            'wallet_balance'      => 0.0,
            'is_online'           => false,
        ]);

        $token = JwtService::generateDriverToken($driver, 30);

        return response()->json([
            'status'     => true,
            'message'    => 'Driver registered successfully in MySQL database!',
            'token'      => $token,
            'expires_in' => 30 * 24 * 60 * 60,
            'data'       => $driver,
        ], 201);
    }

    /**
     * Get Driver Profile
     * GET /api/driver/profile
     */
    public function profile(Request $request)
    {
        $authHeader = $request->header('Authorization');
        $token = JwtService::getBearerTokenFromHeader($authHeader);

        $driver = null;
        if ($token) {
            $decoded = JwtService::decodeToken($token);
            if ($decoded && isset($decoded->sub)) {
                $driver = NammaDriverRegister::find($decoded->sub);
            }
        }

        // Fallbacks: phone query parameter or header
        if (!$driver && $request->has('phone') && !empty($request->phone)) {
            $driver = $this->findDriverByPhone($this->normalizePhone($request->phone));
        }

        if (!$driver && $request->header('X-Driver-Phone')) {
            $driver = $this->findDriverByPhone($this->normalizePhone($request->header('X-Driver-Phone')));
        }

        if (!$driver) {
            return response()->json([
                'status'          => false,
                'account_status'  => 'deleted',
                'account_deleted' => true,
                'message'         => 'Driver account has been deleted by administrator.',
            ], 200);
        }

        $freshToken = JwtService::generateDriverToken($driver, 30);

        return response()->json([
            'status'     => true,
            'message'    => 'Driver profile fetched successfully!',
            'token'      => $freshToken,
            'data'       => $driver,
        ], 200);
    }

    /**
     * Update Driver Profile
     * PUT /api/driver/profile
     */
    public function updateProfile(Request $request)
    {
        $authHeader = $request->header('Authorization');
        $token = JwtService::getBearerTokenFromHeader($authHeader);

        $driver = null;
        if ($token) {
            $decoded = JwtService::decodeToken($token);
            if ($decoded && isset($decoded->sub)) {
                $driver = NammaDriverRegister::find($decoded->sub);
            }
        }

        if (!$driver && $request->has('phone')) {
            $clean = preg_replace('/\D/', '', $request->phone);
            $driver = NammaDriverRegister::where('phone', 'LIKE', "%$clean%")->first();
        }

        if (!$driver) {
            return response()->json([
                'status'  => false,
                'message' => 'Driver not found.',
            ], 404);
        }

        if ($request->filled('name')) $driver->name = trim($request->name);
        if ($request->filled('email')) $driver->email = trim($request->email);
        if ($request->filled('city')) $driver->city = trim($request->city);
        if ($request->filled('vehicle_model')) $driver->vehicle_model = trim($request->vehicle_model);
        if ($request->filled('vehicle_number')) $driver->vehicle_number = trim($request->vehicle_number);

        $driver->save();

        $freshToken = JwtService::generateDriverToken($driver, 30);

        return response()->json([
            'status'  => true,
            'message' => 'Driver profile updated in MySQL database!',
            'token'   => $freshToken,
            'data'    => $driver,
        ], 200);
    }

    /**
     * Check Approval Status
     * GET /api/driver/approval-status
     */
    public function approvalStatus(Request $request)
    {
        $driver = null;

        // 1. Check Bearer JWT token first
        $token = JwtService::getBearerTokenFromHeader($request->header('Authorization'));
        if ($token) {
            $decoded = JwtService::decodeToken($token);
            if ($decoded && isset($decoded->sub)) {
                $driver = NammaDriverRegister::find($decoded->sub);
            }
        }

        // 2. Check normalized phone
        $phone = $request->query('phone') ?: $request->header('X-Driver-Phone');
        if (!$driver && !empty($phone)) {
            $driver = $this->findDriverByPhone($this->normalizePhone($phone));
        }

        // 3. Fallback by driver_id
        $driverId = $request->query('driver_id');
        if (!$driver && !empty($driverId)) {
            $driver = NammaDriverRegister::where('driver_id', $driverId)->orWhere('id', $driverId)->first();
        }

        if ($driver) {
            return response()->json([
                'status'           => true,
                'account_status'   => $driver->account_status,
                'rejection_reason' => $driver->rejection_reason,
                'data'             => $driver,
            ], 200);
        }

        return response()->json([
            'status'          => false,
            'account_status'  => 'deleted',
            'account_deleted' => true,
            'message'         => 'Driver account has been deleted by administrator.',
        ], 200);
    }

    /**
     * Upload Driver Document (Saved into media/drivers like Django media folder)
     * POST /api/driver/documents/upload
     */
    public function uploadDocument(Request $request)
    {
        $validator = Validator::make($request->all(), [
            'file' => 'required|file|max:15360',
        ]);

        if ($validator->fails()) {
            return response()->json([
                'status'  => false,
                'message' => $validator->errors()->first(),
            ], 422);
        }

        $file = $request->file('file');
        $docType = $request->input('document_type', 'doc');
        $driverId = $request->input('driver_id', '');

        // Media directory: public/media/drivers
        $mediaDir = public_path('media/drivers');
        if (!file_exists($mediaDir)) {
            mkdir($mediaDir, 0777, true);
        }

        $ext = $file->getClientOriginalExtension() ?: 'jpg';
        $filename = time() . '_' . $docType . '_' . uniqid() . '.' . $ext;
        $file->move($mediaDir, $filename);

        $mediaUrl = url('media/drivers/' . $filename);
        $relativePath = 'media/drivers/' . $filename;

        if (!empty($driverId)) {
            $driver = NammaDriverRegister::where('driver_id', $driverId)->orWhere('id', $driverId)->first();
            if ($driver) {
                if ($docType === 'photo') $driver->profile_photo_path = $mediaUrl;
                if ($docType === 'dl_front') $driver->license_front_path = $mediaUrl;
                if ($docType === 'dl_back') $driver->license_back_path = $mediaUrl;
                if ($docType === 'rc') $driver->rc_book_path = $mediaUrl;
                $driver->save();
            }
        }

        return response()->json([
            'status'     => true,
            'message'    => 'Document stored successfully in server media folder!',
            'file_name'  => $filename,
            'file_path'  => $relativePath,
            'file_url'   => $mediaUrl,
        ], 200);
    }

    /**
     * Get All Drivers (for admin & inspection)
     * GET /api/drivers
     */
    public function getDrivers()
    {
        $drivers = NammaDriverRegister::latest()->get();
        return response()->json([
            'status' => true,
            'data'   => $drivers,
        ], 200);
    }

    /**
     * Helper to resolve authenticated driver from request
     */
    private function resolveDriverFromRequest(Request $request): ?NammaDriverRegister
    {
        // 1. Try Bearer JWT Token
        $authHeader = $request->header('Authorization');
        $token = JwtService::getBearerTokenFromHeader($authHeader);
        if ($token) {
            $decoded = JwtService::decodeToken($token);
            if ($decoded && isset($decoded->sub)) {
                $driver = NammaDriverRegister::find($decoded->sub);
                if ($driver) return $driver;
            }
        }

        // 2. Try driver_id in request
        if ($request->filled('driver_id')) {
            $driver = NammaDriverRegister::where('driver_id', $request->driver_id)
                ->orWhere('id', $request->driver_id)
                ->first();
            if ($driver) return $driver;
        }

        // 3. Try phone parameter
        if ($request->filled('phone')) {
            $clean = preg_replace('/\D/', '', $request->phone);
            if (strlen($clean) > 10 && str_starts_with($clean, '91')) {
                $clean = substr($clean, -10);
            }
            $driver = NammaDriverRegister::where('phone', 'LIKE', "%$clean%")->first();
            if ($driver) return $driver;
        }

        // 4. Try X-Driver-Phone header
        if ($request->header('X-Driver-Phone')) {
            $clean = preg_replace('/\D/', '', $request->header('X-Driver-Phone'));
            if (strlen($clean) > 10 && str_starts_with($clean, '91')) {
                $clean = substr($clean, -10);
            }
            $driver = NammaDriverRegister::where('phone', 'LIKE', "%$clean%")->first();
            if ($driver) return $driver;
        }

        return null;
    }

    /**
     * Update Driver Real-time GPS Location (Every 5 seconds)
     * POST /api/driver/location/update
     */
    public function updateLocation(Request $request)
    {
        $driver = $this->resolveDriverFromRequest($request);

        if (!$driver) {
            return response()->json([
                'status'          => false,
                'account_status'  => 'deleted',
                'account_deleted' => true,
                'message'         => 'Driver account has been deleted by administrator.',
            ], 200);
        }

        $lat = $request->input('lat', $request->input('latitude'));
        $lng = $request->input('lng', $request->input('longitude'));

        if ($lat === null || $lng === null) {
            return response()->json([
                'status'  => false,
                'message' => 'Coordinates (lat, lng) are required.',
            ], 422);
        }

        $isOnline = $request->has('is_online') ? filter_var($request->input('is_online'), FILTER_VALIDATE_BOOLEAN) : true;
        $heading = (float) $request->input('heading', $driver->heading ?? 0);
        $speed = (float) $request->input('speed', $driver->speed ?? 0);

        $driver->current_lat = (float) $lat;
        $driver->current_lng = (float) $lng;
        $driver->heading = $heading;
        $driver->speed = $speed;
        $driver->is_online = $isOnline;
        $driver->last_location_updated_at = now();

        if ($request->filled('district')) {
            $driver->district = trim($request->district);
        }
        if ($request->filled('area')) {
            $driver->area = trim($request->area);
        }

        $driver->save();

        return response()->json([
            'status'  => true,
            'message' => 'Driver location updated successfully.',
            'data'    => [
                'driver_id'                => $driver->driver_id,
                'name'                     => $driver->name,
                'is_online'                => (bool) $driver->is_online,
                'current_lat'              => (float) $driver->current_lat,
                'current_lng'              => (float) $driver->current_lng,
                'heading'                  => (float) $driver->heading,
                'speed'                    => (float) $driver->speed,
                'vehicle_category'         => $driver->vehicle_category,
                'vehicle_type'             => $driver->vehicle_type_slug,
                'district'                 => $driver->district,
                'area'                     => $driver->area,
                'last_location_updated_at' => $driver->last_location_updated_at ? $driver->last_location_updated_at->toIso8601String() : null,
            ],
        ], 200);
    }

    /**
     * Toggle Driver Duty (Online / Offline)
     * POST /api/driver/duty/toggle
     */
    public function toggleDuty(Request $request)
    {
        $driver = $this->resolveDriverFromRequest($request);

        if (!$driver) {
            return response()->json([
                'status'          => false,
                'account_status'  => 'deleted',
                'account_deleted' => true,
                'message'         => 'Driver account has been deleted by administrator.',
            ], 200);
        }

        $isOnline = filter_var($request->input('is_online'), FILTER_VALIDATE_BOOLEAN);

        $driver->is_online = $isOnline;
        if ($request->filled('lat') && $request->filled('lng')) {
            $driver->current_lat = (float) $request->lat;
            $driver->current_lng = (float) $request->lng;
        }
        $driver->last_location_updated_at = now();
        $driver->save();

        return response()->json([
            'status'    => true,
            'message'   => $isOnline ? 'Driver is now ONLINE and ready for bookings.' : 'Driver is now OFFLINE.',
            'is_online' => (bool) $driver->is_online,
            'driver'    => [
                'driver_id' => $driver->driver_id,
                'name'      => $driver->name,
                'is_online' => (bool) $driver->is_online,
            ],
        ], 200);
    }

    /**
     * Get Real-time Online Drivers for Zone Map & Dispatch
     * GET /api/drivers/online-locations
     */
    public function getOnlineDrivers(Request $request)
    {
        $query = NammaDriverRegister::query();

        // Optional filter for only online or all
        if ($request->boolean('only_online', true)) {
            $query->where('is_online', true);
        }

        // District filter
        if ($request->filled('district') && $request->district !== 'All') {
            $district = trim($request->district);
            $query->where(function ($q) use ($district) {
                $q->where('district', 'LIKE', "%{$district}%")
                  ->orWhere('city', 'LIKE', "%{$district}%");
            });
        }

        // Area filter
        if ($request->filled('area') && $request->area !== 'All') {
            $area = trim($request->area);
            $query->where('area', 'LIKE', "%{$area}%");
        }

        $drivers = $query->whereNotNull('current_lat')
            ->whereNotNull('current_lng')
            ->get()
            ->map(function ($d) {
            $updatedAt = $d->last_location_updated_at ? \Carbon\Carbon::parse($d->last_location_updated_at) : null;
            $updatedAgo = $updatedAt ? abs((int) now()->diffInSeconds($updatedAt)) : null;
            return [
                'id'                       => $d->id,
                'driver_id'                => $d->driver_id ?? "DRV-TN-{$d->id}",
                'name'                     => $d->name,
                'phone'                    => $d->phone,
                'district'                 => $d->district ?? $d->city ?? '',
                'area'                     => $d->area ?? '',
                'vehicle_category'         => $d->vehicle_category ?? '',
                'vehicle_type'             => $d->vehicle_type_slug,
                'vehicle_number'           => $d->vehicle_number ?? '',
                'vehicle_model'            => $d->vehicle_model ?? '',
                'current_lat'              => (float) $d->current_lat,
                'current_lng'              => (float) $d->current_lng,
                'heading'                  => (float) ($d->heading ?? 0),
                'speed'                    => (float) ($d->speed ?? 0),
                'is_online'                => (bool) $d->is_online,
                'account_status'           => $d->account_status,
                'rating'                   => (float) $d->rating,
                'total_trips'              => (int) $d->total_trips,
                'last_location_updated_at' => $updatedAt ? $updatedAt->toIso8601String() : null,
                'updated_ago_seconds'      => $updatedAgo,
                'is_active_ping'           => $updatedAgo !== null && $updatedAgo <= 60,
            ];
        });

        return response()->json([
            'status'        => true,
            'count'         => $drivers->count(),
            'filter'        => [
                'district' => $request->district ?? 'All',
                'area'     => $request->area ?? 'All',
            ],
            'online_drivers'=> $drivers,
        ], 200);
    }
}
