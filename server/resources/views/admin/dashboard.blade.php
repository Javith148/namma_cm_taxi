@extends('admin.layout')

@section('title', 'Dashboard')
@section('page_title', 'Dashboard Overview')

@section('content')
<div class="space-y-6">

    <!-- DropX Style Page Header Greeting -->
    <div class="flex flex-col sm:flex-row sm:items-center justify-between gap-3 bg-white p-5 rounded-2xl border border-slate-200/80 shadow-dropx">
        <div>
            <h2 class="text-lg font-bold text-slate-900">Welcome to Namma Mobility Hub 👋</h2>
            <p class="text-xs text-slate-500 mt-0.5">Real-time telemetry and management for Namma Taxi (Riders) & Namma Driver (Partners).</p>
        </div>
        <div class="flex items-center gap-2 self-start sm:self-auto text-xs font-semibold text-slate-600 bg-slate-50 px-3 py-1.5 rounded-lg border border-slate-200">
            <i class="fa-regular fa-calendar text-slate-400"></i>
            <span>{{ now()->format('D, d M Y') }}</span>
        </div>
    </div>

    <!-- DropX Metric KPI Cards Grid -->
    <div class="grid grid-cols-1 sm:grid-cols-2 lg:grid-cols-4 gap-4">
        <!-- 1. Total Drivers -->
        <div class="bg-white p-5 rounded-2xl border border-slate-200/80 shadow-dropx hover:shadow-dropx-md transition-shadow">
            <div class="flex items-start justify-between">
                <div>
                    <span class="text-xs font-medium text-slate-500">Driver Partners</span>
                    <h3 class="text-2xl font-bold text-slate-900 mt-1.5 tracking-tight">{{ $totalDrivers }}</h3>
                </div>
                <div class="w-10 h-10 rounded-xl bg-amber-500/10 text-amber-600 flex items-center justify-center text-base">
                    <i class="fa-solid fa-id-card"></i>
                </div>
            </div>
            <div class="mt-4 pt-3 border-t border-slate-100 flex items-center justify-between text-[11px]">
                <span class="text-emerald-600 font-semibold flex items-center gap-1">
                    <i class="fa-solid fa-circle-check text-[9px]"></i> {{ $approvedDrivers }} Verified
                </span>
                <span class="text-amber-600 font-semibold flex items-center gap-1">
                    <i class="fa-solid fa-clock text-[9px]"></i> {{ $pendingDrivers }} Pending
                </span>
            </div>
        </div>

        <!-- 2. Registered Riders -->
        <div class="bg-white p-5 rounded-2xl border border-slate-200/80 shadow-dropx hover:shadow-dropx-md transition-shadow">
            <div class="flex items-start justify-between">
                <div>
                    <span class="text-xs font-medium text-slate-500">Registered Riders</span>
                    <h3 class="text-2xl font-bold text-slate-900 mt-1.5 tracking-tight">{{ $totalUsers }}</h3>
                </div>
                <div class="w-10 h-10 rounded-xl bg-blue-500/10 text-blue-600 flex items-center justify-center text-base">
                    <i class="fa-solid fa-user-group"></i>
                </div>
            </div>
            <div class="mt-4 pt-3 border-t border-slate-100 flex items-center justify-between text-[11px]">
                <span class="text-slate-500 font-medium">Passenger Base</span>
                <a href="{{ url('/admin/users') }}" class="text-amber-600 hover:text-amber-700 font-semibold flex items-center gap-1">
                    Manage <i class="fa-solid fa-arrow-right text-[8px]"></i>
                </a>
            </div>
        </div>

        <!-- 3. Trips & Bookings -->
        <div class="bg-white p-5 rounded-2xl border border-slate-200/80 shadow-dropx hover:shadow-dropx-md transition-shadow">
            <div class="flex items-start justify-between">
                <div>
                    <span class="text-xs font-medium text-slate-500">Total Bookings</span>
                    <h3 class="text-2xl font-bold text-slate-900 mt-1.5 tracking-tight">{{ $totalRides }}</h3>
                </div>
                <div class="w-10 h-10 rounded-xl bg-emerald-500/10 text-emerald-600 flex items-center justify-center text-base">
                    <i class="fa-solid fa-route"></i>
                </div>
            </div>
            <div class="mt-4 pt-3 border-t border-slate-100 flex items-center justify-between text-[11px]">
                <span class="text-emerald-600 font-semibold flex items-center gap-1">
                    <i class="fa-solid fa-check text-[9px]"></i> {{ $completedRides }} Completed
                </span>
                <span class="text-blue-600 font-semibold flex items-center gap-1">
                    <i class="fa-solid fa-car-side text-[9px]"></i> {{ $activeRides }} Active
                </span>
            </div>
        </div>

        <!-- 4. Total Platform Volume -->
        <div class="bg-white p-5 rounded-2xl border border-slate-200/80 shadow-dropx hover:shadow-dropx-md transition-shadow">
            <div class="flex items-start justify-between">
                <div>
                    <span class="text-xs font-medium text-slate-500">Platform Volume</span>
                    <h3 class="text-2xl font-bold text-slate-900 mt-1.5 tracking-tight">₹{{ number_format($totalRevenue, 2) }}</h3>
                </div>
                <div class="w-10 h-10 rounded-xl bg-purple-500/10 text-purple-600 flex items-center justify-center text-base">
                    <i class="fa-solid fa-indian-rupee-sign"></i>
                </div>
            </div>
            <div class="mt-4 pt-3 border-t border-slate-100 flex items-center justify-between text-[11px]">
                <span class="text-slate-500 font-medium">Onboarding Fees:</span>
                <span class="text-purple-700 font-semibold">₹{{ number_format($driverFeesCollected, 2) }}</span>
            </div>
        </div>
    </div>

    <!-- DropX Style Analytics & Visual Charts Row -->
    <div class="grid grid-cols-1 lg:grid-cols-12 gap-5">
        <!-- Trip & Revenue Activity Bar/Line Chart (8 Cols) -->
        <div class="lg:col-span-8 bg-white p-5 rounded-2xl border border-slate-200/80 shadow-dropx">
            <div class="flex items-center justify-between mb-4">
                <div>
                    <h4 class="text-sm font-bold text-slate-900">Trip Volume & Revenue Trends</h4>
                    <p class="text-[11px] text-slate-400">Coimbatore daily booking dispatch vs completed fares</p>
                </div>
                <div class="flex items-center gap-1 text-[11px] font-semibold text-slate-600 bg-slate-100 p-1 rounded-lg">
                    <button class="px-2.5 py-1 rounded bg-white shadow-dropx text-slate-900">7 Days</button>
                    <button class="px-2.5 py-1 text-slate-500 hover:text-slate-900">30 Days</button>
                </div>
            </div>
            <div class="h-64">
                <canvas id="tripsRevenueChart"></canvas>
            </div>
        </div>

        <!-- Fleet Vehicle Distribution Doughnut Chart (4 Cols) -->
        <div class="lg:col-span-4 bg-white p-5 rounded-2xl border border-slate-200/80 shadow-dropx flex flex-col justify-between">
            <div>
                <h4 class="text-sm font-bold text-slate-900">Vehicle Category Fleet</h4>
                <p class="text-[11px] text-slate-400">Active vehicle breakdown across Coimbatore</p>
            </div>
            <div class="h-48 my-3 flex items-center justify-center">
                <canvas id="vehicleDoughnutChart"></canvas>
            </div>
            <div class="grid grid-cols-2 gap-2 pt-3 border-t border-slate-100 text-xs">
                <div class="flex items-center gap-2">
                    <span class="w-2.5 h-2.5 rounded-full bg-amber-500"></span>
                    <span class="text-slate-600">Auto: <strong class="text-slate-900">{{ $vehicleStats['Auto'] ?? 0 }}</strong></span>
                </div>
                <div class="flex items-center gap-2">
                    <span class="w-2.5 h-2.5 rounded-full bg-blue-500"></span>
                    <span class="text-slate-600">Mini: <strong class="text-slate-900">{{ $vehicleStats['Mini'] ?? 0 }}</strong></span>
                </div>
                <div class="flex items-center gap-2">
                    <span class="w-2.5 h-2.5 rounded-full bg-indigo-500"></span>
                    <span class="text-slate-600">Sedan: <strong class="text-slate-900">{{ $vehicleStats['Sedan'] ?? 0 }}</strong></span>
                </div>
                <div class="flex items-center gap-2">
                    <span class="w-2.5 h-2.5 rounded-full bg-red-500"></span>
                    <span class="text-slate-600">SUV: <strong class="text-slate-900">{{ $vehicleStats['SUV'] ?? 0 }}</strong></span>
                </div>
            </div>
        </div>
    </div>

    <!-- PENDING APPROVALS QUEUE (If any driver is pending) -->
    @if($pendingDrivers > 0)
        <div class="bg-white rounded-2xl border border-amber-200 shadow-dropx overflow-hidden">
            <div class="p-4 sm:p-5 border-b border-amber-100 bg-amber-50/50 flex flex-col sm:flex-row sm:items-center justify-between gap-3">
                <div class="flex items-center gap-3">
                    <div class="w-9 h-9 rounded-xl bg-amber-500 text-slate-950 flex items-center justify-center font-bold text-sm shadow-sm">
                        <i class="fa-solid fa-clock-rotate-left"></i>
                    </div>
                    <div>
                        <h4 class="text-sm font-bold text-slate-900">
                            {{ $pendingDrivers }} Driver Partner(s) Awaiting KYC Verification
                        </h4>
                        <p class="text-[11px] text-slate-500">Review Driving License, RC Book & ₹10 Onboarding fee status</p>
                    </div>
                </div>
                <a href="{{ url('/admin/drivers?status=pending') }}" class="px-3 py-1.5 rounded-lg bg-white hover:bg-slate-50 border border-amber-200 text-amber-800 font-semibold text-xs transition-colors self-start sm:self-auto shadow-dropx">
                    View Verification Queue <i class="fa-solid fa-arrow-right text-[10px] ml-1"></i>
                </a>
            </div>

            <div class="overflow-x-auto">
                <table class="w-full text-left text-xs border-collapse">
                    <thead>
                        <tr class="bg-slate-50/60 text-slate-500 border-b border-slate-100 font-semibold text-[11px] uppercase tracking-wider">
                            <th class="py-3 px-4">Driver ID</th>
                            <th class="py-3 px-4">Partner</th>
                            <th class="py-3 px-4">Vehicle Model</th>
                            <th class="py-3 px-4">Operating Area</th>
                            <th class="py-3 px-4">Verification Fee</th>
                            <th class="py-3 px-4 text-right">Quick Decision</th>
                        </tr>
                    </thead>
                    <tbody class="divide-y divide-slate-100">
                        @foreach($pendingApprovalList as $driver)
                            <tr class="hover:bg-slate-50/50 transition-colors">
                                <td class="py-3 px-4 font-bold font-mono text-slate-800">
                                    {{ $driver->driver_id }}
                                </td>
                                <td class="py-3 px-4">
                                    <p class="font-bold text-slate-900">{{ $driver->name }}</p>
                                    <p class="text-[11px] text-slate-500 font-mono">{{ $driver->phone }}</p>
                                </td>
                                <td class="py-3 px-4">
                                    <p class="font-medium text-slate-800">{{ $driver->vehicle_model }}</p>
                                    <p class="text-[11px] text-slate-400 font-mono">{{ $driver->vehicle_number }}</p>
                                </td>
                                <td class="py-3 px-4 text-slate-600">
                                    {{ $driver->area ?? 'Coimbatore' }}, {{ $driver->district ?? 'Coimbatore' }}
                                </td>
                                <td class="py-3 px-4">
                                    <span class="inline-flex items-center gap-1 px-2 py-0.5 rounded-full text-[10px] font-bold bg-emerald-50 text-emerald-700 border border-emerald-200">
                                        <i class="fa-solid fa-check text-[8px]"></i> ₹10 Paid
                                    </span>
                                </td>
                                <td class="py-3 px-4 text-right">
                                    <div class="flex items-center justify-end gap-2">
                                        <form action="{{ url('/admin/drivers/' . $driver->id . '/approve') }}" method="POST">
                                            @csrf
                                            <button type="submit" class="px-3 py-1 rounded-lg bg-emerald-600 hover:bg-emerald-700 text-white font-semibold text-xs shadow-dropx transition-colors">
                                                Approve
                                            </button>
                                        </form>
                                        <a href="{{ url('/admin/drivers?search=' . $driver->phone) }}" class="px-2.5 py-1 rounded-lg bg-slate-100 hover:bg-slate-200 text-slate-700 font-semibold text-xs transition-colors">
                                            Inspect
                                        </a>
                                    </div>
                                </td>
                            </tr>
                        @endforeach
                    </tbody>
                </table>
            </div>
        </div>
    @endif

    <!-- DropX Style Dual Tables: Recent Driver Registrations & Recent Bookings -->
    <div class="grid grid-cols-1 lg:grid-cols-2 gap-5">
        <!-- Recent Driver Registrations -->
        <div class="bg-white rounded-2xl border border-slate-200/80 shadow-dropx overflow-hidden flex flex-col justify-between">
            <div>
                <div class="p-4 sm:p-5 border-b border-slate-100 flex items-center justify-between">
                    <div>
                        <h4 class="text-sm font-bold text-slate-900">Recent Driver Partners</h4>
                        <p class="text-[11px] text-slate-400">Sequential driver onboarding list</p>
                    </div>
                    <a href="{{ url('/admin/drivers') }}" class="text-xs font-semibold text-amber-600 hover:text-amber-700 flex items-center gap-1">
                        View All <i class="fa-solid fa-chevron-right text-[9px]"></i>
                    </a>
                </div>

                <div class="overflow-x-auto">
                    <table class="w-full text-left text-xs border-collapse">
                        <thead>
                            <tr class="bg-slate-50/70 text-slate-500 border-b border-slate-100 text-[11px] font-semibold uppercase tracking-wider">
                                <th class="py-3 px-4">ID</th>
                                <th class="py-3 px-4">Driver</th>
                                <th class="py-3 px-4">Vehicle</th>
                                <th class="py-3 px-4">Status</th>
                            </tr>
                        </thead>
                        <tbody class="divide-y divide-slate-100">
                            @forelse($recentDrivers as $driver)
                                <tr class="hover:bg-slate-50/50 transition-colors">
                                    <td class="py-3 px-4 font-mono font-bold text-slate-800">
                                        {{ $driver->driver_id }}
                                    </td>
                                    <td class="py-3 px-4">
                                        <p class="font-bold text-slate-900">{{ $driver->name }}</p>
                                        <p class="text-[11px] text-slate-500 font-mono">{{ $driver->phone }}</p>
                                    </td>
                                    <td class="py-3 px-4">
                                        <p class="font-medium text-slate-800">{{ $driver->vehicle_category }}</p>
                                        <p class="text-[10px] text-slate-400">{{ $driver->vehicle_number }}</p>
                                    </td>
                                    <td class="py-3 px-4">
                                        @if($driver->account_status === 'approved')
                                            <span class="px-2 py-0.5 rounded-full font-semibold text-[10px] bg-emerald-50 text-emerald-700 border border-emerald-200">Approved</span>
                                        @elseif($driver->account_status === 'rejected')
                                            <span class="px-2 py-0.5 rounded-full font-semibold text-[10px] bg-red-50 text-red-700 border border-red-200">Rejected</span>
                                        @else
                                            <span class="px-2 py-0.5 rounded-full font-semibold text-[10px] bg-amber-50 text-amber-700 border border-amber-200">Pending</span>
                                        @endif
                                    </td>
                                </tr>
                            @empty
                                <tr>
                                    <td colspan="4" class="py-6 text-center text-slate-400">No driver records found.</td>
                                </tr>
                            @endforelse
                        </tbody>
                    </table>
                </div>
            </div>
        </div>

        <!-- Recent Passenger Bookings -->
        <div class="bg-white rounded-2xl border border-slate-200/80 shadow-dropx overflow-hidden flex flex-col justify-between">
            <div>
                <div class="p-4 sm:p-5 border-b border-slate-100 flex items-center justify-between">
                    <div>
                        <h4 class="text-sm font-bold text-slate-900">Recent Passenger Bookings</h4>
                        <p class="text-[11px] text-slate-400">Live rides requested via User App</p>
                    </div>
                    <a href="{{ url('/admin/rides') }}" class="text-xs font-semibold text-amber-600 hover:text-amber-700 flex items-center gap-1">
                        View All <i class="fa-solid fa-chevron-right text-[9px]"></i>
                    </a>
                </div>

                <div class="overflow-x-auto">
                    <table class="w-full text-left text-xs border-collapse">
                        <thead>
                            <tr class="bg-slate-50/70 text-slate-500 border-b border-slate-100 text-[11px] font-semibold uppercase tracking-wider">
                                <th class="py-3 px-4">Booking</th>
                                <th class="py-3 px-4">Rider / Route</th>
                                <th class="py-3 px-4">Fare</th>
                                <th class="py-3 px-4">Status</th>
                            </tr>
                        </thead>
                        <tbody class="divide-y divide-slate-100">
                            @forelse($recentRides as $ride)
                                <tr class="hover:bg-slate-50/50 transition-colors">
                                    <td class="py-3 px-4 font-mono font-bold text-slate-800">
                                        {{ $ride->booking_id }}
                                        <span class="block text-[10px] text-slate-400 font-normal font-sans">{{ $ride->created_at->diffForHumans() }}</span>
                                    </td>
                                    <td class="py-3 px-4">
                                        <p class="font-bold text-slate-900">{{ $ride->user_name }}</p>
                                        <p class="text-[11px] text-slate-500 truncate max-w-[180px]" title="{{ $ride->pickup_address }} → {{ $ride->drop_address }}">
                                            {{ $ride->pickup_address }} → {{ $ride->drop_address }}
                                        </p>
                                    </td>
                                    <td class="py-3 px-4">
                                        <span class="font-bold text-slate-900">₹{{ number_format($ride->fare_amount, 2) }}</span>
                                        <span class="block text-[10px] text-slate-400">{{ $ride->vehicle_category }}</span>
                                    </td>
                                    <td class="py-3 px-4">
                                        @if($ride->status === 'completed')
                                            <span class="px-2 py-0.5 rounded-full font-semibold text-[10px] bg-emerald-50 text-emerald-700 border border-emerald-200">Completed</span>
                                        @elseif($ride->status === 'in_progress')
                                            <span class="px-2 py-0.5 rounded-full font-semibold text-[10px] bg-blue-50 text-blue-700 border border-blue-200">In Progress</span>
                                        @elseif($ride->status === 'requested')
                                            <span class="px-2 py-0.5 rounded-full font-semibold text-[10px] bg-amber-50 text-amber-700 border border-amber-200">Requested</span>
                                        @else
                                            <span class="px-2 py-0.5 rounded-full font-semibold text-[10px] bg-slate-100 text-slate-600">{{ ucfirst($ride->status) }}</span>
                                        @endif
                                    </td>
                                </tr>
                            @empty
                                <tr>
                                    <td colspan="4" class="py-6 text-center text-slate-400">No bookings recorded yet.</td>
                                </tr>
                            @endforelse
                        </tbody>
                    </table>
                </div>
            </div>
        </div>
    </div>

