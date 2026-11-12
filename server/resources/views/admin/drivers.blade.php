@extends('admin.layout')

@section('title', 'Driver Partner Fleet')
@section('page_title', 'Driver Partner Fleet Management')

@section('content')
<div class="space-y-5">

    <!-- Top Status Filter Tabs -->
    <div class="flex flex-wrap gap-1.5 border-b border-slate-200/80 dark:border-slate-800 pb-3">
        <a href="{{ url('/admin/drivers') }}" class="px-3.5 py-1.5 rounded-lg text-xs font-semibold transition-all {{ !request()->has('status') || request()->get('status') === 'all' ? 'bg-slate-900 text-white shadow-dropx' : 'text-slate-600 dark:text-slate-400 hover:bg-slate-100 dark:hover:bg-slate-800' }}">
            All Drivers <span class="ml-1 opacity-70">({{ $counts['all'] }})</span>
        </a>
        <a href="{{ url('/admin/drivers?status=pending') }}" class="px-3.5 py-1.5 rounded-lg text-xs font-semibold transition-all {{ request()->get('status') === 'pending' ? 'bg-amber-500 text-slate-950 font-bold shadow-dropx' : 'text-amber-700 dark:text-amber-400 hover:bg-amber-50 dark:hover:bg-slate-800' }}">
            Verification Queue <span class="ml-1 font-bold">({{ $counts['pending'] }})</span>
        </a>
        <a href="{{ url('/admin/drivers?status=approved') }}" class="px-3.5 py-1.5 rounded-lg text-xs font-semibold transition-all {{ request()->get('status') === 'approved' ? 'bg-emerald-600 text-white shadow-dropx' : 'text-slate-600 dark:text-slate-400 hover:bg-slate-100 dark:hover:bg-slate-800' }}">
            Approved Partners <span class="ml-1 opacity-70">({{ $counts['approved'] }})</span>
        </a>
        <a href="{{ url('/admin/drivers?status=rejected') }}" class="px-3.5 py-1.5 rounded-lg text-xs font-semibold transition-all {{ request()->get('status') === 'rejected' ? 'bg-red-600 text-white shadow-dropx' : 'text-slate-600 dark:text-slate-400 hover:bg-slate-100 dark:hover:bg-slate-800' }}">
            Rejected <span class="ml-1 opacity-70">({{ $counts['rejected'] }})</span>
        </a>
        <a href="{{ url('/admin/drivers?status=online') }}" class="px-3.5 py-1.5 rounded-lg text-xs font-semibold transition-all {{ request()->get('status') === 'online' ? 'bg-indigo-600 text-white shadow-dropx' : 'text-slate-600 dark:text-slate-400 hover:bg-slate-100 dark:hover:bg-slate-800' }}">
            Live Online <span class="ml-1 opacity-70">({{ $counts['online'] }})</span>
        </a>
    </div>

    <!-- Search & Add Driver Bar (REQ 7) -->
    <div class="bg-white dark:bg-slate-900 p-3.5 rounded-2xl border border-slate-200/80 dark:border-slate-800 shadow-dropx flex flex-col sm:flex-row gap-2.5 items-center justify-between">
        <form action="{{ url('/admin/drivers') }}" method="GET" class="flex flex-wrap gap-2 items-center w-full sm:w-auto flex-1">
            @if(request()->has('status'))
                <input type="hidden" name="status" value="{{ request('status') }}">
            @endif
            <div class="relative flex-1 min-w-[200px]">
                <i class="fa-solid fa-magnifying-glass absolute left-3 top-2.5 text-slate-400 text-xs"></i>
                <input type="text" name="search" value="{{ request('search') }}" placeholder="Search driver ID, name, phone, plate, area..." class="w-full pl-8 pr-3 py-1.5 rounded-lg border border-slate-200 dark:border-slate-700 dark:bg-slate-800 dark:text-white text-xs focus:outline-none focus:ring-1 focus:ring-amber-500">
            </div>
            <select name="vehicle" class="py-1.5 px-3 rounded-lg border border-slate-200 dark:border-slate-700 dark:bg-slate-800 dark:text-white text-xs font-medium focus:outline-none focus:ring-1 focus:ring-amber-500">
                <option value="all">All Vehicles</option>
                <option value="Auto" {{ request('vehicle') === 'Auto' ? 'selected' : '' }}>Auto</option>
                <option value="Mini" {{ request('vehicle') === 'Mini' ? 'selected' : '' }}>Mini Cab</option>
                <option value="Sedan" {{ request('vehicle') === 'Sedan' ? 'selected' : '' }}>Sedan</option>
                <option value="SUV" {{ request('vehicle') === 'SUV' ? 'selected' : '' }}>SUV</option>
            </select>
            <button type="submit" class="px-3.5 py-1.5 rounded-lg bg-slate-900 dark:bg-slate-800 hover:bg-slate-800 text-white font-semibold text-xs shadow-dropx transition-colors">
                Filter
            </button>
            @if(request()->has('search') || request()->has('vehicle'))
                <a href="{{ url('/admin/drivers' . (request()->has('status') ? '?status=' . request('status') : '')) }}" class="px-2.5 py-1.5 rounded-lg text-slate-500 hover:text-slate-700 text-xs font-medium">
                    Reset
                </a>
            @endif
        </form>

        <!-- Add Driver Button (REQ 7) -->
        <button onclick="document.getElementById('addDriverModal').classList.remove('hidden')" class="w-full sm:w-auto px-3.5 py-1.5 rounded-lg bg-amber-500 hover:bg-amber-600 text-slate-950 font-bold text-xs shadow-dropx flex items-center justify-center gap-1.5 transition-colors">
            <i class="fa-solid fa-user-plus text-xs"></i> Add Driver
        </button>
    </div>

    <!-- Drivers Table (REQ 6: Single-line Driver ID, Removed Bank Account & Verification Fee columns, Added Edit button) -->
    <div class="bg-white dark:bg-slate-900 rounded-2xl border border-slate-200/80 dark:border-slate-800 shadow-dropx overflow-hidden">
        <div class="overflow-x-auto">
            <table class="w-full text-left text-xs border-collapse">
                <thead>
                    <tr class="bg-slate-50/70 dark:bg-slate-800 text-slate-500 dark:text-slate-400 border-b border-slate-100 dark:border-slate-800 text-[11px] font-semibold uppercase tracking-wider">
                        <th class="py-3 px-4 whitespace-nowrap">Driver ID</th>
                        <th class="py-3 px-4">Driver Partner</th>
                        <th class="py-3 px-4">Vehicle Details</th>
                        <th class="py-3 px-4">Operating Area</th>
                        <th class="py-3 px-4">Status</th>
                        <th class="py-3 px-4 text-center">Duty</th>
                        <th class="py-3 px-4 text-right">Actions</th>
                    </tr>
                </thead>
                <tbody class="divide-y divide-slate-100 dark:divide-slate-800">
                    @forelse($drivers as $driver)
                        <tr class="hover:bg-slate-50/50 dark:hover:bg-slate-800/50 transition-colors">
                            <!-- REQ 6: Driver ID in a single line (whitespace-nowrap) -->
                            <td class="py-3.5 px-4 whitespace-nowrap font-mono font-bold text-slate-900 dark:text-white">
                                <span class="px-2 py-0.5 rounded bg-slate-100 dark:bg-slate-800 border border-slate-200 dark:border-slate-700">
                                    {{ $driver->driver_id }}
                                </span>
                            </td>

                            <!-- Partner Details -->
                            <td class="py-3.5 px-4">
                                <div class="flex items-center gap-2.5">
                                    @if($driver->profile_photo_path)
                                        <img src="{{ $driver->profile_photo_path }}" alt="Photo" class="w-8 h-8 rounded-full object-cover border border-slate-200 shadow-sm" onerror="this.onerror=null;this.src='https://ui-avatars.com/api/?name={{ urlencode($driver->name) }}&background=f59e0b&color=000';">
                                    @else
                                        <div class="w-8 h-8 rounded-full bg-slate-100 dark:bg-slate-800 border border-slate-200 dark:border-slate-700 text-slate-700 dark:text-slate-300 font-bold text-xs flex items-center justify-center uppercase">
                                            {{ substr($driver->name, 0, 2) }}
                                        </div>
                                    @endif
                                    <div>
                                        <p class="font-bold text-slate-900 dark:text-white">{{ $driver->name }}</p>
                                        <p class="text-[11px] text-slate-500 font-mono">{{ $driver->phone }}</p>
                                    </div>
                                </div>
                            </td>

                            <!-- Vehicle Details -->
                            <td class="py-3.5 px-4">
                                <span class="font-medium text-slate-800 dark:text-slate-200">{{ $driver->vehicle_model }}</span>
                                <span class="block text-[10px] text-slate-400 font-mono">{{ $driver->vehicle_number }} • {{ $driver->vehicle_category }}</span>
                            </td>

                            <!-- Operating Area -->
                            <td class="py-3.5 px-4 text-slate-700 dark:text-slate-300">
                                <p class="font-medium">{{ $driver->area ?? 'Perur' }}</p>
                                <p class="text-[10px] text-slate-400">{{ $driver->district ?? 'Coimbatore' }}</p>
                            </td>

                            <!-- Status Badge -->
                            <td class="py-3.5 px-4">
                                @if($driver->account_status === 'approved')
                                    <span class="px-2.5 py-0.5 rounded-full font-semibold text-[10px] bg-emerald-50 dark:bg-emerald-950/40 text-emerald-700 dark:text-emerald-400 border border-emerald-200 dark:border-emerald-800">Approved</span>
                                @elseif($driver->account_status === 'rejected')
                                    <span class="px-2.5 py-0.5 rounded-full font-semibold text-[10px] bg-red-50 dark:bg-red-950/40 text-red-700 dark:text-red-400 border border-red-200 dark:border-red-800" title="{{ $driver->rejection_reason }}">Rejected</span>
                                @else
                                    <span class="px-2.5 py-0.5 rounded-full font-semibold text-[10px] bg-amber-50 dark:bg-amber-950/40 text-amber-700 dark:text-amber-400 border border-amber-200 dark:border-amber-800">Pending</span>
                                @endif
                            </td>

                            <!-- Online Toggle -->
                            <td class="py-3.5 px-4 text-center">
                                <form action="{{ url('/admin/drivers/' . $driver->id . '/toggle-online') }}" method="POST">
                                    @csrf
                                    <button type="submit" class="px-2 py-0.5 rounded-full font-semibold text-[10px] transition-colors {{ $driver->is_online ? 'bg-emerald-600 text-white' : 'bg-slate-100 dark:bg-slate-800 text-slate-500 hover:bg-slate-200' }}">
                                        {{ $driver->is_online ? 'ONLINE' : 'OFFLINE' }}
                                    </button>
                                </form>
                            </td>

                            <!-- Actions (REQ 6: Eye View, Edit Option, Approve, Reject, Delete) -->
                            <td class="py-3.5 px-4 text-right">
                                <div class="flex items-center justify-end gap-1">
                                    <!-- Eye Icon: Detailed View (REQ 8) -->
                                    <button onclick="openDriverModal({{ $driver->toJson() }})" class="p-1.5 rounded-lg text-slate-500 hover:text-slate-800 dark:hover:text-white hover:bg-slate-100 dark:hover:bg-slate-800 transition-colors" title="Inspect Full KYC Details">
                                        <i class="fa-regular fa-eye text-xs"></i>
                                    </button>

                                    <!-- Edit Option (REQ 6) -->
                                    <button onclick="openEditDriverModal({{ $driver->toJson() }})" class="p-1.5 rounded-lg text-amber-600 hover:text-amber-800 hover:bg-amber-50 dark:hover:bg-slate-800 transition-colors" title="Edit Driver Details">
                                        <i class="fa-regular fa-pen-to-square text-xs"></i>
                                    </button>

                                    <!-- 1-Click Approve (if not approved) -->
                                    @if($driver->account_status !== 'approved')
                                        <form action="{{ url('/admin/drivers/' . $driver->id . '/approve') }}" method="POST">
                                            @csrf
                                            <button type="submit" class="p-1.5 rounded-lg text-emerald-600 hover:bg-emerald-50 dark:hover:bg-emerald-950/30 transition-colors" title="Approve">
                                                <i class="fa-solid fa-check text-xs"></i>
                                            </button>
                                        </form>
                                    @endif

                                    <!-- Reject (if not rejected) -->
                                    @if($driver->account_status !== 'rejected')
                                        <button onclick="openRejectModal({{ $driver->id }}, '{{ addslashes($driver->name) }}')" class="p-1.5 rounded-lg text-red-500 hover:bg-red-50 dark:hover:bg-red-950/30 transition-colors" title="Reject with Reason">
                                            <i class="fa-solid fa-ban text-xs"></i>
                                        </button>
                                    @endif

                                    <!-- Delete -->
                                    <form action="{{ url('/admin/drivers/' . $driver->id . '/delete') }}" method="POST" onsubmit="return confirm('Delete driver {{ $driver->driver_id }} permanently?');">
                                        @csrf
                                        <button type="submit" class="p-1.5 rounded-lg text-slate-400 hover:text-red-600 hover:bg-red-50 dark:hover:bg-red-950/30 transition-colors" title="Delete">
                                            <i class="fa-regular fa-trash-can text-xs"></i>
                                        </button>
                                    </form>
                                </div>
                            </td>
                        </tr>
                    @empty
                        <tr>
                            <td colspan="7" class="py-10 text-center text-slate-400">
                                No driver partners found matching the criteria.
                            </td>
                        </tr>
                    @endforelse
                </tbody>
            </table>
        </div>

        @if($drivers->hasPages())
            <div class="p-3.5 border-t border-slate-100 dark:border-slate-800 bg-slate-50/50 dark:bg-slate-800/50">
                {{ $drivers->links() }}
            </div>
        @endif
    </div>

