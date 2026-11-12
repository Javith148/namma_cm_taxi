<?php

use App\Http\Controllers\AdminController;
use Illuminate\Support\Facades\Route;

// Redirect root to Admin Panel Dashboard
Route::get('/', function () {
    return redirect('/admin');
});

// ============================================================================
// NAMMA TAXI & DRIVER PLATFORM - WEB ADMIN PANEL ROUTES
// ============================================================================
Route::prefix('admin')->group(function () {
    // 1. Admin Authentication (2-Day JWT in DB)
    Route::get('/login', [AdminController::class, 'showLogin'])->name('admin.login');
    Route::post('/login', [AdminController::class, 'handleLogin'])->name('admin.login.submit');
    Route::get('/logout', [AdminController::class, 'logout'])->name('admin.logout');

    // 2. Dashboard Overview
    Route::get('/', [AdminController::class, 'dashboard'])->name('admin.dashboard');

    // 3. Super Admin & Admin Team Management (CRUD)
    Route::get('/admins', [AdminController::class, 'admins'])->name('admin.admins');
    Route::post('/admins', [AdminController::class, 'storeAdmin'])->name('admin.admins.store');
    Route::post('/admins/{id}/update', [AdminController::class, 'updateAdmin'])->name('admin.admins.update');
    Route::post('/admins/{id}/delete', [AdminController::class, 'deleteAdmin'])->name('admin.admins.delete');

    // 4. Driver Partner Fleet (namma_driver)
    Route::get('/drivers', [AdminController::class, 'drivers'])->name('admin.drivers');
    Route::post('/drivers/store', [AdminController::class, 'storeDriver'])->name('admin.drivers.store');
    Route::get('/drivers/{id}', [AdminController::class, 'driverDetail'])->name('admin.drivers.detail');
    Route::post('/drivers/{id}/update', [AdminController::class, 'updateDriver'])->name('admin.drivers.update');
    Route::post('/drivers/{id}/approve', [AdminController::class, 'approveDriver'])->name('admin.drivers.approve');
    Route::post('/drivers/{id}/reject', [AdminController::class, 'rejectDriver'])->name('admin.drivers.reject');
    Route::post('/drivers/{id}/toggle-online', [AdminController::class, 'toggleOnline'])->name('admin.drivers.toggle-online');
    Route::post('/drivers/{id}/delete', [AdminController::class, 'deleteDriver'])->name('admin.drivers.delete');

    // 5. Users (User App - nammataxi_user)
    Route::get('/users', [AdminController::class, 'users'])->name('admin.users');
    Route::post('/users/{id}/delete', [AdminController::class, 'deleteUser'])->name('admin.users.delete');

    // 6. Trips (Renamed from Bookings & Trips)
    Route::get('/rides', [AdminController::class, 'rides'])->name('admin.rides');

    // 7. Pricing & Fares
    Route::get('/fares', [AdminController::class, 'fares'])->name('admin.fares');
    Route::post('/fares/{id}', [AdminController::class, 'updateFare'])->name('admin.fares.update');

    // 8. Zone (Coimbatore Map & Areas)
    Route::get('/areas', [AdminController::class, 'areas'])->name('admin.areas');

    // 9. Promotions Management (CRUD)
    Route::get('/promotions', [AdminController::class, 'promotions'])->name('admin.promotions');
    Route::post('/promotions', [AdminController::class, 'storePromotion'])->name('admin.promotions.store');
    Route::post('/promotions/{id}/update', [AdminController::class, 'updatePromotion'])->name('admin.promotions.update');
    Route::post('/promotions/{id}/delete', [AdminController::class, 'deletePromotion'])->name('admin.promotions.delete');

    // 10. Dedicated App Settings
    Route::get('/settings/taxi', [AdminController::class, 'settingsTaxi'])->name('admin.settings.taxi');
    Route::get('/settings/driver', [AdminController::class, 'settingsDriver'])->name('admin.settings.driver');

    // 11. Push Notification Dispatch
    Route::post('/notifications/push', [AdminController::class, 'pushNotification'])->name('admin.notifications.push');
});
