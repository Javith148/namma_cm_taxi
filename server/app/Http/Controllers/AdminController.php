<?php

namespace App\Http\Controllers;

use App\Models\NammaAdmin;
use App\Models\NammaDriverRegister;
use App\Models\NammaUserRegister;
use App\Models\NammaRide;
use App\Models\NammaFare;
use App\Models\NammaRentalFare;
use App\Models\NammaPromotion;
use App\Services\JwtService;
use Illuminate\Http\Request;
use Illuminate\Support\Facades\Hash;

class AdminController extends Controller
{
    /**
     * Get currently authenticated admin or null (no auto-login fallback)
     */
    protected function getAuthenticatedAdmin()
    {
        $adminId = session('admin_id');
        if ($adminId) {
            $admin = NammaAdmin::find($adminId);
            if ($admin && $admin->status === 'active') {
                return $admin;
            }
        }

        $token = request()->cookie('admin_token');
        if ($token) {
            $decoded = JwtService::decodeToken($token);
            if ($decoded && isset($decoded->sub)) {
                $admin = NammaAdmin::where('id', $decoded->sub)
                    ->where('status', 'active')
                    ->where('jwt_token', $token)
                    ->first();
                if ($admin) {
                    session(['admin_id' => $admin->id]);
                    return $admin;
                }
            }
        }

        return null;
    }

    /**
     * Show Admin Login Page (/login)
     */
    public function showLogin()
    {
        $stayLoggedIn = session('admin_stay_login') || request()->cookie('admin_stay_login') === '1';
        if ($stayLoggedIn && $this->getAuthenticatedAdmin()) {
            return redirect('/admin');
        }

        return view('admin.login');
    }

    /**
     * Handle Admin Login with validation and optional Stay in login persistence
     */
    public function handleLogin(Request $request)
    {
        $request->validate([
            'email' => ['required', 'email:rfc'],
            'password' => ['required', 'string', 'min:4'],
        ], [
            'email.required' => 'Please enter your email address.',
            'email.email' => 'Please enter a valid email address.',
            'password.required' => 'Please enter your password.',
            'password.min' => 'Password must be at least 4 characters.',
        ]);

        $admin = NammaAdmin::where('email', trim($request->email))->first();

        if (!$admin || !Hash::check($request->password, $admin->password)) {
            return redirect('/login')
                ->withInput($request->only('email'))
                ->with('error', 'Invalid email or password. Please verify credentials.');
        }

        if ($admin->status !== 'active') {
            return redirect('/login')
                ->withInput($request->only('email'))
                ->with('error', 'This admin account has been suspended. Please contact Super Admin.');
        }

        $stayLoggedIn = $request->boolean('stay_logged_in');

        // Generate JWT Token and store in DB
        $token = JwtService::generateAdminToken($admin, 2);
        $expiresAt = now()->addDays(2);

        $admin->update([
            'jwt_token' => $token,
            'token_expires_at' => $expiresAt,
            'last_login_at' => now(),
        ]);

        if ($stayLoggedIn) {
            session([
                'admin_id' => $admin->id,
                'admin_stay_login' => true,
            ]);

            return redirect('/admin')
                ->cookie('admin_token', $token, 2880)
                ->cookie('admin_stay_login', '1', 2880, '/', null, false, false)
                ->with('success', "Welcome back, {$admin->name}!");
        }

        // Session-only login (when Stay in login is unchecked: dies on tab/browser close)
        config(['session.expire_on_close' => true]);
        session([
            'admin_id' => $admin->id,
            'admin_stay_login' => false,
            'just_logged_in' => true,
        ]);

        return redirect('/admin')
            ->cookie('admin_token', $token, 0)
            ->withoutCookie('admin_stay_login')
            ->with('success', "Welcome back, {$admin->name}!");
    }

    /**
     * Handle Logout
     */
    public function logout()
    {
        $adminId = session('admin_id');
        if ($adminId) {
            NammaAdmin::where('id', $adminId)->update(['jwt_token' => null]);
        }
        session()->forget(['admin_id', 'admin_stay_login', 'just_logged_in']);

        return redirect('/login')
            ->withoutCookie('admin_token')
            ->withoutCookie('admin_stay_login')
            ->with('success', 'Logged out successfully.');
    }

    /**
     * Super Admin & Admin Team Management (CRUD + Search)
     */
    public function admins(Request $request)
    {
        $currentAdmin = $this->getAuthenticatedAdmin();
        $query = NammaAdmin::query();

        if ($request->filled('search')) {
            $s = '%' . strtolower(trim($request->search)) . '%';
            $query->where(function ($q) use ($s) {
                $q->whereRaw('LOWER(name) LIKE ?', [$s])
                  ->orWhereRaw('LOWER(email) LIKE ?', [$s])
                  ->orWhereRaw('LOWER(COALESCE(phone, \'\')) LIKE ?', [$s])
                  ->orWhereRaw('LOWER(role) LIKE ?', [$s])
                  ->orWhereRaw('LOWER(status) LIKE ?', [$s]);
            });
        }

        $admins = $query->orderBy('created_at', 'desc')->paginate(10)->withQueryString();
        return view('admin.admins', compact('admins', 'currentAdmin'));
    }

    /**
     * Store New Admin or Super Admin
     */
    public function storeAdmin(Request $request)
    {
        $currentAdmin = $this->getAuthenticatedAdmin();
        if ($currentAdmin && !$currentAdmin->canAction('admins')) {
            return redirect()->back()->with('error', 'Action Restricted: You have view-only access to Admin Management.');
        }

        $request->validate([
            'name' => 'required|string|max:100',
            'email' => 'required|email|unique:namma_admins,email',
            'phone' => 'nullable|string|max:20',
            'password' => 'required|min:6',
            'role' => 'required|in:super_admin,admin',
            'status' => 'required|in:active,inactive',
        ]);

        $permissions = $request->input('permissions', []);
        if ($request->role === 'super_admin') {
            $permissions = ['rides', 'drivers', 'users', 'fares', 'banners', 'notifications', 'promotions', 'admins'];
        }

        NammaAdmin::create([
            'name' => trim($request->name),
            'email' => trim($request->email),
            'phone' => trim($request->phone),
            'password' => Hash::make($request->password),
            'role' => $request->role,
            'permissions' => $permissions,
            'status' => $request->status,
        ]);

        return redirect()->back()->with('success', "Admin account for {$request->name} created successfully!");
    }

