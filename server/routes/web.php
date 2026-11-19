<?php

use App\Http\Controllers\AdminController;
use App\Http\Middleware\AdminAuthMiddleware;
use Illuminate\Support\Facades\Route;

// Root endpoint: Displays Server Status instead of redirecting to login
Route::get('/', function (\Illuminate\Http\Request $request) {
    if ($request->wantsJson() || $request->isJson()) {
        return response()->json([
            'status' => 'success',
            'message' => 'Server Running Successfully',
            'app' => 'NAMMA CM TAXI',
            'timestamp' => now()->toIso8601String(),
        ]);
    }

    return response(
        '<!DOCTYPE html>
<html lang="en">
<head>
    <meta charset="UTF-8">
    <meta name="viewport" content="width=device-width, initial-scale=1.0">
    <title>Server Running Successfully - NAMMA CM TAXI</title>
    <link rel="preconnect" href="https://fonts.googleapis.com">
    <link rel="preconnect" href="https://fonts.gstatic.com" crossorigin>
    <link href="https://fonts.googleapis.com/css2?family=Plus+Jakarta+Sans:wght@500;600;700;800&display=swap" rel="stylesheet">
    <style>
        * { margin: 0; padding: 0; box-sizing: border-box; }
        body {
            font-family: \'Plus Jakarta Sans\', system-ui, -apple-system, sans-serif;
            background: #09090b;
            color: #f4f4f5;
            min-height: 100vh;
            display: flex;
            align-items: center;
            justify-content: center;
            padding: 24px;
        }
        .card {
            background: #121215;
            border: 1px solid #27272a;
            border-radius: 24px;
            padding: 44px 36px;
            max-width: 500px;
            width: 100%;
            text-align: center;
            box-shadow: 0 25px 50px -12px rgba(0, 0, 0, 0.7);
        }
        .pulse-badge {
            display: inline-flex;
            align-items: center;
            gap: 8px;
            padding: 8px 18px;
            border-radius: 9999px;
            background: rgba(16, 185, 129, 0.12);
            border: 1px solid rgba(16, 185, 129, 0.28);
            color: #34d399;
            font-size: 13px;
            font-weight: 700;
            letter-spacing: 0.5px;
            text-transform: uppercase;
            margin-bottom: 22px;
        }
        .pulse-dot {
            width: 10px;
            height: 10px;
            border-radius: 50%;
            background: #10b981;
            box-shadow: 0 0 0 0 rgba(16, 185, 129, 0.7);
            animation: pulse 2s infinite;
        }
        @keyframes pulse {
            0% { box-shadow: 0 0 0 0 rgba(16, 185, 129, 0.7); }
            70% { box-shadow: 0 0 0 8px rgba(16, 185, 129, 0); }
            100% { box-shadow: 0 0 0 0 rgba(16, 185, 129, 0); }
        }
        h1 {
            font-size: 26px;
            font-weight: 800;
            color: #ffffff;
            margin-bottom: 12px;
            letter-spacing: -0.5px;
        }
        p {
            color: #a1a1aa;
            font-size: 15px;
            line-height: 1.6;
        }
        .subnote {
            margin-top: 28px;
            padding-top: 20px;
            border-top: 1px solid #27272a;
            font-size: 13px;
            color: #71717a;
        }
        .login-tag {
            color: #f59e0b;
            background: #18181b;
            padding: 3px 8px;
            border-radius: 6px;
            border: 1px solid #27272a;
            font-family: monospace;
            font-weight: 600;
        }
    </style>
</head>
<body>
    <div class="card">
        <div class="pulse-badge">
            <span class="pulse-dot"></span> Server Active
        </div>
        <h1>Server Running Successfully</h1>
        <p>NAMMA CM TAXI backend server is up and operational.</p>
    </div>
</body>
</html>',
        200,
        ['Content-Type' => 'text/html; charset=UTF-8']
    );
});

// ============================================================================
// NAMMA TAXI & DRIVER PLATFORM - TOP-LEVEL AUTH ROUTES (/login, /logout)
// ============================================================================
Route::get('/login', [AdminController::class, 'showLogin'])->name('login');
Route::post('/login', [AdminController::class, 'handleLogin'])->name('login.submit');
Route::get('/logout', [AdminController::class, 'logout'])->name('logout');

