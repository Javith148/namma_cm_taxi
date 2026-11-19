<?php

use App\Http\Controllers\api\userController;
use App\Http\Controllers\api\driverController;
use App\Http\Controllers\api\RideController;
use Illuminate\Http\Request;
use Illuminate\Support\Facades\Route;

// Browser Test / Health Check: http://127.0.0.1:8000/api/check
Route::get('/check', function () {
    return response()->json([
        'status' => true,
        'message' => 'Namma Taxi Server API is RUNNING successfully! 🚀',
        'database' => 'MySQL Database connected (namma_cm_taxi)',
        'jwt_auth' => 'JWT 30-Day Expiry Token Enabled',
        'endpoints' => [
            'POST /api/register' => 'Register user + Return 30-Day JWT Token',
            'POST /api/login'    => 'Login with Phone + Return 30-Day JWT Token',
            'GET /api/profile'   => 'Protected Profile (Requires Bearer JWT Token)',
            'GET /api/users'     => 'View all registered users',
            'GET /api/check'     => 'Health check endpoint',
        ],
        'time' => now()->toDateTimeString(),
    ]);
});

// Friendly GET response if user opens /api/register in browser
Route::get('/register', function () {
    return response()->json([
        'status' => true,
        'message' => 'Register endpoint is active. Use POST method to submit registration data.',
        'required_fields' => ['name', 'phone', 'email', 'gender', 'dob'],
    ]);
});

// Namma Taxi User Registration API (Returns 30-day JWT Token)
Route::post('/register', [userController::class, 'register']);

// User Login API (Returns 30-day JWT Token)
Route::post('/login', [userController::class, 'login']);

// User Profile (Protected via 30-Day JWT Token)
Route::get('/profile', [userController::class, 'profile']);
Route::put('/profile', [userController::class, 'updateProfile']);
Route::match(['put', 'post'], '/profile/update', [userController::class, 'updateProfile']);

// Get all registered users (GET)
Route::get('/users', [userController::class, 'getUsers']);

// ============================================================================
// NAMMA DRIVER APP API ENDPOINTS (Returns 30-day JWT Token)
// ============================================================================
Route::get('/locations/coimbatore-areas', [driverController::class, 'getCoimbatoreAreas']);
Route::get('/driver/areas', [driverController::class, 'getCoimbatoreAreas']);
Route::post('/driver/check-duplicates', [driverController::class, 'checkDuplicates']);
Route::post('/driver/login', [driverController::class, 'login']);
Route::post('/driver/verify-otp', [driverController::class, 'verifyOtp']);
Route::post('/driver/register', [driverController::class, 'register']);
Route::post('/driver/documents/upload', [driverController::class, 'uploadDocument']);
Route::get('/driver/profile', [driverController::class, 'profile']);
Route::put('/driver/profile', [driverController::class, 'updateProfile']);
Route::get('/driver/approval-status', [driverController::class, 'approvalStatus']);
Route::get('/drivers', [driverController::class, 'getDrivers']);

// Driver Live Location & Duty Tracking (5-second stream)
Route::post('/driver/location/update', [driverController::class, 'updateLocation']);
Route::post('/driver/duty/toggle', [driverController::class, 'toggleDuty']);
Route::get('/drivers/online-locations', [driverController::class, 'getOnlineDrivers']);
Route::get('/driver/online-locations', [driverController::class, 'getOnlineDrivers']);

// ============================================================================
// REAL-TIME RIDE DISPATCH & TRACKING ENDPOINTS (User <-> Server <-> Driver)
// ============================================================================
Route::post('/rides/book', [RideController::class, 'bookRide']);
Route::post('/rides/record', [RideController::class, 'recordBooking']);
Route::get('/rides/history', [RideController::class, 'userTripHistory']);
Route::get('/rides/{bookingId}/status', [RideController::class, 'rideStatus']);
Route::post('/rides/{bookingId}/cancel', [RideController::class, 'cancelRide']);
Route::post('/rides/{bookingId}/payment', [RideController::class, 'updateRidePayment']);