    /**
     * Update Existing Admin
     */
    public function updateAdmin(Request $request, $id)
    {
        $currentAdmin = $this->getAuthenticatedAdmin();
        if ($currentAdmin && !$currentAdmin->canAction('admins')) {
            return redirect()->back()->with('error', 'Action Restricted: You have view-only access to Admin Management.');
        }

        $request->validate([
            'name' => 'required|string|max:100',
            'email' => "required|email|unique:namma_admins,email,{$id}",
            'phone' => 'nullable|string|max:20',
            'role' => 'required|in:super_admin,admin',
            'status' => 'required|in:active,inactive',
        ]);

        $admin = NammaAdmin::findOrFail($id);

        $permissions = $request->input('permissions', []);
        if ($request->role === 'super_admin') {
            $permissions = ['rides', 'drivers', 'users', 'fares', 'banners', 'notifications', 'promotions', 'admins'];
        }

        $data = [
            'name' => trim($request->name),
            'email' => trim($request->email),
            'phone' => trim($request->phone),
            'role' => $request->role,
            'permissions' => $permissions,
            'status' => $request->status,
        ];

        if ($request->filled('password')) {
            $data['password'] = Hash::make($request->password);
        }

        $admin->update($data);

        return redirect()->back()->with('success', "Admin account for {$admin->name} updated successfully!");
    }

    /**
     * Delete Admin
     */
    public function deleteAdmin($id)
    {
        $currentAdmin = $this->getAuthenticatedAdmin();
        if ($currentAdmin && !$currentAdmin->canAction('admins')) {
            return redirect()->back()->with('error', 'Action Restricted: You have view-only access to Admin Management.');
        }

        $admin = NammaAdmin::findOrFail($id);
        if ($admin->id === session('admin_id')) {
            return redirect()->back()->with('error', 'You cannot delete your own active admin account.');
        }

        $name = $admin->name;
        $admin->delete();

        return redirect()->back()->with('success', "Admin {$name} deleted successfully.");
    }

    /**
     * Admin Dashboard Overview
     */
    public function dashboard()
    {
        $currentAdmin = $this->getAuthenticatedAdmin();

        $totalDrivers = NammaDriverRegister::count();
        $approvedDrivers = NammaDriverRegister::where('account_status', 'approved')->count();
        $pendingDrivers = NammaDriverRegister::where('account_status', 'pending')->count();
        $rejectedDrivers = NammaDriverRegister::where('account_status', 'rejected')->count();
        $onlineDrivers = NammaDriverRegister::where('is_online', true)->count();

        $totalUsers = NammaUserRegister::count();

        $totalRides = NammaRide::count();
        $activeRides = NammaRide::whereIn('status', ['requested', 'accepted', 'in_progress'])->count();
        $completedRides = NammaRide::where('status', 'completed')->count();
        $cancelledRides = NammaRide::where('status', 'cancelled')->count();

        $driverFeesCollected = NammaDriverRegister::where('payment_status', 'completed')->sum('payment_amount');
        $rideRevenue = NammaRide::where('status', 'completed')->sum('fare_amount');
        $totalRevenue = $driverFeesCollected + $rideRevenue;

        $pendingApprovalList = NammaDriverRegister::where('account_status', 'pending')
            ->orderBy('created_at', 'desc')
            ->take(5)
            ->get();

        $recentDrivers = NammaDriverRegister::orderBy('created_at', 'desc')->take(6)->get();
        $recentRides = NammaRide::orderBy('created_at', 'desc')->take(6)->get();

        $vehicleStats = [
            'Auto' => NammaDriverRegister::where('vehicle_category', 'like', '%Auto%')->count(),
            'Mini' => NammaDriverRegister::where('vehicle_category', 'like', '%Mini%')->count(),
            'Sedan' => NammaDriverRegister::where('vehicle_category', 'like', '%Sedan%')->count(),
            'SUV' => NammaDriverRegister::where('vehicle_category', 'like', '%SUV%')->count(),
        ];

        return view('admin.dashboard', compact(
            'currentAdmin',
            'totalDrivers',
            'approvedDrivers',
            'pendingDrivers',
            'rejectedDrivers',
            'onlineDrivers',
            'totalUsers',
            'totalRides',
            'activeRides',
            'completedRides',
            'cancelledRides',
            'driverFeesCollected',
            'rideRevenue',
            'totalRevenue',
            'pendingApprovalList',
            'recentDrivers',
            'recentRides',
            'vehicleStats'
        ));
    }