// ============================================================================
// NAMMA TAXI & DRIVER PLATFORM - PROTECTED WEB ADMIN PANEL ROUTES
// ============================================================================
Route::prefix('admin')->middleware([AdminAuthMiddleware::class])->group(function () {
    Route::get('/logout', [AdminController::class, 'logout'])->name('admin.logout');

    // Dashboard Overview
    Route::get('/', [AdminController::class, 'dashboard'])->name('admin.dashboard');

    // Super Admin & Admin Team Management (CRUD)
    Route::get('/admins', [AdminController::class, 'admins'])->name('admin.admins');
    Route::post('/admins', [AdminController::class, 'storeAdmin'])->name('admin.admins.store');
    Route::post('/admins/{id}/update', [AdminController::class, 'updateAdmin'])->name('admin.admins.update');
    Route::post('/admins/{id}/delete', [AdminController::class, 'deleteAdmin'])->name('admin.admins.delete');

    // Driver Partner Fleet (namma_driver)
    Route::get('/drivers', [AdminController::class, 'drivers'])->name('admin.drivers');
    Route::post('/drivers/store', [AdminController::class, 'storeDriver'])->name('admin.drivers.store');
    Route::get('/drivers/{id}', [AdminController::class, 'driverDetail'])->name('admin.drivers.detail');
    Route::post('/drivers/{id}/update', [AdminController::class, 'updateDriver'])->name('admin.drivers.update');
    Route::post('/drivers/{id}/approve', [AdminController::class, 'approveDriver'])->name('admin.drivers.approve');
    Route::post('/drivers/{id}/reject', [AdminController::class, 'rejectDriver'])->name('admin.drivers.reject');
    Route::post('/drivers/{id}/toggle-online', [AdminController::class, 'toggleOnline'])->name('admin.drivers.toggle-online');
    Route::post('/drivers/{id}/delete', [AdminController::class, 'deleteDriver'])->name('admin.drivers.delete');

    // Users (User App - nammataxi_user)
    Route::get('/users', [AdminController::class, 'users'])->name('admin.users');
    Route::post('/users/{id}/delete', [AdminController::class, 'deleteUser'])->name('admin.users.delete');

    // Trips
    Route::get('/rides', [AdminController::class, 'rides'])->name('admin.rides');

    // Payments Ledger & Excel Export
    Route::get('/payments', [AdminController::class, 'payments'])->name('admin.payments');
    Route::get('/payments/export-excel', [AdminController::class, 'exportPaymentsExcel'])->name('admin.payments.export-excel');

    // Pricing & Fares (Vehicle Tiers & Car Rentals)
    Route::get('/fares', [AdminController::class, 'fares'])->name('admin.fares');
    Route::post('/fares/{id}', [AdminController::class, 'updateFare'])->name('admin.fares.update');
    Route::post('/fares/rental/{id}', [AdminController::class, 'updateRentalFare'])->name('admin.fares.rental.update');

    // Zone (Google Map & Districts)
    Route::get('/areas', [AdminController::class, 'areas'])->name('admin.areas');

    // Promotions Management (CRUD)
    Route::get('/promotions', [AdminController::class, 'promotions'])->name('admin.promotions');
    Route::post('/promotions', [AdminController::class, 'storePromotion'])->name('admin.promotions.store');
    Route::post('/promotions/{id}/update', [AdminController::class, 'updatePromotion'])->name('admin.promotions.update');
    Route::post('/promotions/{id}/delete', [AdminController::class, 'deletePromotion'])->name('admin.promotions.delete');

    // Dedicated App Settings
    Route::get('/settings/taxi', [AdminController::class, 'settingsTaxi'])->name('admin.settings.taxi');
    Route::get('/settings/driver', [AdminController::class, 'settingsDriver'])->name('admin.settings.driver');

    // Notifications Page & Push Broadcast
    Route::get('/notifications', [AdminController::class, 'notifications'])->name('admin.notifications');
    Route::post('/notifications/push', [AdminController::class, 'pushNotification'])->name('admin.notifications.push');
    Route::post('/notifications/{id}/delete-active', [AdminController::class, 'deleteActiveNotification'])->name('admin.notifications.delete_active');

    // Banners Management (CRUD)
    Route::get('/banners', [AdminController::class, 'banners'])->name('admin.banners');
    Route::post('/banners/store', [AdminController::class, 'storeBanner'])->name('admin.banners.store');
    Route::post('/banners/{id}/delete', [AdminController::class, 'deleteBanner'])->name('admin.banners.delete');
    Route::post('/banners/{id}/toggle', [AdminController::class, 'toggleBanner'])->name('admin.banners.toggle');
});