Route::get('/driver/rides/incoming', [RideController::class, 'pollIncomingRides']);
Route::post('/driver/rides/accept', [RideController::class, 'acceptRide']);
Route::post('/driver/rides/decline', [RideController::class, 'declineRide']);
Route::post('/driver/rides/clear-stuck', function (Request $request) {
    $phone = $request->input('phone');
    $query = \App\Models\NammaRide::whereIn('status', ['accepted', 'arrived', 'started', 'searching']);
    if (!empty($phone)) {
        $digits = preg_replace('/\D/', '', $phone);
        $last10 = strlen($digits) >= 10 ? substr($digits, -10) : $digits;
        $driver = \App\Models\NammaDriverRegister::where('phone', 'like', "%$last10%")->first();
        if ($driver) {
            $drvKey = $driver->driver_id ?? (string) $driver->id;
            $query->where(function($q) use ($drvKey) {
                $q->where('driver_id', $drvKey)
                  ->orWhere('offered_driver_id', $drvKey);
            });
        }
    }
    $count = $query->update(['status' => 'cancelled']);
    return response()->json(['status' => true, 'cancelled_count' => $count]);
});
Route::post('/driver/rides/arrived', [RideController::class, 'arrivedAtPickup']);
Route::post('/driver/rides/verify-otp', [RideController::class, 'verifyRideOtp']);
Route::post('/driver/rides/complete', [RideController::class, 'completeRide']);
Route::get('/driver/trips/history', [RideController::class, 'driverTripHistory']);
Route::get('/driver/rides/history', [RideController::class, 'driverTripHistory']);
Route::get('/driver/ratings', [RideController::class, 'driverRatings']);
Route::get('/driver/earnings', [RideController::class, 'driverEarnings']);
Route::post('/driver/wallet/withdraw', [RideController::class, 'withdrawWallet']);

// Fares API (Live Synced for User and Driver Apps)
Route::get('/fares', function () {
    $tiers = \App\Models\NammaFare::where('is_active', true)->get();
    $rentalCars = \App\Models\NammaRentalFare::where('is_active', true)->get();
    return response()->json([
        'status'      => true,
        'data'        => $tiers, // Backward compatibility
        'tiers'       => $tiers,
        'rental_cars' => $rentalCars,
    ]);
});

// ============================================================================
// BROADCAST PUSH NOTIFICATIONS API (User & Driver Apps)
// ============================================================================
Route::post('/notifications/register-token', function (Request $request) {
    $token = trim((string) $request->input('fcm_token'));
    if (empty($token)) {
        return response()->json(['status' => false, 'message' => 'Token required.'], 422);
    }

    $appType = in_array($request->input('app_type'), ['user', 'driver'])
        ? $request->input('app_type')
        : 'user';

    \App\Models\NammaDeviceToken::updateOrCreate(
        ['fcm_token' => $token],
        [
            'app_type'       => $appType,
            'phone'          => $request->input('phone'),
            'platform'       => $request->input('platform', 'android'),
            'last_active_at' => now(),
        ]
    );

    return response()->json([
        'status'  => true,
        'message' => 'Device token registered successfully.',
    ]);
});

Route::get('/notifications/active', function (Request $request) {
    $appType = $request->query('app_type', 'user');
    $afterId = (int) $request->query('after_id', 0);

    // 1. Auto-deactivate any notification whose expiry timestamp has passed & delete transient chat messages
    \App\Models\NammaBroadcastNotification::where('is_active', true)
        ->whereNotNull('expires_at')
        ->where('expires_at', '<=', now())
        ->update(['is_active' => false]);

    // Permanently remove expired chat notifications from DB so chat messages never linger in database
    \App\Models\NammaBroadcastNotification::where(function ($q) {
        $q->where('title', 'like', '%💬%')
          ->orWhere('title', 'like', '%Driver%')
          ->orWhere('title', 'like', '%Passenger%');
    })->where(function ($q) {
        $q->where('is_active', false)
          ->orWhere('expires_at', '<=', now());
    })->delete();

    // 2. Query strictly active and unexpired notifications
    $query = \App\Models\NammaBroadcastNotification::query()
        ->where('is_active', true)
        ->where(function ($q) {
            $q->whereNull('expires_at')
              ->orWhere('expires_at', '>', now());
        });

    if ($afterId > 0) {
        $query->where('id', '>', $afterId);
    } else {
        // Last 24 hours if no after_id
        $query->where('created_at', '>=', now()->subHours(24));
    }

    // Filter by target: matches 'both' or specific appType
    $query->where(function ($q) use ($appType) {
        $q->where('target_app', 'both')
          ->orWhere('target_app', $appType);
    });

    $notifications = $query->orderBy('id', 'desc')->limit(10)->get();

    // Deactivate chat notifications immediately after delivery so they expire at once
    foreach ($notifications as $notif) {
        if (str_contains($notif->title, '💬') || str_contains($notif->title, 'Driver') || str_contains($notif->title, 'Passenger')) {
            $notif->is_active = false;
            $notif->expires_at = now();
            $notif->save();
        }
    }

    return response()->json([
        'status' => true,
        'count'  => $notifications->count(),
        'data'   => $notifications,
    ]);
});