    /**
     * Driver App: All Drivers List & Management
     */
    public function drivers(Request $request)
    {
        $currentAdmin = $this->getAuthenticatedAdmin();
        $query = NammaDriverRegister::query();

        if ($request->filled('status') && $request->status !== 'all') {
            if ($request->status === 'online') {
                $query->where('is_online', true);
            } else {
                $query->where('account_status', $request->status);
            }
        }

        if ($request->filled('vehicle') && $request->vehicle !== 'all') {
            $query->where('vehicle_category', 'like', '%' . $request->vehicle . '%');
        }

        if ($request->filled('search')) {
            $s = '%' . strtolower(trim($request->search)) . '%';
            $query->where(function ($q) use ($s) {
                $q->whereRaw('LOWER(COALESCE(name, \'\')) LIKE ?', [$s])
                  ->orWhereRaw('LOWER(COALESCE(phone, \'\')) LIKE ?', [$s])
                  ->orWhereRaw('LOWER(COALESCE(driver_id, \'\')) LIKE ?', [$s])
                  ->orWhereRaw('LOWER(COALESCE(email, \'\')) LIKE ?', [$s])
                  ->orWhereRaw('LOWER(COALESCE(vehicle_number, \'\')) LIKE ?', [$s])
                  ->orWhereRaw('LOWER(COALESCE(vehicle_model, \'\')) LIKE ?', [$s])
                  ->orWhereRaw('LOWER(COALESCE(vehicle_category, \'\')) LIKE ?', [$s])
                  ->orWhereRaw('LOWER(COALESCE(license_number, \'\')) LIKE ?', [$s])
                  ->orWhereRaw('LOWER(COALESCE(area, \'\')) LIKE ?', [$s])
                  ->orWhereRaw('LOWER(COALESCE(city, \'\')) LIKE ?', [$s])
                  ->orWhereRaw('LOWER(COALESCE(district, \'\')) LIKE ?', [$s]);
            });
        }

        $drivers = $query->orderBy('created_at', 'desc')->paginate(15)->withQueryString();

        $counts = [
            'all' => NammaDriverRegister::count(),
            'pending' => NammaDriverRegister::where('account_status', 'pending')->count(),
            'approved' => NammaDriverRegister::where('account_status', 'approved')->count(),
            'rejected' => NammaDriverRegister::where('account_status', 'rejected')->count(),
            'online' => NammaDriverRegister::where('is_online', true)->count(),
        ];

        return view('admin.drivers', compact('drivers', 'counts', 'currentAdmin'));
    }

    /**
     * Save uploaded driver document file into public/media/drivers and return public URL
     */
    protected function uploadDriverDocument(Request $request, string $field, string $tag, ?string $existing = null): ?string
    {
        if (!$request->hasFile($field)) {
            return $existing;
        }

        $mediaDir = public_path('media/drivers');
        if (!file_exists($mediaDir)) {
            mkdir($mediaDir, 0777, true);
        }

        $file = $request->file($field);
        $ext = strtolower($file->getClientOriginalExtension() ?: 'jpg');
        $fname = time() . "_{$tag}_" . uniqid() . '.' . $ext;
        $file->move($mediaDir, $fname);

        return url('media/drivers/' . $fname);
    }

    /**
     * Store New Driver Partner directly from Admin Panel (Matches Driver App Register Form)
     */
    public function storeDriver(Request $request)
    {
        $request->validate([
            'name'             => 'required|string|max:100',
            'phone'            => 'required|string|max:20',
            'vehicle_category' => 'required|string',
            'vehicle_model'    => 'required|string',
            'vehicle_number'   => 'required|string|unique:namma_driver_registers,vehicle_number',
            'license_number'   => 'required|string|unique:namma_driver_registers,license_number',
            'profile_photo'    => 'nullable|file|mimes:jpg,jpeg,png,webp|max:5120',
            'license_front'    => 'nullable|file|mimes:jpg,jpeg,png,webp,pdf|max:5120',
            'license_back'     => 'nullable|file|mimes:jpg,jpeg,png,webp,pdf|max:5120',
            'rc_book'          => 'nullable|file|mimes:jpg,jpeg,png,webp,pdf|max:5120',
        ]);

        $digits = preg_replace('/\D/', '', $request->phone);
        $normalizedPhone = strlen($digits) >= 10 ? substr($digits, -10) : $digits;

        if (NammaDriverRegister::where('phone', 'LIKE', "%{$normalizedPhone}%")->exists()) {
            return redirect()->back()->with('error', 'This mobile number is already registered.');
        }

        // Generate sequential Driver ID based on max id
        $lastId = NammaDriverRegister::max('id') ?? 0;
        $driverId = 'DRV-TN-' . ($lastId + 1);

        $profilePhotoUrl = $this->uploadDriverDocument($request, 'profile_photo', 'photo');
        $dlFrontUrl      = $this->uploadDriverDocument($request, 'license_front', 'dl_front');
        $dlBackUrl       = $this->uploadDriverDocument($request, 'license_back', 'dl_back');
        $rcBookUrl       = $this->uploadDriverDocument($request, 'rc_book', 'rc');

        NammaDriverRegister::create([
            'driver_id'           => $driverId,
            'name'                => trim($request->name),
            'phone'               => $normalizedPhone,
            'email'               => $request->email ? trim($request->email) : null,
            'city'                => $request->city ?? $request->district ?? 'Coimbatore',
            'district'            => $request->district ?? 'Coimbatore',
            'area'                => $request->area ? trim($request->area) : 'Perur',
            'vehicle_category'    => $request->vehicle_category,
            'vehicle_model'       => trim($request->vehicle_model),
            'vehicle_number'      => strtoupper(trim($request->vehicle_number)),
            'license_number'      => strtoupper(trim($request->license_number)),
            'profile_photo_path'  => $profilePhotoUrl,
            'license_front_path'  => $dlFrontUrl,
            'license_back_path'   => $dlBackUrl,
            'rc_book_path'        => $rcBookUrl,
            'account_status'      => 'approved',
            'bank_name'           => $request->bank_name,
            'branch_name'         => $request->branch_name,
            'account_number'      => $request->account_number,
            'ifsc_code'           => $request->ifsc_code,
            'account_holder_name' => $request->account_holder_name ?? trim($request->name),
            'payment_method'      => 'razorpay_upi',
            'payment_status'      => 'completed',
            'payment_amount'      => 10.00,
            'payment_txn_id'      => 'RZP_ADMIN_' . time(),
            'rating'              => 5.0,
            'total_trips'         => 0,
            'wallet_balance'      => 0.0,
            'is_online'           => false,
        ]);

        return redirect()->back()->with('success', "New Driver Partner {$driverId} ({$request->name}) registered with KYC documents!");
    }