</div>

<!-- REQ 8: CLEAR, DETAILED DRIVER KYC INSPECTION MODAL (EYE ICON CLICK) -->
<div id="driverModal" class="fixed inset-0 bg-slate-900/40 backdrop-blur-sm z-50 hidden flex items-center justify-center p-4">
    <div class="bg-white dark:bg-slate-900 rounded-3xl max-w-2xl w-full max-h-[90vh] overflow-y-auto shadow-dropx-lg border border-slate-200 dark:border-slate-800 p-6 space-y-5">
        <!-- Modal Header -->
        <div class="flex items-center justify-between border-b border-slate-100 dark:border-slate-800 pb-3">
            <div class="flex items-center gap-3">
                <div class="w-10 h-10 rounded-xl bg-amber-500 text-slate-950 font-bold flex items-center justify-center text-base">
                    <i class="fa-solid fa-id-card"></i>
                </div>
                <div>
                    <h3 class="font-bold text-base text-slate-900 dark:text-white" id="mDriverName">Driver Name</h3>
                    <p class="text-xs text-slate-500 font-mono" id="mDriverId">DRV-TN-1</p>
                </div>
            </div>
            <button onclick="closeDriverModal()" class="w-8 h-8 rounded-lg text-slate-400 hover:text-slate-600 dark:hover:text-white hover:bg-slate-100 dark:hover:bg-slate-800 flex items-center justify-center">
                <i class="fa-solid fa-xmark text-sm"></i>
            </button>
        </div>

        <!-- Section 1: Partner & Contact Details -->
        <div>
            <h4 class="font-bold text-xs uppercase tracking-wider text-slate-400 mb-2">1. Personal & Contact Profile</h4>
            <div class="grid grid-cols-2 sm:grid-cols-3 gap-2.5 text-xs">
                <div class="p-3 rounded-xl bg-slate-50 dark:bg-slate-800 border border-slate-100 dark:border-slate-700">
                    <span class="text-slate-400 text-[10px] uppercase font-semibold block">Mobile Number</span>
                    <strong class="text-slate-800 dark:text-white font-mono" id="mPhone">-</strong>
                </div>
                <div class="p-3 rounded-xl bg-slate-50 dark:bg-slate-800 border border-slate-100 dark:border-slate-700">
                    <span class="text-slate-400 text-[10px] uppercase font-semibold block">Email</span>
                    <strong class="text-slate-800 dark:text-white truncate block" id="mEmail">-</strong>
                </div>
                <div class="p-3 rounded-xl bg-slate-50 dark:bg-slate-800 border border-slate-100 dark:border-slate-700">
                    <span class="text-slate-400 text-[10px] uppercase font-semibold block">Operating Zone</span>
                    <strong class="text-slate-800 dark:text-white" id="mLocation">-</strong>
                </div>
            </div>
        </div>

        <!-- Section 2: Vehicle & License Details -->
        <div>
            <h4 class="font-bold text-xs uppercase tracking-wider text-slate-400 mb-2">2. Vehicle & License Information</h4>
            <div class="grid grid-cols-2 sm:grid-cols-3 gap-2.5 text-xs">
                <div class="p-3 rounded-xl bg-slate-50 dark:bg-slate-800 border border-slate-100 dark:border-slate-700">
                    <span class="text-slate-400 text-[10px] uppercase font-semibold block">Category</span>
                    <strong class="text-slate-800 dark:text-white" id="mCategory">-</strong>
                </div>
                <div class="p-3 rounded-xl bg-slate-50 dark:bg-slate-800 border border-slate-100 dark:border-slate-700">
                    <span class="text-slate-400 text-[10px] uppercase font-semibold block">Vehicle Model</span>
                    <strong class="text-slate-800 dark:text-white" id="mModel">-</strong>
                </div>
                <div class="p-3 rounded-xl bg-slate-50 dark:bg-slate-800 border border-slate-100 dark:border-slate-700">
                    <span class="text-slate-400 text-[10px] uppercase font-semibold block">Plate & DL Number</span>
                    <strong class="text-slate-800 dark:text-white font-mono" id="mVehicle">-</strong>
                </div>
            </div>
        </div>

        <!-- Section 3: Payout Bank Account Details -->
        <div>
            <h4 class="font-bold text-xs uppercase tracking-wider text-slate-400 mb-2">3. Payout Bank Account</h4>
            <div class="p-3.5 rounded-xl bg-amber-500/5 border border-amber-200 dark:border-amber-800 grid grid-cols-2 sm:grid-cols-4 gap-2 text-xs">
                <div>
                    <span class="text-[10px] text-slate-400 block font-semibold">Bank Name:</span>
                    <strong class="text-slate-800 dark:text-white" id="mBankName">-</strong>
                </div>
                <div>
                    <span class="text-[10px] text-slate-400 block font-semibold">Account Number:</span>
                    <strong class="font-mono text-slate-800 dark:text-white" id="mAccountNo">-</strong>
                </div>
                <div>
                    <span class="text-[10px] text-slate-400 block font-semibold">IFSC Code:</span>
                    <strong class="font-mono text-slate-800 dark:text-white" id="mIfsc">-</strong>
                </div>
                <div>
                    <span class="text-[10px] text-slate-400 block font-semibold">Verification Fee:</span>
                    <strong class="text-emerald-600 font-bold" id="mPaymentStatus">₹10 Paid (Razorpay)</strong>
                </div>
            </div>
        </div>

        <!-- Section 4: Document Gallery Cards -->
        <div>
            <h4 class="font-bold text-xs uppercase tracking-wider text-slate-400 mb-2">4. Uploaded KYC Documents</h4>
            <div class="grid grid-cols-2 sm:grid-cols-4 gap-2.5 text-center text-xs">
                <div class="border border-slate-200 dark:border-slate-700 rounded-xl p-2 bg-slate-50 dark:bg-slate-800">
                    <p class="text-[10px] font-bold text-slate-500 dark:text-slate-400 mb-1">Profile Photo</p>
                    <img id="mDocProfile" src="" alt="Profile" class="h-28 w-full object-cover rounded-lg cursor-pointer hover:opacity-90" onclick="window.open(this.src, '_blank')">
                </div>
                <div class="border border-slate-200 dark:border-slate-700 rounded-xl p-2 bg-slate-50 dark:bg-slate-800">
                    <p class="text-[10px] font-bold text-slate-500 dark:text-slate-400 mb-1">DL Front</p>
                    <img id="mDocDlFront" src="" alt="DL Front" class="h-28 w-full object-cover rounded-lg cursor-pointer hover:opacity-90" onclick="window.open(this.src, '_blank')">
                </div>
                <div class="border border-slate-200 dark:border-slate-700 rounded-xl p-2 bg-slate-50 dark:bg-slate-800">
                    <p class="text-[10px] font-bold text-slate-500 dark:text-slate-400 mb-1">DL Back</p>
                    <img id="mDocDlBack" src="" alt="DL Back" class="h-28 w-full object-cover rounded-lg cursor-pointer hover:opacity-90" onclick="window.open(this.src, '_blank')">
                </div>
                <div class="border border-slate-200 dark:border-slate-700 rounded-xl p-2 bg-slate-50 dark:bg-slate-800">
                    <p class="text-[10px] font-bold text-slate-500 dark:text-slate-400 mb-1">RC Book</p>
                    <img id="mDocRcBook" src="" alt="RC Book" class="h-28 w-full object-cover rounded-lg cursor-pointer hover:opacity-90" onclick="window.open(this.src, '_blank')">
                </div>
            </div>
            <p class="text-[10px] text-slate-400 mt-2 text-center">Click on any image thumbnail to view full-resolution document</p>
        </div>

        <!-- Action Buttons -->
        <div class="border-t border-slate-100 dark:border-slate-800 pt-3 flex items-center justify-end gap-2">
            <button onclick="closeDriverModal()" class="px-3.5 py-1.5 rounded-lg border border-slate-200 dark:border-slate-700 text-slate-600 dark:text-slate-300 font-semibold text-xs hover:bg-slate-50 dark:hover:bg-slate-800">
                Close
            </button>
            <form id="mApproveForm" method="POST" action="">
                @csrf
                <button type="submit" class="px-4 py-1.5 rounded-lg bg-emerald-600 hover:bg-emerald-700 text-white font-bold text-xs shadow-dropx">
                    Approve Driver Partner
                </button>
            </form>
        </div>
    </div>