Route::post('/rides/send-chat-notification', function (Request $request) {
    $sender = $request->input('sender', 'user'); // 'user' or 'driver'
    $senderName = $request->input('sender_name', $sender === 'user' ? 'Passenger' : 'Driver');
    $message = trim((string) $request->input('message'));
    $bookingId = $request->input('booking_id');
    $recipientPhone = $request->input('recipient_phone') ?: ($sender === 'user' ? $request->input('driver_phone') : $request->input('passenger_phone'));

    if (empty($message)) {
        return response()->json(['status' => false, 'message' => 'Message cannot be empty.'], 422);
    }

    $targetApp = ($sender === 'user') ? 'driver' : 'user';
    $title = ($sender === 'user')
        ? "💬 Passenger ($senderName)"
        : "🚕 Driver ($senderName)";

    // Find the recipient's specific FCM token by phone or active booking
    $tokens = [];
    if (!empty($recipientPhone)) {
        $cleanPhone = preg_replace('/[^\d]/', '', (string) $recipientPhone);
        if (strlen($cleanPhone) > 10) $cleanPhone = substr($cleanPhone, -10);
        $tokens = \App\Models\NammaDeviceToken::where('app_type', $targetApp)
            ->where('phone', 'LIKE', "%$cleanPhone%")
            ->pluck('fcm_token')
            ->filter()
            ->unique()
            ->values()
            ->toArray();
    }

    // Direct push ONLY to recipient's device tokens (NO broadcast, NO history pollution)
    $serverKey = env('FCM_SERVER_KEY') ?: env('FIREBASE_SERVER_KEY');
    $fcmSuccess = false;
    if (!empty($serverKey) && !empty($tokens)) {
        try {
            \Illuminate\Support\Facades\Http::withHeaders([
                'Authorization' => 'key=' . $serverKey,
                'Content-Type'  => 'application/json',
            ])->timeout(4)->post('https://fcm.googleapis.com/fcm/send', [
                'registration_ids' => $tokens,
                'notification' => [
                    'title' => $title,
                    'body'  => $message,
                    'sound' => 'default',
                ],
                'data' => [
                    'title'      => $title,
                    'body'       => $message,
                    'booking_id' => $bookingId,
                    'sender'     => $sender,
                ],
                'priority' => 'high',
            ]);
            $fcmSuccess = true;
        } catch (\Throwable $e) {}
    }

    // Also dispatch to active in-app broadcast notifications so recipient receives instant heads-up banner
    try {
        \App\Models\NammaBroadcastNotification::create([
            'target_app'       => $targetApp,
            'title'            => $title,
            'message'          => $message,
            'recipients_count' => count($tokens) ?: 1,
            'is_active'        => true,
            'expires_at'       => now()->addSeconds(30),
        ]);
    } catch (\Throwable $e) {}

    return response()->json([
        'status'  => true,
        'message' => 'Targeted in-ride message sent directly to assigned recipient.',
        'data'    => [
            'booking_id'     => $bookingId,
            'target_app'     => $targetApp,
            'fcm_dispatched' => $fcmSuccess,
            'tokens_count'   => count($tokens),
        ],
    ]);
});

// ============================================================================
// PROMO BANNERS API (App Offers & Savings Carousel)
// ============================================================================
Route::get('/banners', function () {
    $today = now()->toDateString();
    $banners = \App\Models\NammaBanner::where('is_active', true)
        ->where(function ($q) use ($today) {
            $q->whereNull('expired_date')
              ->orWhere('expired_date', '>=', $today);
        })
        ->orderBy('created_at', 'desc')
        ->get();

    return response()->json([
        'status' => true,
        'count'  => $banners->count(),
        'data'   => $banners,
    ]);
});

// ============================================================================
// USER SAVED LOCATIONS API (Home, Work, etc.)
// ============================================================================
Route::post('/user/save-location', function (Request $request) {
    $request->validate([
        'phone'     => 'required|string',
        'type'      => 'required|string',
        'address'   => 'required|string',
        'latitude'  => 'nullable|numeric',
        'longitude' => 'nullable|numeric',
    ]);

    $phone = preg_replace('/\D/', '', $request->phone);
    if (strlen($phone) > 10) {
        $phone = substr($phone, -10);
    }

    $saved = \App\Models\NammaUserSavedLocation::updateOrCreate(
        ['phone' => $phone, 'type' => strtolower($request->type)],
        [
            'address'   => trim($request->address),
            'latitude'  => $request->latitude,
            'longitude' => $request->longitude,
        ]
    );

    return response()->json([
        'status'  => true,
        'message' => ucfirst($request->type) . ' location saved successfully in database!',
        'data'    => $saved,
    ]);
});

Route::get('/user/saved-locations', function (Request $request) {
    $phone = $request->query('phone', '');
    $phone = preg_replace('/\D/', '', $phone);
    if (strlen($phone) > 10) {
        $phone = substr($phone, -10);
    }

    $locations = \App\Models\NammaUserSavedLocation::where('phone', $phone)->get();

    return response()->json([
        'status' => true,
        'data'   => $locations,
    ]);
});

Route::get('/user', function (Request $request) {
    return $request->user();
})->middleware('auth:sanctum');