    /**
     * Update Driver Partner details & optional KYC documents
     */
    public function updateDriver(Request $request, $id)
    {
        $driver = NammaDriverRegister::findOrFail($id);

        $request->validate([
            'profile_photo' => 'nullable|file|mimes:jpg,jpeg,png,webp|max:5120',
            'license_front' => 'nullable|file|mimes:jpg,jpeg,png,webp,pdf|max:5120',
            'license_back'  => 'nullable|file|mimes:jpg,jpeg,png,webp,pdf|max:5120',
            'rc_book'       => 'nullable|file|mimes:jpg,jpeg,png,webp,pdf|max:5120',
        ]);

        $digits = preg_replace('/\D/', '', $request->phone ?? '');
        $normalizedPhone = strlen($digits) >= 10 ? substr($digits, -10) : $digits;

        $duplicatePhone = NammaDriverRegister::where('id', '!=', $id)
            ->where('phone', 'LIKE', "%{$normalizedPhone}%")
            ->exists();
        if ($duplicatePhone) {
            return redirect()->back()->with('error', 'This mobile number is already registered.');
        }

        $driver->update([
            'name'               => trim($request->name),
            'phone'              => $normalizedPhone,
            'email'              => $request->email ? trim($request->email) : null,
            'area'               => $request->area ? trim($request->area) : $driver->area,
            'vehicle_category'   => $request->vehicle_category ?? $driver->vehicle_category,
            'vehicle_model'      => trim($request->vehicle_model),
            'vehicle_number'     => strtoupper(trim($request->vehicle_number)),
            'license_number'     => strtoupper(trim($request->license_number)),
            'bank_name'          => $request->bank_name ?? $driver->bank_name,
            'account_number'     => $request->account_number ?? $driver->account_number,
            'ifsc_code'          => $request->ifsc_code ?? $driver->ifsc_code,
            'profile_photo_path' => $this->uploadDriverDocument($request, 'profile_photo', 'photo', $driver->profile_photo_path),
            'license_front_path' => $this->uploadDriverDocument($request, 'license_front', 'dl_front', $driver->license_front_path),
            'license_back_path'  => $this->uploadDriverDocument($request, 'license_back', 'dl_back', $driver->license_back_path),
            'rc_book_path'       => $this->uploadDriverDocument($request, 'rc_book', 'rc', $driver->rc_book_path),
        ]);

        return redirect()->back()->with('success', "Driver {$driver->driver_id} details updated successfully!");
    }

    /**
     * JSON detail for Driver Modal view
     */
    public function driverDetail($id)
    {
        $driver = NammaDriverRegister::findOrFail($id);
        return response()->json([
            'status' => true,
            'data' => $driver,
        ]);
    }

    /**
     * Approve Driver (1-Click)
     */
    public function approveDriver(Request $request, $id)
    {
        $driver = NammaDriverRegister::findOrFail($id);
        $driver->update([
            'account_status' => 'approved',
            'rejection_reason' => null,
        ]);

        return redirect()->back()->with('success', "Driver {$driver->driver_id} ({$driver->name}) APPROVED successfully!");
    }

    /**
     * Reject Driver with Reason
     */
    public function rejectDriver(Request $request, $id)
    {
        $request->validate(['reason' => 'required|string|max:500']);

        $driver = NammaDriverRegister::findOrFail($id);
        $driver->update([
            'account_status' => 'rejected',
            'rejection_reason' => $request->reason,
        ]);

        return redirect()->back()->with('warning', "Driver {$driver->driver_id} REJECTED. Reason: {$request->reason}");
    }

    /**
     * Toggle Online/Offline for Driver
     */
    public function toggleOnline($id)
    {
        $driver = NammaDriverRegister::findOrFail($id);
        $driver->update(['is_online' => !$driver->is_online]);

        $status = $driver->is_online ? 'ONLINE' : 'OFFLINE';
        return redirect()->back()->with('success', "Driver {$driver->driver_id} duty is now {$status}.");
    }

    /**
     * Delete Driver
     */
    public function deleteDriver($id)
    {
        $driver = NammaDriverRegister::findOrFail($id);
        $driverId = $driver->driver_id;
        $driverPhone = $driver->phone;

        // Cancel any pending or ongoing rides assigned to this driver
        NammaRide::where('driver_id', $driverId)
            ->orWhere('driver_id', (string)$id)
            ->whereIn('status', ['searching', 'accepted', 'arrived', 'started'])
            ->update([
                'status' => 'cancelled',
                'cancellation_reason' => 'Driver account deleted by administrator.',
            ]);

        // Cache deleted driver identifier for fast real-time logout checks
        \Illuminate\Support\Facades\Cache::put("deleted_driver_{$driverId}", true, now()->addDays(7));
        \Illuminate\Support\Facades\Cache::put("deleted_driver_id_{$id}", true, now()->addDays(7));
        if (!empty($driverPhone)) {
            $digits = preg_replace('/\D/', '', $driverPhone);
            $last10 = strlen($digits) >= 10 ? substr($digits, -10) : $digits;
            \Illuminate\Support\Facades\Cache::put("deleted_driver_phone_{$last10}", true, now()->addDays(7));
        }

        $driver->delete();

        return redirect()->back()->with('success', "Driver {$driverId} removed permanently.");
    }

    /**
     * User App: All Users (Without Mobile Number column & without Add button)
     */
    public function users(Request $request)
    {
        $currentAdmin = $this->getAuthenticatedAdmin();
        $query = NammaUserRegister::query();

        if ($request->filled('search')) {
            $s = '%' . strtolower(trim($request->search)) . '%';
            $query->where(function ($q) use ($s) {
                $q->whereRaw('LOWER(COALESCE(name, \'\')) LIKE ?', [$s])
                  ->orWhereRaw('LOWER(COALESCE(email, \'\')) LIKE ?', [$s])
                  ->orWhereRaw('LOWER(COALESCE(phone, \'\')) LIKE ?', [$s])
                  ->orWhereRaw('LOWER(COALESCE(gender, \'\')) LIKE ?', [$s]);
            });
        }

        $users = $query->orderBy('created_at', 'desc')->paginate(15)->withQueryString();
        $totalUsers = NammaUserRegister::count();

        return view('admin.users', compact('users', 'totalUsers', 'currentAdmin'));
    }