</div>

<!-- REQ 7: ADD DRIVER MODAL (MATCHES DRIVER APP REGISTER FORM) -->
<div id="addDriverModal" class="fixed inset-0 bg-slate-900/40 backdrop-blur-sm z-50 hidden flex items-center justify-center p-4">
    <div class="bg-white dark:bg-slate-900 rounded-3xl max-w-xl w-full max-h-[90vh] overflow-y-auto shadow-dropx-lg border border-slate-200 dark:border-slate-800 p-6 space-y-4">
        <div class="flex items-center justify-between border-b border-slate-100 dark:border-slate-800 pb-3">
            <div class="flex items-center gap-2.5">
                <div class="w-8 h-8 rounded-lg bg-amber-500 text-slate-950 font-bold flex items-center justify-center">
                    <i class="fa-solid fa-user-plus text-xs"></i>
                </div>
                <div>
                    <h3 class="font-bold text-sm text-slate-900 dark:text-white">Add Driver Partner</h3>
                    <p class="text-[11px] text-slate-400">Full Driver Registration Form (Stores in DB with DRV-TN-X ID)</p>
                </div>
            </div>
            <button onclick="document.getElementById('addDriverModal').classList.add('hidden')" class="w-6 h-6 rounded-lg text-slate-400 hover:text-slate-600 flex items-center justify-center">
                <i class="fa-solid fa-xmark text-xs"></i>
            </button>
        </div>

        <form action="{{ url('/admin/drivers/store') }}" method="POST" class="space-y-3.5 text-xs">
            @csrf
            <!-- 1. Personal Details -->
            <div>
                <p class="font-bold text-slate-800 dark:text-slate-200 mb-1.5 uppercase text-[10px]">1. Personal Details</p>
                <div class="grid grid-cols-1 sm:grid-cols-2 gap-2">
                    <div>
                        <label class="block font-medium text-slate-700 dark:text-slate-300 mb-1">Full Name *</label>
                        <input type="text" name="name" required placeholder="Enter driver name" class="w-full p-2 rounded-lg border border-slate-200 dark:border-slate-700 dark:bg-slate-800 dark:text-white focus:outline-none focus:ring-1 focus:ring-amber-500">
                    </div>
                    <div>
                        <label class="block font-medium text-slate-700 dark:text-slate-300 mb-1">Mobile Number (10 Digits) *</label>
                        <input type="text" name="phone" required placeholder="Enter 10-digit mobile number" class="w-full p-2 rounded-lg border border-slate-200 dark:border-slate-700 dark:bg-slate-800 dark:text-white focus:outline-none focus:ring-1 focus:ring-amber-500">
                    </div>
                    <div>
                        <label class="block font-medium text-slate-700 dark:text-slate-300 mb-1">Email Address</label>
                        <input type="email" name="email" placeholder="Enter email address" class="w-full p-2 rounded-lg border border-slate-200 dark:border-slate-700 dark:bg-slate-800 dark:text-white focus:outline-none focus:ring-1 focus:ring-amber-500">
                    </div>
                    <div>
                        <label class="block font-medium text-slate-700 dark:text-slate-300 mb-1">Operating Area (Coimbatore) *</label>
                        <select name="area" class="w-full p-2 rounded-lg border border-slate-200 dark:border-slate-700 dark:bg-slate-800 dark:text-white focus:outline-none focus:ring-1 focus:ring-amber-500">
                            <option value="Perur">Perur</option>
                            <option value="Kovai Pudur">Kovai Pudur</option>
                            <option value="Gandhipuram">Gandhipuram</option>
                            <option value="RS Puram">RS Puram</option>
                            <option value="Peelamedu">Peelamedu</option>
                            <option value="Singanallur">Singanallur</option>
                            <option value="Saravanampatti">Saravanampatti</option>
                            <option value="Ukkadam">Ukkadam</option>
                            <option value="Saibaba Colony">Saibaba Colony</option>
                            <option value="Thudiyalur">Thudiyalur</option>
                            <option value="Vadavalli">Vadavalli</option>
                            <option value="Ganapathy">Ganapathy</option>
                        </select>
                    </div>
                </div>
            </div>

            <!-- 2. Vehicle Details -->
            <div>
                <p class="font-bold text-slate-800 dark:text-slate-200 mb-1.5 uppercase text-[10px]">2. Vehicle & License Details</p>
                <div class="grid grid-cols-1 sm:grid-cols-2 gap-2">
                    <div>
                        <label class="block font-medium text-slate-700 dark:text-slate-300 mb-1">Vehicle Category *</label>
                        <select name="vehicle_category" class="w-full p-2 rounded-lg border border-slate-200 dark:border-slate-700 dark:bg-slate-800 dark:text-white focus:outline-none focus:ring-1 focus:ring-amber-500">
                            <option value="Auto Rickshaw">Auto Rickshaw</option>
                            <option value="Daily Ride (Mini Cab)" selected>Daily Ride (Mini Cab)</option>
                            <option value="Prime Sedan">Prime Sedan</option>
                            <option value="SUV 6-Seater">SUV 6-Seater</option>
                        </select>
                    </div>
                    <div>
                        <label class="block font-medium text-slate-700 dark:text-slate-300 mb-1">Vehicle Model *</label>
                        <input type="text" name="vehicle_model" required placeholder="Enter vehicle model" value="Maruti Suzuki Dzire" class="w-full p-2 rounded-lg border border-slate-200 dark:border-slate-700 dark:bg-slate-800 dark:text-white focus:outline-none focus:ring-1 focus:ring-amber-500">
                    </div>
                    <div>
                        <label class="block font-medium text-slate-700 dark:text-slate-300 mb-1">Plate Number *</label>
                        <input type="text" name="vehicle_number" required placeholder="Enter vehicle number" value="TN 38 AB 1001" class="w-full p-2 rounded-lg border border-slate-200 dark:border-slate-700 dark:bg-slate-800 dark:text-white focus:outline-none focus:ring-1 focus:ring-amber-500 font-mono">
                    </div>
                    <div>
                        <label class="block font-medium text-slate-700 dark:text-slate-300 mb-1">Driving License Number *</label>
                        <input type="text" name="license_number" required placeholder="Enter driving license number" value="TN3820200001001" class="w-full p-2 rounded-lg border border-slate-200 dark:border-slate-700 dark:bg-slate-800 dark:text-white focus:outline-none focus:ring-1 focus:ring-amber-500 font-mono">
                    </div>
                </div>
            </div>

            <!-- 3. Bank Account Details -->
            <div>
                <p class="font-bold text-slate-800 dark:text-slate-200 mb-1.5 uppercase text-[10px]">3. Payout Bank Account Details</p>
                <div class="grid grid-cols-1 sm:grid-cols-2 gap-2">
                    <div>
                        <label class="block font-medium text-slate-700 dark:text-slate-300 mb-1">Bank Name</label>
                        <input type="text" name="bank_name" value="State Bank of India" class="w-full p-2 rounded-lg border border-slate-200 dark:border-slate-700 dark:bg-slate-800 dark:text-white focus:outline-none focus:ring-1 focus:ring-amber-500">
                    </div>
                    <div>
                        <label class="block font-medium text-slate-700 dark:text-slate-300 mb-1">Branch Name</label>
                        <input type="text" name="branch_name" value="Coimbatore Main Branch" class="w-full p-2 rounded-lg border border-slate-200 dark:border-slate-700 dark:bg-slate-800 dark:text-white focus:outline-none focus:ring-1 focus:ring-amber-500">
                    </div>
                    <div>
                        <label class="block font-medium text-slate-700 dark:text-slate-300 mb-1">Account Number</label>
                        <input type="text" name="account_number" value="123456789012" class="w-full p-2 rounded-lg border border-slate-200 dark:border-slate-700 dark:bg-slate-800 dark:text-white focus:outline-none focus:ring-1 focus:ring-amber-500 font-mono">
                    </div>
                    <div>
                        <label class="block font-medium text-slate-700 dark:text-slate-300 mb-1">IFSC Code</label>
                        <input type="text" name="ifsc_code" value="SBIN0000823" class="w-full p-2 rounded-lg border border-slate-200 dark:border-slate-700 dark:bg-slate-800 dark:text-white focus:outline-none focus:ring-1 focus:ring-amber-500 font-mono">
                    </div>
                </div>
            </div>

            <div class="flex items-center justify-end gap-2 pt-3 border-t border-slate-100 dark:border-slate-800">
                <button type="button" onclick="document.getElementById('addDriverModal').classList.add('hidden')" class="px-3.5 py-1.5 rounded-lg border border-slate-200 dark:border-slate-700 text-slate-600 dark:text-slate-400 font-semibold">
                    Cancel
                </button>
                <button type="submit" class="px-4 py-1.5 rounded-lg bg-slate-900 dark:bg-amber-500 text-white dark:text-slate-950 font-bold shadow-dropx">
                    Register Driver in DB
                </button>
            </div>
        </form>
    </div>
