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
Route::get('/rides/history', [RideController::class, 'userTripHistory']);
Route::get('/rides/{bookingId}/status', [RideController::class, 'rideStatus']);
Route::post('/rides/{bookingId}/cancel', [RideController::class, 'cancelRide']);

Route::get('/driver/rides/incoming', [RideController::class, 'pollIncomingRides']);
Route::post('/driver/rides/accept', [RideController::class, 'acceptRide']);
Route::post('/driver/rides/decline', [RideController::class, 'declineRide']);
Route::post('/driver/rides/arrived', [RideController::class, 'arrivedAtPickup']);
Route::post('/driver/rides/verify-otp', [RideController::class, 'verifyRideOtp']);
Route::post('/driver/rides/complete', [RideController::class, 'completeRide']);
Route::get('/driver/trips/history', [RideController::class, 'driverTripHistory']);

// Fares API (For User and Driver Apps)
Route::get('/fares', function () {
    return response()->json([
        'status' => true,
        'data' => \App\Models\NammaFare::where('is_active', true)->get(),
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

    $query = \App\Models\NammaBroadcastNotification::query();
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

    return response()->json([
        'status' => true,
        'count'  => $notifications->count(),
        'data'   => $notifications,
    ]);
});

Route::get('/user', function (Request $request) {
    return $request->user();
})->middleware('auth:sanctum');