    /**
     * Delete User
     */
    public function deleteUser($id)
    {
        $user = NammaUserRegister::findOrFail($id);
        $name = $user->name;
        $user->delete();

        return redirect()->back()->with('success', "User {$name} removed.");
    }

    /**
     * Trips List + Full Search
     */
    public function rides(Request $request)
    {
        $currentAdmin = $this->getAuthenticatedAdmin();
        $query = NammaRide::query();

        if ($request->filled('status') && $request->status !== 'all') {
            if ($request->status === 'in_progress') {
                $query->whereIn('status', ['accepted', 'arrived', 'in_progress']);
            } else {
                $query->where('status', $request->status);
            }
        }

        if ($request->filled('search')) {
            $s = '%' . strtolower(trim($request->search)) . '%';
            $query->where(function ($q) use ($s) {
                $q->whereRaw('LOWER(COALESCE(booking_id, \'\')) LIKE ?', [$s])
                  ->orWhereRaw('LOWER(COALESCE(user_name, \'\')) LIKE ?', [$s])
                  ->orWhereRaw('LOWER(COALESCE(user_phone, \'\')) LIKE ?', [$s])
                  ->orWhereRaw('LOWER(COALESCE(driver_name, \'\')) LIKE ?', [$s])
                  ->orWhereRaw('LOWER(COALESCE(driver_phone, \'\')) LIKE ?', [$s])
                  ->orWhereRaw('LOWER(COALESCE(pickup_address, \'\')) LIKE ?', [$s])
                  ->orWhereRaw('LOWER(COALESCE(drop_address, \'\')) LIKE ?', [$s])
                  ->orWhereRaw('LOWER(COALESCE(vehicle_category, \'\')) LIKE ?', [$s])
                  ->orWhereRaw('LOWER(COALESCE(otp, \'\')) LIKE ?', [$s])
                  ->orWhereRaw('LOWER(COALESCE(status, \'\')) LIKE ?', [$s]);
            });
        }

        $rides = $query->orderBy('created_at', 'desc')->paginate(15)->withQueryString();

        $counts = [
            'all' => NammaRide::count(),
            'requested' => NammaRide::where('status', 'requested')->count(),
            'in_progress' => NammaRide::whereIn('status', ['accepted', 'in_progress'])->count(),
            'completed' => NammaRide::where('status', 'completed')->count(),
            'cancelled' => NammaRide::where('status', 'cancelled')->count(),
        ];

        return view('admin.rides', compact('rides', 'counts', 'currentAdmin'));
    }

    /**
     * Fare & Pricing Management (City Tiers + Car Rentals)
     */
    public function fares()
    {
        $currentAdmin = $this->getAuthenticatedAdmin();
        $fares = NammaFare::all();
        $rentalFares = NammaRentalFare::all();
        return view('admin.fares', compact('fares', 'rentalFares', 'currentAdmin'));
    }

    /**
     * Update Vehicle Tier Fare
     */
    public function updateFare(Request $request, $id)
    {
        $currentAdmin = $this->getAuthenticatedAdmin();
        if ($currentAdmin && !$currentAdmin->canAction('fares')) {
            return redirect()->back()->with('error', 'Action Restricted: You have view-only access to Fare Settings.');
        }

        $request->validate([
            'base_fare' => 'required|numeric|min:0',
            'per_km_rate' => 'required|numeric|min:0',
            'min_fare' => 'required|numeric|min:0',
            'description' => 'nullable|string',
        ]);

        $fare = NammaFare::findOrFail($id);
        $fare->update([
            'base_fare' => $request->base_fare,
            'per_km_rate' => $request->per_km_rate,
            'min_fare' => $request->min_fare,
            'description' => $request->description,
            'is_active' => $request->has('is_active'),
        ]);

        return redirect()->back()->with('success', "Rates for {$fare->vehicle_category} updated in Database and Live Synced with Apps!");
    }

    /**
     * Update Car Rental Daily Fare
     */
    public function updateRentalFare(Request $request, $id)
    {
        $currentAdmin = $this->getAuthenticatedAdmin();
        if ($currentAdmin && !$currentAdmin->canAction('fares')) {
            return redirect()->back()->with('error', 'Action Restricted: You have view-only access to Fare Settings.');
        }

        $request->validate([
            'daily_price' => 'required|numeric|min:0',
            'car_model' => 'nullable|string',
            'capacity' => 'nullable|string',
        ]);

        $rental = NammaRentalFare::findOrFail($id);
        $rental->update([
            'daily_price' => $request->daily_price,
            'car_model' => $request->car_model ?? $rental->car_model,
            'capacity' => $request->capacity ?? $rental->capacity,
            'is_active' => $request->has('is_active'),
        ]);

        return redirect()->back()->with('success', "Rental Rate for {$rental->name} updated to ₹{$rental->daily_price}/day in Database and Live Synced!");
    }