</div>

<!-- REQ 6: EDIT DRIVER DETAILS MODAL -->
<div id="editDriverModal" class="fixed inset-0 bg-slate-900/40 backdrop-blur-sm z-50 hidden flex items-center justify-center p-4">
    <div class="bg-white dark:bg-slate-900 rounded-3xl max-w-lg w-full max-h-[90vh] overflow-y-auto shadow-dropx-lg border border-slate-200 dark:border-slate-800 p-6 space-y-4">
        <div class="flex items-center justify-between border-b border-slate-100 dark:border-slate-800 pb-2.5">
            <div>
                <h3 class="font-bold text-sm text-slate-900 dark:text-white">Edit Driver Partner Details</h3>
                <p class="text-[11px] text-slate-400 font-mono" id="editDriverIdText">DRV-TN-1</p>
            </div>
            <button onclick="document.getElementById('editDriverModal').classList.add('hidden')" class="w-6 h-6 rounded-lg text-slate-400 hover:text-slate-600 flex items-center justify-center">
                <i class="fa-solid fa-xmark text-xs"></i>
            </button>
        </div>

        <form id="editDriverForm" method="POST" action="" class="space-y-3 text-xs">
            @csrf
            <div class="grid grid-cols-2 gap-2">
                <div>
                    <label class="block font-medium text-slate-700 dark:text-slate-300 mb-1">Full Name</label>
                    <input type="text" id="edName" name="name" required class="w-full p-2 rounded-lg border border-slate-200 dark:border-slate-700 dark:bg-slate-800 dark:text-white focus:outline-none focus:ring-1 focus:ring-amber-500">
                </div>
                <div>
                    <label class="block font-medium text-slate-700 dark:text-slate-300 mb-1">Mobile Phone</label>
                    <input type="text" id="edPhone" name="phone" required class="w-full p-2 rounded-lg border border-slate-200 dark:border-slate-700 dark:bg-slate-800 dark:text-white focus:outline-none focus:ring-1 focus:ring-amber-500 font-mono">
                </div>
            </div>

            <div class="grid grid-cols-2 gap-2">
                <div>
                    <label class="block font-medium text-slate-700 dark:text-slate-300 mb-1">Vehicle Model</label>
                    <input type="text" id="edModel" name="vehicle_model" required class="w-full p-2 rounded-lg border border-slate-200 dark:border-slate-700 dark:bg-slate-800 dark:text-white focus:outline-none focus:ring-1 focus:ring-amber-500">
                </div>
                <div>
                    <label class="block font-medium text-slate-700 dark:text-slate-300 mb-1">Plate Number</label>
                    <input type="text" id="edNumber" name="vehicle_number" required class="w-full p-2 rounded-lg border border-slate-200 dark:border-slate-700 dark:bg-slate-800 dark:text-white focus:outline-none focus:ring-1 focus:ring-amber-500 font-mono">
                </div>
            </div>

            <div class="grid grid-cols-2 gap-2">
                <div>
                    <label class="block font-medium text-slate-700 dark:text-slate-300 mb-1">License Number</label>
                    <input type="text" id="edLicense" name="license_number" required class="w-full p-2 rounded-lg border border-slate-200 dark:border-slate-700 dark:bg-slate-800 dark:text-white focus:outline-none focus:ring-1 focus:ring-amber-500 font-mono">
                </div>
                <div>
                    <label class="block font-medium text-slate-700 dark:text-slate-300 mb-1">Operating Area</label>
                    <input type="text" id="edArea" name="area" class="w-full p-2 rounded-lg border border-slate-200 dark:border-slate-700 dark:bg-slate-800 dark:text-white focus:outline-none focus:ring-1 focus:ring-amber-500">
                </div>
            </div>

            <div class="grid grid-cols-2 gap-2">
                <div>
                    <label class="block font-medium text-slate-700 dark:text-slate-300 mb-1">Bank Name</label>
                    <input type="text" id="edBank" name="bank_name" class="w-full p-2 rounded-lg border border-slate-200 dark:border-slate-700 dark:bg-slate-800 dark:text-white focus:outline-none focus:ring-1 focus:ring-amber-500">
                </div>
                <div>
                    <label class="block font-medium text-slate-700 dark:text-slate-300 mb-1">Account Number</label>
                    <input type="text" id="edAccount" name="account_number" class="w-full p-2 rounded-lg border border-slate-200 dark:border-slate-700 dark:bg-slate-800 dark:text-white focus:outline-none focus:ring-1 focus:ring-amber-500 font-mono">
                </div>
            </div>

            <div class="flex items-center justify-end gap-2 pt-2 border-t border-slate-100 dark:border-slate-800">
                <button type="button" onclick="document.getElementById('editDriverModal').classList.add('hidden')" class="px-3.5 py-1.5 rounded-lg border border-slate-200 dark:border-slate-700 text-slate-600 dark:text-slate-400 font-semibold">
                    Cancel
                </button>
                <button type="submit" class="px-4 py-1.5 rounded-lg bg-amber-500 hover:bg-amber-600 text-slate-950 font-bold shadow-dropx">
                    Save Changes
                </button>
            </div>
        </form>
    </div>
