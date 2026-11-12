<?php

namespace App\Http\Controllers;

use App\Models\NammaAdmin;
use App\Models\NammaDriverRegister;
use App\Models\NammaUserRegister;
use App\Models\NammaRide;
use App\Models\NammaFare;
use App\Models\NammaPromotion;
use App\Services\JwtService;
use Illuminate\Http\Request;
use Illuminate\Support\Facades\Hash;

class AdminController extends Controller
{
    /**
     * Get currently authenticated admin or null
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
                    ->first();
                if ($admin) {
                    session(['admin_id' => $admin->id]);
                    return $admin;
                }
            }
        }

        // Auto-login fallback to default super admin if none selected yet
        $default = NammaAdmin::where('role', 'super_admin')->first();
        if ($default) {
            session(['admin_id' => $default->id]);
            return $default;
        }

        return null;
    }

    /**
     * Show Admin Login Page
     */
    public function showLogin()
    {
        return view('admin.login');
    }

    /**
     * Handle Admin Login with 2-Day JWT Token stored in DB
     */
    public function handleLogin(Request $request)
    {
        $request->validate([
            'email' => 'required|email',
            'password' => 'required',
        ]);

        $admin = NammaAdmin::where('email', trim($request->email))->first();

        if (!$admin || !Hash::check($request->password, $admin->password)) {
            return redirect()->back()->with('error', 'Invalid email or password. Please verify credentials.');
        }

        if ($admin->status !== 'active') {
            return redirect()->back()->with('error', 'This admin account has been suspended. Please contact Super Admin.');
        }

        // Generate 2-Day JWT Token
        $token = JwtService::generateAdminToken($admin, 2);
        $expiresAt = now()->addDays(2);

        // Store JWT token and expiration in DB
        $admin->update([
            'jwt_token' => $token,
            'token_expires_at' => $expiresAt,
            'last_login_at' => now(),
        ]);

        session(['admin_id' => $admin->id]);

        // Attach cookie for 2 days (2880 minutes)
        return redirect('/admin')
            ->cookie('admin_token', $token, 2880)
            ->with('success', "Welcome back, {$admin->name}! Authenticated with 2-day JWT token.");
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
        session()->forget('admin_id');

        return redirect('/admin/login')
            ->withoutCookie('admin_token')
            ->with('success', 'Logged out successfully.');
    }

    /**
     * Super Admin & Admin Team Management (CRUD)
     */
    public function admins()
    {
        $currentAdmin = $this->getAuthenticatedAdmin();
        $admins = NammaAdmin::orderBy('created_at', 'desc')->paginate(10);
        return view('admin.admins', compact('admins', 'currentAdmin'));
    }

    /**
     * Store New Admin or Super Admin
     */
    public function storeAdmin(Request $request)
    {
        $request->validate([
            'name' => 'required|string|max:100',
            'email' => 'required|email|unique:namma_admins,email',
            'phone' => 'nullable|string|max:20',
            'password' => 'required|min:6',
            'role' => 'required|in:super_admin,admin',
            'status' => 'required|in:active,inactive',
        ]);

        NammaAdmin::create([
            'name' => trim($request->name),
            'email' => trim($request->email),
            'phone' => trim($request->phone),
            'password' => Hash::make($request->password),
            'role' => $request->role,
            'status' => $request->status,
        ]);

        return redirect()->back()->with('success', "Admin account for {$request->name} created successfully!");
    }