    /**
     * Zone with Google Map & Real-Time Online Driver Locator (No Hubs, No Dummy Data)
     */
    public function areas()
    {
        $currentAdmin = $this->getAuthenticatedAdmin();

        $districts = [
            'All'         => ['name' => 'All Tamil Nadu Districts', 'lat' => 11.1271, 'lng' => 78.6569, 'zoom' => 7],
            'Coimbatore'  => ['name' => 'Coimbatore',  'lat' => 11.0168, 'lng' => 76.9558, 'zoom' => 13],
            'Chennai'     => ['name' => 'Chennai',     'lat' => 13.0827, 'lng' => 80.2707, 'zoom' => 12],
            'Madurai'     => ['name' => 'Madurai',     'lat' => 9.9252,  'lng' => 78.1198, 'zoom' => 13],
            'Salem'       => ['name' => 'Salem',       'lat' => 11.6643, 'lng' => 78.1460, 'zoom' => 13],
            'Trichy'      => ['name' => 'Trichy',      'lat' => 10.7905, 'lng' => 78.7047, 'zoom' => 13],
            'Tiruppur'    => ['name' => 'Tiruppur',    'lat' => 11.1085, 'lng' => 77.3411, 'zoom' => 13],
            'Erode'       => ['name' => 'Erode',       'lat' => 11.3410, 'lng' => 77.7172, 'zoom' => 13],
            'Tirunelveli' => ['name' => 'Tirunelveli', 'lat' => 8.7139,  'lng' => 77.7567, 'zoom' => 13],
            'Vellore'     => ['name' => 'Vellore',     'lat' => 12.9165, 'lng' => 79.1325, 'zoom' => 13],
            'Thanjavur'   => ['name' => 'Thanjavur',   'lat' => 10.7870, 'lng' => 79.1378, 'zoom' => 13],
        ];

        // Append any distinct district/city stored in DB drivers if not already present
        $dbDistricts = NammaDriverRegister::select('district', 'city')
            ->get()
            ->flatMap(fn ($d) => array_filter([$d->district, $d->city]))
            ->map(fn ($v) => trim($v))
            ->unique();

        foreach ($dbDistricts as $distName) {
            if ($distName !== '' && !isset($districts[$distName])) {
                $districts[$distName] = ['name' => $distName, 'lat' => 11.0168, 'lng' => 76.9558, 'zoom' => 12];
            }
        }

        // Only real online drivers with real GPS coordinates
        $onlineDrivers = NammaDriverRegister::where('is_online', true)
            ->whereNotNull('current_lat')
            ->whereNotNull('current_lng')
            ->get();

        return view('admin.areas', compact('districts', 'onlineDrivers', 'currentAdmin'));
    }

    /**
     * Build unified real DB payment ledger rows (Ride Fares + Driver Onboarding Fees)
     */
    protected function buildPaymentRecords(Request $request)
    {
        $records = collect();

        $rides = NammaRide::orderBy('created_at', 'desc')->get();
        foreach ($rides as $ride) {
            if ((float) $ride->fare_amount <= 0) {
                continue;
            }
            $payStatus = strtolower($ride->payment_status ?? ($ride->status === 'completed' ? 'completed' : 'pending'));
            $records->push([
                'txn_id'         => $ride->booking_id,
                'type'           => 'ride',
                'type_label'     => 'Trip Fare',
                'payer_name'     => $ride->user_name ?? 'Passenger',
                'payer_phone'    => $ride->user_phone ?? '-',
                'partner_name'   => $ride->driver_name ?? '-',
                'vehicle'        => $ride->vehicle_category ?? '-',
                'route_or_note'  => trim(($ride->pickup_address ?? '') . ' -> ' . ($ride->drop_address ?? ''), ' ->'),
                'payment_method' => $ride->payment_method ?? 'Cash / UPI',
                'amount'         => (float) $ride->fare_amount,
                'status'         => $payStatus === 'paid' || $payStatus === 'completed' ? 'completed' : $payStatus,
                'date'           => $ride->completed_at ?? $ride->created_at,
            ]);
        }

        $drivers = NammaDriverRegister::orderBy('created_at', 'desc')->get();
        foreach ($drivers as $drv) {
            if ((float) ($drv->payment_amount ?? 0) <= 0) {
                continue;
            }
            $payStatus = strtolower($drv->payment_status ?? 'completed');
            $records->push([
                'txn_id'         => $drv->payment_txn_id ?: ($drv->driver_id ?? "DRV-FEE-{$drv->id}"),
                'type'           => 'onboarding',
                'type_label'     => 'Driver KYC Fee',
                'payer_name'     => $drv->name,
                'payer_phone'    => $drv->phone ?? '-',
                'partner_name'   => $drv->driver_id ?? '-',
                'vehicle'        => $drv->vehicle_category ?? '-',
                'route_or_note'  => 'Partner Verification Fee (' . ($drv->area ?? 'Zone') . ')',
                'payment_method' => $drv->payment_method ?? 'Razorpay / UPI',
                'amount'         => (float) $drv->payment_amount,
                'status'         => $payStatus === 'paid' || $payStatus === 'completed' ? 'completed' : $payStatus,
                'date'           => $drv->created_at,
            ]);
        }

        $records = $records->sortByDesc('date')->values();

        if ($request->filled('type') && $request->type !== 'all') {
            $type = $request->type;
            $records = $records->filter(fn ($r) => $r['type'] === $type)->values();
        }

        if ($request->filled('status') && $request->status !== 'all') {
            $status = strtolower($request->status);
            $records = $records->filter(fn ($r) => strtolower($r['status']) === $status)->values();
        }

        if ($request->filled('search')) {
            $q = strtolower(trim($request->search));
            $records = $records->filter(function ($r) use ($q) {
                return str_contains(strtolower((string) $r['txn_id']), $q)
                    || str_contains(strtolower((string) $r['payer_name']), $q)
                    || str_contains(strtolower((string) $r['payer_phone']), $q)
                    || str_contains(strtolower((string) $r['partner_name']), $q)
                    || str_contains(strtolower((string) $r['payment_method']), $q)
                    || str_contains(strtolower((string) $r['route_or_note']), $q)
                    || str_contains(strtolower((string) $r['type_label']), $q);
            })->values();
        }

        return $records;
    }

    /**
     * Payments Ledger & Reports (Excel + PDF Export)
     */
    public function payments(Request $request)
    {
        $currentAdmin = $this->getAuthenticatedAdmin();
        $payments = $this->buildPaymentRecords($request);

        $summary = [
            'total_amount'      => $payments->where('status', 'completed')->sum('amount'),
            'ride_amount'       => $payments->where('type', 'ride')->where('status', 'completed')->sum('amount'),
            'onboarding_amount' => $payments->where('type', 'onboarding')->where('status', 'completed')->sum('amount'),
            'total_count'       => $payments->count(),
        ];

        return view('admin.payments', compact('payments', 'summary', 'currentAdmin'));
    }