</div>

<!-- Reject Reason Modal -->
<div id="rejectModal" class="fixed inset-0 bg-slate-900/40 backdrop-blur-sm z-50 hidden flex items-center justify-center p-4">
    <div class="bg-white dark:bg-slate-900 rounded-2xl max-w-sm w-full shadow-dropx-lg border border-slate-200 dark:border-slate-800 p-5 space-y-3">
        <h3 class="font-bold text-sm text-slate-900 dark:text-white">Reject Driver Partner</h3>
        <p class="text-xs text-slate-500" id="rejectDriverName">Driver Name</p>

        <form id="rejectForm" method="POST" action="" class="space-y-3 text-xs">
            @csrf
            <div>
                <label class="block font-medium text-slate-700 dark:text-slate-300 mb-1">Reason for Rejection:</label>
                <textarea name="reason" rows="3" required placeholder="Enter rejection reason for driver..." class="w-full p-2.5 rounded-lg border border-slate-200 dark:border-slate-700 dark:bg-slate-800 dark:text-white focus:outline-none focus:ring-1 focus:ring-red-500"></textarea>
            </div>
            <div class="flex items-center justify-end gap-2 pt-1">
                <button type="button" onclick="closeRejectModal()" class="px-3 py-1.5 rounded-lg border border-slate-200 text-slate-600 font-semibold">
                    Cancel
                </button>
                <button type="submit" class="px-3.5 py-1.5 rounded-lg bg-red-600 hover:bg-red-700 text-white font-semibold shadow-dropx">
                    Reject Driver
                </button>
            </div>
        </form>
    </div>