    /**
     * Update Existing Admin
     */
    public function updateAdmin(Request $request, $id)
    {
        $request->validate([
            'name' => 'required|string|max:100',
            'email' => "required|email|unique:namma_admins,email,{$id}",
            'phone' => 'nullable|string|max:20',
            'role' => 'required|in:super_admin,admin',
            'status' => 'required|in:active,inactive',
        ]);

        $admin = NammaAdmin::findOrFail($id);
        $data = [
            'name' => trim($request->name),
            'email' => trim($request->email),
            'phone' => trim($request->phone),
            'role' => $request->role,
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
            $s = trim($request->search);
            $query->where(function ($q) use ($s) {
                $q->where('name', 'like', "%{$s}%")
                  ->orWhere('phone', 'like', "%{$s}%")
                  ->orWhere('driver_id', 'like', "%{$s}%")
                  ->orWhere('vehicle_number', 'like', "%{$s}%")
                  ->orWhere('license_number', 'like', "%{$s}%")
                  ->orWhere('area', 'like', "%{$s}%");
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
     * Store New Driver Partner directly from Admin Panel (Matches Driver App Register Form)
     */
    public function storeDriver(Request $request)
    {
        $request->validate([
            'name' => 'required|string|max:100',
            'phone' => 'required|string|max:20|unique:namma_driver_registers,phone',
            'vehicle_category' => 'required|string',
            'vehicle_model' => 'required|string',
            'vehicle_number' => 'required|string|unique:namma_driver_registers,vehicle_number',
            'license_number' => 'required|string|unique:namma_driver_registers,license_number',
        ]);

        // Generate sequential Driver ID
        $driverCount = NammaDriverRegister::count() + 1;
        $driverId = 'DRV-TN-' . $driverCount;

        NammaDriverRegister::create([
            'driver_id' => $driverId,
            'name' => trim($request->name),
            'phone' => trim($request->phone),
            'email' => $request->email ? trim($request->email) : null,
            'city' => $request->city ?? 'Coimbatore',
            'district' => $request->district ?? 'Coimbatore',
            'area' => $request->area ? trim($request->area) : 'Perur',
            'vehicle_category' => $request->vehicle_category,
            'vehicle_model' => trim($request->vehicle_model),
            'vehicle_number' => strtoupper(trim($request->vehicle_number)),
            'license_number' => strtoupper(trim($request->license_number)),
            'account_status' => 'approved',
            'bank_name' => $request->bank_name,
            'branch_name' => $request->branch_name,
            'account_number' => $request->account_number,
            'ifsc_code' => $request->ifsc_code,
            'account_holder_name' => $request->account_holder_name ?? trim($request->name),
            'payment_method' => 'razorpay_upi',
            'payment_status' => 'completed',
            'payment_amount' => 10.00,
            'payment_txn_id' => 'RZP_ADMIN_' . time(),
            'rating' => 5.0,
            'total_trips' => 0,
            'wallet_balance' => 0.0,
            'is_online' => false,
        ]);

        return redirect()->back()->with('success', "New Driver Partner {$driverId} ({$request->name}) registered successfully!");
    }

    /**
     * Update Driver Partner details
     */
    public function updateDriver(Request $request, $id)
    {
        $driver = NammaDriverRegister::findOrFail($id);

        $driver->update([
            'name' => trim($request->name),
            'phone' => trim($request->phone),
            'email' => $request->email ? trim($request->email) : null,
            'area' => $request->area ? trim($request->area) : $driver->area,
            'vehicle_category' => $request->vehicle_category ?? $driver->vehicle_category,
            'vehicle_model' => trim($request->vehicle_model),
            'vehicle_number' => strtoupper(trim($request->vehicle_number)),
            'license_number' => strtoupper(trim($request->license_number)),
            'bank_name' => $request->bank_name ?? $driver->bank_name,
            'account_number' => $request->account_number ?? $driver->account_number,
            'ifsc_code' => $request->ifsc_code ?? $driver->ifsc_code,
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
            $s = trim($request->search);
            $query->where(function ($q) use ($s) {
                $q->where('name', 'like', "%{$s}%")
                  ->orWhere('email', 'like', "%{$s}%");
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
     * Trips (Renamed from Trips & Dispatch)
     */
    public function rides(Request $request)
    {
        $currentAdmin = $this->getAuthenticatedAdmin();
        $query = NammaRide::query();

        if ($request->filled('status') && $request->status !== 'all') {
            $query->where('status', $request->status);
        }

        if ($request->filled('search')) {
            $s = trim($request->search);
            $query->where(function ($q) use ($s) {
                $q->where('booking_id', 'like', "%{$s}%")
                  ->orWhere('user_name', 'like', "%{$s}%")
                  ->orWhere('driver_name', 'like', "%{$s}%")
                  ->orWhere('pickup_address', 'like', "%{$s}%")
                  ->orWhere('drop_address', 'like', "%{$s}%");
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
     * Fare & Pricing Management
     */
    public function fares()
    {
        $currentAdmin = $this->getAuthenticatedAdmin();
        $fares = NammaFare::all();
        return view('admin.fares', compact('fares', 'currentAdmin'));
    }

    /**
     * Update Fare
     */
    public function updateFare(Request $request, $id)
    {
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

        return redirect()->back()->with('success', "Rates for {$fare->vehicle_category} updated successfully!");
    }

    /**
     * Zone (Renamed from Coimbatore Zones) with Map & Driver Locator
     */
    public function areas()
    {
        $currentAdmin = $this->getAuthenticatedAdmin();

        $districts = [
            'Coimbatore' => [
                'name' => 'Coimbatore',
                'lat' => 11.0168,
                'lng' => 76.9558,
                'zoom' => 13,
                'hubs' => [
                    ['name' => 'Gandhipuram', 'zone' => 'Central Hub', 'lat' => 11.0183, 'lng' => 76.9725],
                    ['name' => 'RS Puram', 'zone' => 'West Zone', 'lat' => 11.0086, 'lng' => 76.9469],
                    ['name' => 'Peelamedu', 'zone' => 'East Zone (Airport)', 'lat' => 11.0264, 'lng' => 77.0125],
                    ['name' => 'Perur', 'zone' => 'South-West Hub', 'lat' => 10.9708, 'lng' => 76.9142],
                    ['name' => 'Kovai Pudur', 'zone' => 'South Zone', 'lat' => 10.9385, 'lng' => 76.9421],
                    ['name' => 'Singanallur', 'zone' => 'South-East Zone', 'lat' => 10.9995, 'lng' => 77.0267],
                    ['name' => 'Saravanampatti', 'zone' => 'North Zone (IT Corridor)', 'lat' => 11.0805, 'lng' => 76.9961],
                    ['name' => 'Ukkadam', 'zone' => 'Central-South', 'lat' => 10.9912, 'lng' => 76.9628],
                    ['name' => 'Saibaba Colony', 'zone' => 'North-West', 'lat' => 11.0269, 'lng' => 76.9442],
                    ['name' => 'Thudiyalur', 'zone' => 'North Hub', 'lat' => 11.0772, 'lng' => 76.9389],
                    ['name' => 'Vadavalli', 'zone' => 'West Hub', 'lat' => 11.0206, 'lng' => 76.9031],
                    ['name' => 'Ganapathy', 'zone' => 'Central-East', 'lat' => 11.0372, 'lng' => 76.9822],
                    ['name' => 'Sulur', 'zone' => 'East Suburb', 'lat' => 11.0245, 'lng' => 77.1264],
                    ['name' => 'Pollachi Road', 'zone' => 'South Corridor', 'lat' => 10.8789, 'lng' => 76.9821],
                ],
            ],
            'Chennai' => [
                'name' => 'Chennai',
                'lat' => 13.0827,
                'lng' => 80.2707,
                'zoom' => 12,
                'hubs' => [
                    ['name' => 'Vadapalani', 'zone' => 'Central West', 'lat' => 13.0524, 'lng' => 80.2120],
                    ['name' => 'T Nagar', 'zone' => 'Commercial Hub', 'lat' => 13.0418, 'lng' => 80.2341],
                    ['name' => 'Anna Nagar', 'zone' => 'North West', 'lat' => 13.0850, 'lng' => 80.2101],
                    ['name' => 'Guindy', 'zone' => 'Industrial / Transit', 'lat' => 13.0067, 'lng' => 80.2025],
                    ['name' => 'Velachery', 'zone' => 'South Zone', 'lat' => 12.9815, 'lng' => 80.2180],
                    ['name' => 'OMR (IT Corridor)', 'zone' => 'Expressway', 'lat' => 12.9150, 'lng' => 80.2310],
                ],
            ],
            'Madurai' => [
                'name' => 'Madurai',
                'lat' => 9.9252,
                'lng' => 78.1198,
                'zoom' => 13,
                'hubs' => [
                    ['name' => 'Goripalayam', 'zone' => 'Central North', 'lat' => 9.9320, 'lng' => 78.1310],
                    ['name' => 'Mattuthavani', 'zone' => 'Bus Terminal', 'lat' => 9.9485, 'lng' => 78.1560],
                    ['name' => 'Simmakkal', 'zone' => 'Heritage Central', 'lat' => 9.9275, 'lng' => 78.1250],
                    ['name' => 'KK Nagar', 'zone' => 'East Zone', 'lat' => 9.9230, 'lng' => 78.1480],
                ],
            ],
            'Salem' => [
                'name' => 'Salem',
                'lat' => 11.6643,
                'lng' => 78.1460,
                'zoom' => 13,
                'hubs' => [
                    ['name' => 'Hasthampatti', 'zone' => 'North Central', 'lat' => 11.6780, 'lng' => 78.1520],
                    ['name' => 'Fairlands', 'zone' => 'Commercial Hub', 'lat' => 11.6720, 'lng' => 78.1410],
                    ['name' => 'Suramangalam', 'zone' => 'Junction Area', 'lat' => 11.6850, 'lng' => 78.1170],
                ],
            ],
            'Trichy' => [
                'name' => 'Trichy',
                'lat' => 10.7905,
                'lng' => 78.7047,
                'zoom' => 13,
                'hubs' => [
                    ['name' => 'Thillai Nagar', 'zone' => 'Central Hub', 'lat' => 10.8250, 'lng' => 78.6850],
                    ['name' => 'Cantonment', 'zone' => 'South Zone', 'lat' => 10.8030, 'lng' => 78.6920],
                    ['name' => 'Srirangam', 'zone' => 'North Island', 'lat' => 10.8620, 'lng' => 78.6980],
                ],
            ],
            'Tirunelveli' => [
                'name' => 'Tirunelveli',
                'lat' => 8.7139,
                'lng' => 77.7567,
                'zoom' => 13,
                'hubs' => [
                    ['name' => 'Palayamkottai', 'zone' => 'Oxford Hub', 'lat' => 8.7210, 'lng' => 77.7420],
                    ['name' => 'Junction', 'zone' => 'Transit Hub', 'lat' => 8.7300, 'lng' => 77.7120],
                    ['name' => 'Town', 'zone' => 'Heritage West', 'lat' => 8.7290, 'lng' => 77.6850],
                ],
            ],
        ];

        $coimbatoreAreas = $districts['Coimbatore']['hubs'];

        // Get live online drivers from database
        $onlineDrivers = NammaDriverRegister::where('is_online', true)->get();

        return view('admin.areas', compact('districts', 'coimbatoreAreas', 'onlineDrivers', 'currentAdmin'));
    }

    /**
     * Promotions & Discounts Management
     */
    public function promotions()
    {
        $currentAdmin = $this->getAuthenticatedAdmin();
        $promotions = NammaPromotion::orderBy('created_at', 'desc')->paginate(10);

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
     * Push Notification Dispatch Simulation
     */
    public function pushNotification(Request $request)
    {
        $request->validate([
            'title' => 'required|string',
            'message' => 'required|string',
            'target_app' => 'required|string',
        ]);

        return redirect()->back()->with('success', "Push Notification '{$request->title}' broadcasted to {$request->target_app} devices successfully!");
    }
}