    /**
     * Download Payments Ledger as Excel-ready CSV (.csv with UTF-8 BOM)
     */
    public function exportPaymentsExcel(Request $request)
    {
        $payments = $this->buildPaymentRecords($request);
        $filename = 'namma_taxi_payments_' . date('Ymd_His') . '.csv';

        $headers = [
            'Content-Type'        => 'text/csv; charset=UTF-8',
            'Content-Disposition' => "attachment; filename=\"{$filename}\"",
        ];

        $callback = function () use ($payments) {
            $handle = fopen('php://output', 'w');
            // UTF-8 BOM so Microsoft Excel opens Rupee symbol cleanly
            fwrite($handle, "\xEF\xBB\xBF");
            fputcsv($handle, [
                'Transaction ID',
                'Category',
                'Payer Name',
                'Phone',
                'Partner / Driver ID',
                'Vehicle',
                'Details',
                'Payment Method',
                'Amount (INR)',
                'Status',
                'Date',
            ]);

            foreach ($payments as $row) {
                fputcsv($handle, [
                    $row['txn_id'],
                    $row['type_label'],
                    $row['payer_name'],
                    $row['payer_phone'],
                    $row['partner_name'],
                    $row['vehicle'],
                    $row['route_or_note'],
                    $row['payment_method'],
                    number_format($row['amount'], 2, '.', ''),
                    ucfirst($row['status']),
                    $row['date'] ? \Carbon\Carbon::parse($row['date'])->format('d M Y h:i A') : '-',
                ]);
            }

            fclose($handle);
        };

        return response()->stream($callback, 200, $headers);
    }

    /**
     * Promotions & Discounts Management (+ Search)
     */
    public function promotions(Request $request)
    {
        $currentAdmin = $this->getAuthenticatedAdmin();
        $query = NammaPromotion::query();

        if ($request->filled('search')) {
            $s = '%' . strtolower(trim($request->search)) . '%';
            $query->where(function ($q) use ($s) {
                $q->whereRaw('LOWER(COALESCE(promo_code, \'\')) LIKE ?', [$s])
                  ->orWhereRaw('LOWER(COALESCE(title, \'\')) LIKE ?', [$s])
                  ->orWhereRaw('LOWER(COALESCE(description, \'\')) LIKE ?', [$s])
                  ->orWhereRaw('LOWER(COALESCE(applicable_app, \'\')) LIKE ?', [$s]);
            });
        }

        $promotions = $query->orderBy('created_at', 'desc')->paginate(10)->withQueryString();

        return view('admin.promotions', compact('promotions', 'currentAdmin'));
    }

    /**
     * Store New Promotion
     */
    public function storePromotion(Request $request)
    {
        $request->validate([
            'promo_code' => 'required|string|unique:namma_promotions,promo_code',
            'title' => 'required|string',
            'discount_percent' => 'required|numeric|min:1|max:100',
            'max_discount' => 'required|numeric|min:0',
            'applicable_app' => 'required|in:user_app,driver_app,both',
        ]);

        NammaPromotion::create([
            'promo_code' => strtoupper(trim($request->promo_code)),
            'title' => trim($request->title),
            'description' => $request->description,
            'discount_percent' => $request->discount_percent,
            'max_discount' => $request->max_discount,
            'valid_until' => $request->valid_until,
            'applicable_app' => $request->applicable_app,
            'is_active' => $request->has('is_active'),
        ]);

        return redirect()->back()->with('success', "Promotion code {$request->promo_code} created successfully!");
    }

    /**
     * Update Promotion
     */
    public function updatePromotion(Request $request, $id)
    {
        $promo = NammaPromotion::findOrFail($id);

        $promo->update([
            'promo_code' => strtoupper(trim($request->promo_code)),
            'title' => trim($request->title),
            'description' => $request->description,
            'discount_percent' => $request->discount_percent,
            'max_discount' => $request->max_discount,
            'valid_until' => $request->valid_until,
            'applicable_app' => $request->applicable_app,
            'is_active' => $request->has('is_active'),
        ]);

        return redirect()->back()->with('success', "Promotion {$promo->promo_code} updated successfully!");
    }

    /**
     * Delete Promotion
     */
    public function deletePromotion($id)
    {
        $promo = NammaPromotion::findOrFail($id);
        $code = $promo->promo_code;
        $promo->delete();

        return redirect()->back()->with('success', "Promotion {$code} removed successfully.");
    }

    /**
     * Namma Taxi Settings (User App Settings)
     */
    public function settingsTaxi()
    {
        $currentAdmin = $this->getAuthenticatedAdmin();
        return view('admin.settings_taxi', compact('currentAdmin'));
    }

    /**
     * Namma Driver Settings (Driver App Settings)
     */
    public function settingsDriver()
    {
        $currentAdmin = $this->getAuthenticatedAdmin();
        return view('admin.settings_driver', compact('currentAdmin'));
    }

    /**
     * Notifications Broadcast Console Page
     */
    public function notifications()
    {
        $currentAdmin = $this->getAuthenticatedAdmin();
        $userCount = NammaUserRegister::count();
        $driverCount = NammaDriverRegister::count();
        $tokensCount = \App\Models\NammaDeviceToken::count();

        // 1. Auto-deactivate any broadcasts whose expiry date/time has passed
        \App\Models\NammaBroadcastNotification::where('is_active', true)
            ->whereNotNull('expires_at')
            ->where('expires_at', '<=', now())
            ->update(['is_active' => false]);

        // 2. Active broadcasts currently live and unexpired on devices
        $activeBroadcasts = \App\Models\NammaBroadcastNotification::where('is_active', true)
            ->where(function ($q) {
                $q->whereNull('expires_at')
                  ->orWhere('expires_at', '>', now());
            })
            ->latest()
            ->limit(10)
            ->get();

        // 3. Complete sent history log (preserved forever with audit trail)
        $broadcastHistory = \App\Models\NammaBroadcastNotification::latest()
            ->limit(30)
            ->get();

        return view('admin.notifications', compact(
            'currentAdmin',
            'userCount',
            'driverCount',
            'activeBroadcasts',
            'broadcastHistory',
            'tokensCount'
        ));
    }