</div>

@endsection

@section('scripts')
<script>
    // Detailed View Modal (REQ 8)
    function openDriverModal(driver) {
        document.getElementById('mDriverName').innerText = driver.name;
        document.getElementById('mDriverId').innerText = driver.driver_id;
        document.getElementById('mPhone').innerText = driver.phone;
        document.getElementById('mEmail').innerText = driver.email || 'None';
        document.getElementById('mLocation').innerText = (driver.area || 'Perur') + ', ' + (driver.district || 'Coimbatore');
        document.getElementById('mCategory').innerText = driver.vehicle_category;
        document.getElementById('mModel').innerText = driver.vehicle_model;
        document.getElementById('mVehicle').innerText = driver.vehicle_number + ' • ' + (driver.license_number || 'N/A');

        document.getElementById('mBankName').innerText = driver.bank_name || 'N/A';
        document.getElementById('mAccountNo').innerText = driver.account_number || 'N/A';
        document.getElementById('mIfsc').innerText = driver.ifsc_code || 'N/A';

        const placeholder = 'https://placehold.co/400x300/f8fafc/94a3b8?text=Document';
        document.getElementById('mDocProfile').src = driver.profile_photo_path || placeholder;
        document.getElementById('mDocDlFront').src = driver.license_front_path || placeholder;
        document.getElementById('mDocDlBack').src = driver.license_back_path || placeholder;
        document.getElementById('mDocRcBook').src = driver.rc_book_path || placeholder;

        document.getElementById('mApproveForm').action = '/admin/drivers/' + driver.id + '/approve';
        document.getElementById('driverModal').classList.remove('hidden');
    }

    function closeDriverModal() {
        document.getElementById('driverModal').classList.add('hidden');
    }

    // Edit Modal (REQ 6)
    function openEditDriverModal(driver) {
        document.getElementById('editDriverIdText').innerText = driver.driver_id;
        document.getElementById('edName').value = driver.name;
        document.getElementById('edPhone').value = driver.phone;
        document.getElementById('edModel').value = driver.vehicle_model;
        document.getElementById('edNumber').value = driver.vehicle_number;
        document.getElementById('edLicense').value = driver.license_number || '';
        document.getElementById('edArea').value = driver.area || 'Perur';
        document.getElementById('edBank').value = driver.bank_name || '';
        document.getElementById('edAccount').value = driver.account_number || '';

        document.getElementById('editDriverForm').action = '/admin/drivers/' + driver.id + '/update';
        document.getElementById('editDriverModal').classList.remove('hidden');
    }

    function openRejectModal(id, name) {
        document.getElementById('rejectDriverName').innerText = name;
        document.getElementById('rejectForm').action = '/admin/drivers/' + id + '/reject';
        document.getElementById('rejectModal').classList.remove('hidden');
    }

    function closeRejectModal() {
        document.getElementById('rejectModal').classList.add('hidden');
    }
</script>
@endsection