</div>
@endsection

@section('scripts')
<script>
    // 1. DropX Style Trips & Revenue Chart
    const ctxTrips = document.getElementById('tripsRevenueChart').getContext('2d');
    new Chart(ctxTrips, {
        type: 'bar',
        data: {
            labels: ['Mon', 'Tue', 'Wed', 'Thu', 'Fri', 'Sat', 'Sun'],
            datasets: [
                {
                    label: 'Trips Completed',
                    data: [12, 19, 15, 24, 30, 42, 38],
                    backgroundColor: '#F59E0B',
                    borderRadius: 6,
                    barThickness: 16,
                },
                {
                    label: 'Revenue (₹ Hundreds)',
                    data: [18, 28, 22, 36, 48, 65, 58],
                    backgroundColor: '#E2E8F0',
                    borderRadius: 6,
                    barThickness: 16,
                }
            ]
        },
        options: {
            responsive: true,
            maintainAspectRatio: false,
            plugins: {
                legend: {
                    position: 'top',
                    labels: {
                        boxWidth: 10,
                        usePointStyle: true,
                        font: { family: 'Plus Jakarta Sans', size: 11 }
                    }
                }
            },
            scales: {
                x: {
                    grid: { display: false },
                    ticks: { font: { family: 'Plus Jakarta Sans', size: 11 }, color: '#94A3B8' }
                },
                y: {
                    grid: { color: '#F1F5F9' },
                    ticks: { font: { family: 'Plus Jakarta Sans', size: 11 }, color: '#94A3B8' }
                }
            }
        }
    });

    // 2. Vehicle Distribution Doughnut Chart
    const ctxVehicle = document.getElementById('vehicleDoughnutChart').getContext('2d');
    new Chart(ctxVehicle, {
        type: 'doughnut',
        data: {
            labels: ['Auto', 'Mini', 'Sedan', 'SUV'],
            datasets: [{
                data: [
                    {{ $vehicleStats['Auto'] ?? 1 }},
                    {{ $vehicleStats['Mini'] ?? 1 }},
                    {{ $vehicleStats['Sedan'] ?? 1 }},
                    {{ $vehicleStats['SUV'] ?? 1 }}
                ],
                backgroundColor: ['#F59E0B', '#3B82F6', '#6366F1', '#EF4444'],
                borderWidth: 2,
                borderColor: '#ffffff',
            }]
        },
        options: {
            responsive: true,
            maintainAspectRatio: false,
            cutout: '72%',
            plugins: {
                legend: { display: false }
            }
        }
    });
</script>
@endsection