    /**
     * Push Notification Broadcast to all installed devices with internet on
     */
    public function pushNotification(Request $request)
    {
        $request->validate([
            'title'      => 'required|string|max:120',
            'message'    => 'required|string|max:500',
            'target_app' => 'required|string',
            'expires_at' => 'nullable|date',
        ]);

        $rawTarget = (string) $request->input('target_app');
        $lower = strtolower($rawTarget);
        if (str_contains($lower, 'both') || $lower === 'all') {
            $targetSlug = 'both';
        } elseif (str_contains($lower, 'driver')) {
            $targetSlug = 'driver';
        } elseif (str_contains($lower, 'user') || str_contains($lower, 'taxi')) {
            $targetSlug = 'user';
        } else {
            $targetSlug = 'both';
        }

        $expiresAt = null;
        if ($request->filled('expires_at')) {
            $expiresAt = \Carbon\Carbon::parse($request->expires_at);
            if ($expiresAt->isPast()) {
                return redirect()->back()->withErrors([
                    'expires_at' => 'Notification expiry time cannot be in the past!',
                ]);
            }
        }

        // 1. Dispatch FCM Push to topics & registered devices
        $result = \App\Services\FcmPushService::broadcast($targetSlug, $request->title, $request->message);

        // 2. Persist in database with exact send timestamp and auto-deactivate expiry timestamp
        \App\Models\NammaBroadcastNotification::create([
            'target_app'       => $targetSlug,
            'title'            => trim($request->title),
            'message'          => trim($request->message),
            'recipients_count' => $result['tokens_count'] ?? 0,
            'is_active'        => true,
            'expires_at'       => $expiresAt,
            'created_at'       => $request->filled('send_time') ? \Carbon\Carbon::parse($request->send_time) : now(),
        ]);

        $targetLabel = match($targetSlug) {
            'user'   => 'Namma Taxi User App devices',
            'driver' => 'Namma Driver Partner devices',
            default  => 'All installed devices (Users + Drivers)',
        };

        return redirect()->back()->with(
            'success',
            "Push Notification '{$request->title}' broadcasted to {$targetLabel} successfully!"
        );
    }

    /**
     * Delete notification from active devices while preserving in Sent History
     */
    public function deleteActiveNotification($id)
    {
        $notif = \App\Models\NammaBroadcastNotification::find($id);
        if ($notif) {
            $notif->is_active = false;
            $notif->save();
        }

        return redirect()->back()->with(
            'success',
            "Active notification removed from user/driver devices and safely preserved in Sent History log!"
        );
    }

    /**
     * Banners Management View
     */
    public function banners(Request $request)
    {
        $currentAdmin = $this->getAuthenticatedAdmin();
        $query = \App\Models\NammaBanner::query();

        if ($request->filled('search')) {
            $s = '%' . strtolower(trim($request->search)) . '%';
            $query->where(function ($q) use ($s) {
                $q->whereRaw('LOWER(COALESCE(name, \'\')) LIKE ?', [$s])
                  ->orWhereRaw('LOWER(COALESCE(description, \'\')) LIKE ?', [$s]);
            });
        }

        $banners = $query->orderBy('created_at', 'desc')->paginate(12)->withQueryString();
        $totalBanners = \App\Models\NammaBanner::count();
        $activeBanners = \App\Models\NammaBanner::where('is_active', true)->count();

        return view('admin.banners', compact('banners', 'currentAdmin', 'totalBanners', 'activeBanners'));
    }

    /**
     * Store New Banner
     */
    public function storeBanner(Request $request)
    {
        $request->validate([
            'name' => 'required|string|max:150',
            'link' => 'nullable|string|max:500',
            'expired_date' => 'nullable|date',
            'description' => 'nullable|string|max:1000',
            'image' => 'required|image|mimes:jpeg,png,jpg,webp,gif|max:8192',
        ]);

        $imagePath = '';
        if ($request->hasFile('image')) {
            $file = $request->file('image');
            $filename = 'banner_' . time() . '_' . uniqid() . '.' . $file->getClientOriginalExtension();
            $uploadDir = public_path('uploads/banners');
            if (!file_exists($uploadDir)) {
                mkdir($uploadDir, 0755, true);
            }
            $file->move($uploadDir, $filename);
            $imagePath = 'uploads/banners/' . $filename;
        }

        \App\Models\NammaBanner::create([
            'name' => trim($request->name),
            'link' => $request->filled('link') ? trim($request->link) : null,
            'expired_date' => $request->expired_date,
            'description' => $request->description,
            'image' => $imagePath,
            'is_active' => true,
        ]);

        return redirect()->back()->with('success', "Banner '{$request->name}' created and published successfully!");
    }

    /**
     * Delete Banner
     */
    public function deleteBanner($id)
    {
        $banner = \App\Models\NammaBanner::findOrFail($id);
        if ($banner->image && file_exists(public_path($banner->image))) {
            @unlink(public_path($banner->image));
        }
        $banner->delete();

        return redirect()->back()->with('success', 'Banner removed successfully!');
    }

    /**
     * Toggle Banner Active State
     */
    public function toggleBanner($id)
    {
        $banner = \App\Models\NammaBanner::findOrFail($id);
        $banner->is_active = !$banner->is_active;
        $banner->save();

        $status = $banner->is_active ? 'activated' : 'deactivated';
        return redirect()->back()->with('success', "Banner '{$banner->name}' {$status} successfully!");
    }
}
