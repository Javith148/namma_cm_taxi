@extends('admin.layout')

@section('title', 'Driver Partner Fleet')
@section('page_title', 'Driver Partner Fleet Management')

@section('content')
<div class="space-y-5">

    <!-- Top Status Filter Tabs -->
    <div class="flex flex-wrap gap-2 border-b border-amber-100/80 dark:border-slate-800 pb-3">
        <a href="{{ url('/admin/drivers') }}" class="px-4 py-2 rounded-xl text-xs font-bold transition-all {{ !request()->has('status') || request()->get('status') === 'all' ? 'btn-namma-gradient' : 'text-slate-600 dark:text-slate-400 hover:bg-amber-50 dark:hover:bg-slate-800' }}">
            All Drivers <span class="ml-1 opacity-80">({{ $counts['all'] }})</span>
        </a>
        <a href="{{ url('/admin/drivers?status=pending') }}" class="px-4 py-2 rounded-xl text-xs font-bold transition-all {{ request()->get('status') === 'pending' ? 'bg-amber-500 text-slate-950 font-bold shadow-sm' : 'text-amber-700 dark:text-amber-400 hover:bg-amber-50 dark:hover:bg-slate-800' }}">
            Verification Queue <span class="ml-1 font-bold">({{ $counts['pending'] }})</span>
        </a>
        <a href="{{ url('/admin/drivers?status=approved') }}" class="px-4 py-2 rounded-xl text-xs font-bold transition-all {{ request()->get('status') === 'approved' ? 'bg-emerald-600 text-white shadow-sm' : 'text-slate-600 dark:text-slate-400 hover:bg-amber-50 dark:hover:bg-slate-800' }}">
            Approved Partners <span class="ml-1 opacity-70">({{ $counts['approved'] }})</span>
        </a>
        <a href="{{ url('/admin/drivers?status=rejected') }}" class="px-4 py-2 rounded-xl text-xs font-bold transition-all {{ request()->get('status') === 'rejected' ? 'bg-red-600 text-white shadow-sm' : 'text-slate-600 dark:text-slate-400 hover:bg-amber-50 dark:hover:bg-slate-800' }}">
            Rejected <span class="ml-1 opacity-70">({{ $counts['rejected'] }})</span>
        </a>
        <a href="{{ url('/admin/drivers?status=online') }}" class="px-4 py-2 rounded-xl text-xs font-bold transition-all {{ request()->get('status') === 'online' ? 'bg-gradient-to-r from-amber-500 to-red-600 text-white shadow-sm' : 'text-red-600 dark:text-amber-400 hover:bg-red-50 dark:hover:bg-slate-800' }}">
            Live Online <span class="ml-1 opacity-80">({{ $counts['online'] }})</span>
        </a>
    </div>

    <!-- Search & Add Driver Bar -->
    <div class="bg-white dark:bg-zinc-900 p-4 rounded-[24px] border border-amber-100/80 dark:border-zinc-800 shadow-[0_18px_45px_-15px_rgba(15,23,42,0.08)] flex flex-col sm:flex-row gap-2.5 items-center justify-between">
        <form action="{{ url('/admin/drivers') }}" method="GET" class="flex flex-wrap gap-2 items-center w-full sm:w-auto flex-1">
            @if(request()->filled('status'))
                <input type="hidden" name="status" value="{{ request('status') }}">
            @endif
            <div class="relative flex-1 min-w-[220px]">
                <i class="fa-solid fa-magnifying-glass absolute left-3.5 top-1/2 -translate-y-1/2 text-slate-400 text-xs"></i>
                <input type="text" name="search" value="{{ request('search') }}" placeholder="Search driver ID, name, phone, plate, license, area..." class="w-full pl-9 pr-3.5 py-2.5 text-xs font-medium">
            </div>
            <select name="vehicle" class="py-2.5 px-3 text-xs font-semibold">
                <option value="all">All Vehicles</option>
                <option value="Auto" {{ request('vehicle') === 'Auto' ? 'selected' : '' }}>Auto</option>
                <option value="Bike" {{ request('vehicle') === 'Bike' ? 'selected' : '' }}>Bike</option>
                <option value="Mini" {{ request('vehicle') === 'Mini' ? 'selected' : '' }}>Mini Cab</option>
                <option value="Sedan" {{ request('vehicle') === 'Sedan' ? 'selected' : '' }}>Sedan</option>
                <option value="SUV" {{ request('vehicle') === 'SUV' ? 'selected' : '' }}>SUV</option>
            </select>
            <button type="submit" class="btn-namma-gradient px-4 py-2.5 rounded-xl font-bold text-xs transition-all">
                Search
            </button>
            @if(request()->filled('search') || (request()->filled('vehicle') && request('vehicle') !== 'all'))
                <a href="{{ url('/admin/drivers' . (request()->filled('status') ? '?status=' . request('status') : '')) }}" class="px-3 py-2 rounded-xl text-slate-500 hover:text-red-600 text-xs font-semibold">
                    Reset
                </a>
            @endif
        </form>

        <!-- Add Driver Button -->
        <button onclick="document.getElementById('addDriverModal').classList.remove('hidden')" class="btn-namma-gradient w-full sm:w-auto px-4 py-2.5 rounded-xl font-bold text-xs flex items-center justify-center gap-2 transition-all">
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

                            <!-- Partner Details with Driver Image -->
                            <td class="py-3.5 px-4">
                                <div class="flex items-center gap-3">
                                    @php
                                        $photoSrc = null;
                                        if (!empty($driver->profile_photo_path)) {
                                            $rawPhoto = trim($driver->profile_photo_path);
                                            if (str_starts_with($rawPhoto, 'http://') || str_starts_with($rawPhoto, 'https://')) {
                                                $parsedPhoto = parse_url($rawPhoto);
                                                $photoPath = $parsedPhoto['path'] ?? '';
                                                if (!empty($photoPath) && isset($parsedPhoto['host']) && (str_contains($parsedPhoto['host'], 'ngrok') || $parsedPhoto['host'] === 'localhost' || $parsedPhoto['host'] === '127.0.0.1')) {
                                                    $photoSrc = url('/' . ltrim($photoPath, '/'));
                                                } else {
                                                    $photoSrc = $rawPhoto;
                                                }
                                            } else {
                                                $photoSrc = asset(ltrim($rawPhoto, '/'));
                                            }
                                        }
                                        $avatarFallback = 'https://ui-avatars.com/api/?name=' . urlencode($driver->name) . '&background=f59e0b&color=000&bold=true&size=128';
                                    @endphp
                                    <div class="relative w-10 h-10 shrink-0">
                                        <img src="{{ $photoSrc ?? $avatarFallback }}" alt="{{ $driver->name }}" class="w-10 h-10 rounded-full object-cover border-2 border-amber-400 shadow-sm" onerror="this.onerror=null;this.src='{{ $avatarFallback }}';" onclick="window.open(this.src, '_blank')" style="cursor: pointer;" title="Click to view full image">
                                        @if($driver->is_online)
                                            <span class="absolute bottom-0 right-0 w-2.5 h-2.5 rounded-full bg-emerald-500 border-2 border-white dark:border-zinc-900"></span>
                                        @endif
                                    </div>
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

<!-- DETAILED DRIVER KYC INSPECTION MODAL -->
<div id="driverModal" class="fixed inset-0 bg-black/50 backdrop-blur-sm z-50 hidden flex items-center justify-center p-4">
    <div class="bg-white dark:bg-zinc-900 rounded-[28px] max-w-3xl w-full max-h-[92vh] overflow-y-auto shadow-[0_28px_70px_-15px_rgba(0,0,0,0.45)] border border-amber-100 dark:border-zinc-800 p-6 sm:p-7 space-y-5">

        <!-- Executive Header Banner -->
        <div class="flex flex-col sm:flex-row sm:items-center justify-between gap-4 pb-4 border-b border-amber-100/80 dark:border-zinc-800">
            <div class="flex items-center gap-3.5">
                <img id="mAvatarImg" src="" alt="Driver" class="w-14 h-14 rounded-2xl object-cover border-2 border-amber-400 shadow-sm hidden">
                <div id="mAvatarFallback" class="w-14 h-14 rounded-2xl bg-gradient-to-br from-amber-400 to-red-600 text-white font-extrabold text-lg flex items-center justify-center shadow-md shadow-red-600/20">
                    <i class="fa-solid fa-id-card"></i>
                </div>
                <div>
                    <div class="flex flex-wrap items-center gap-2">
                        <h3 class="font-extrabold text-lg text-slate-900 dark:text-white tracking-tight" id="mDriverName">Driver Name</h3>
                        <span id="mStatusBadge" class="px-2.5 py-0.5 rounded-full text-[10px] font-bold bg-amber-50 text-amber-700 border border-amber-200">Pending</span>
                        <span id="mDutyBadge" class="px-2 py-0.5 rounded-full text-[10px] font-bold bg-slate-100 text-slate-600">OFFLINE</span>
                    </div>
                    <p class="text-xs text-slate-400 font-mono mt-0.5" id="mDriverId">DRV-TN-1</p>
                </div>
            </div>

            <button onclick="closeDriverModal()" class="self-end sm:self-center w-8 h-8 rounded-xl bg-[#F4F5F7] dark:bg-zinc-800 text-slate-500 hover:text-red-600 flex items-center justify-center transition-colors">
                <i class="fa-solid fa-xmark text-sm"></i>
            </button>
        </div>

        <!-- Performance Metrics Strip -->
        <div class="grid grid-cols-3 gap-3 text-center">
            <div class="p-3 rounded-2xl bg-[#FFFDF8] dark:bg-zinc-800/70 border border-amber-100 dark:border-zinc-700">
                <span class="text-[10px] font-bold uppercase text-slate-400 block">Partner Rating</span>
                <p class="text-base font-extrabold text-amber-500 mt-0.5"><i class="fa-solid fa-star text-xs mr-1"></i><span id="mRating">5.0</span></p>
            </div>
            <div class="p-3 rounded-2xl bg-[#FFFDF8] dark:bg-zinc-800/70 border border-amber-100 dark:border-zinc-700">
                <span class="text-[10px] font-bold uppercase text-slate-400 block">Completed Trips</span>
                <p class="text-base font-extrabold text-slate-900 dark:text-white mt-0.5" id="mTrips">0</p>
            </div>
            <div class="p-3 rounded-2xl bg-[#FFFDF8] dark:bg-zinc-800/70 border border-amber-100 dark:border-zinc-700">
                <span class="text-[10px] font-bold uppercase text-slate-400 block">Wallet Balance</span>
                <p class="text-base font-extrabold text-emerald-600 mt-0.5" id="mWallet">₹0.00</p>
            </div>
        </div>

        <!-- Rejection Notice Banner (Shown if rejected) -->
        <div id="mRejectionBox" class="hidden p-3.5 rounded-2xl bg-red-50 dark:bg-red-950/40 border border-red-200 dark:border-red-800 text-red-700 dark:text-red-300 text-xs flex items-start gap-2.5">
            <i class="fa-solid fa-triangle-exclamation mt-0.5"></i>
            <div>
                <p class="font-bold">Rejection Reason:</p>
                <p id="mRejectionText">-</p>
            </div>
        </div>

        <!-- Personal & Vehicle Two-Column Cards -->
        <div class="grid grid-cols-1 md:grid-cols-2 gap-4 text-xs">
            <div class="p-4 rounded-2xl bg-[#F4F5F7] dark:bg-zinc-800/60 space-y-2.5">
                <div class="flex items-center gap-2 pb-1.5 border-b border-slate-200/70 dark:border-zinc-700">
                    <span class="w-6 h-6 rounded-lg bg-amber-500/15 text-amber-600 flex items-center justify-center"><i class="fa-solid fa-user text-[10px]"></i></span>
                    <h4 class="font-extrabold text-slate-800 dark:text-white uppercase tracking-wider text-[10px]">Personal & Location</h4>
                </div>
                <div class="flex justify-between gap-2"><span class="text-slate-400">Mobile</span><strong class="font-mono text-slate-900 dark:text-white" id="mPhone">-</strong></div>
                <div class="flex justify-between gap-2"><span class="text-slate-400">Email</span><strong class="text-slate-900 dark:text-white truncate max-w-[190px]" id="mEmail">-</strong></div>
                <div class="flex justify-between gap-2"><span class="text-slate-400">Operating Zone</span><strong class="text-slate-900 dark:text-white text-right" id="mLocation">-</strong></div>
                <div class="flex justify-between gap-2"><span class="text-slate-400">Joined On</span><strong class="text-slate-900 dark:text-white" id="mJoined">-</strong></div>
            </div>

            <div class="p-4 rounded-2xl bg-[#F4F5F7] dark:bg-zinc-800/60 space-y-2.5">
                <div class="flex items-center gap-2 pb-1.5 border-b border-slate-200/70 dark:border-zinc-700">
                    <span class="w-6 h-6 rounded-lg bg-red-500/15 text-red-600 flex items-center justify-center"><i class="fa-solid fa-taxi text-[10px]"></i></span>
                    <h4 class="font-extrabold text-slate-800 dark:text-white uppercase tracking-wider text-[10px]">Vehicle & License</h4>
                </div>
                <div class="flex justify-between gap-2"><span class="text-slate-400">Category</span><strong class="text-slate-900 dark:text-white" id="mCategory">-</strong></div>
                <div class="flex justify-between gap-2"><span class="text-slate-400">Model</span><strong class="text-slate-900 dark:text-white" id="mModel">-</strong></div>
                <div class="flex justify-between gap-2"><span class="text-slate-400">Plate Number</span><strong class="font-mono text-red-600 dark:text-amber-400" id="mPlate">-</strong></div>
                <div class="flex justify-between gap-2"><span class="text-slate-400">License No</span><strong class="font-mono text-slate-900 dark:text-white" id="mLicense">-</strong></div>
            </div>
        </div>

        <!-- Payout Bank & Verification Strip -->
        <div class="p-4 rounded-2xl bg-[#FFF4DF]/70 dark:bg-zinc-800/70 border border-amber-200/70 dark:border-zinc-700 grid grid-cols-2 sm:grid-cols-4 gap-3 text-xs">
            <div>
                <span class="text-[10px] text-slate-500 block font-semibold">Bank Name</span>
                <strong class="text-slate-900 dark:text-white" id="mBankName">-</strong>
            </div>
            <div>
                <span class="text-[10px] text-slate-500 block font-semibold">Account No</span>
                <strong class="font-mono text-slate-900 dark:text-white" id="mAccountNo">-</strong>
            </div>
            <div>
                <span class="text-[10px] text-slate-500 block font-semibold">IFSC Code</span>
                <strong class="font-mono text-slate-900 dark:text-white" id="mIfsc">-</strong>
            </div>
            <div>
                <span class="text-[10px] text-slate-500 block font-semibold">KYC Fee</span>
                <strong class="text-emerald-600 font-extrabold" id="mPaymentStatus">Paid</strong>
            </div>
        </div>

        <!-- Uploaded KYC Document Gallery -->
        <div>
            <h4 class="font-extrabold text-[11px] uppercase tracking-wider text-slate-500 mb-2.5">Uploaded KYC Documents (Click to enlarge)</h4>
            <div class="grid grid-cols-2 sm:grid-cols-4 gap-3 text-center text-xs">
                <div class="border border-amber-100 dark:border-zinc-700 rounded-2xl p-2 bg-[#F4F5F7] dark:bg-zinc-800">
                    <p class="text-[10px] font-bold text-slate-500 mb-1.5">Profile Photo</p>
                    <img id="mDocProfile" src="" alt="Profile" class="h-28 w-full object-cover rounded-xl cursor-pointer hover:opacity-90 transition" onclick="window.open(this.src, '_blank')">
                </div>
                <div class="border border-amber-100 dark:border-zinc-700 rounded-2xl p-2 bg-[#F4F5F7] dark:bg-zinc-800">
                    <p class="text-[10px] font-bold text-slate-500 mb-1.5">DL Front</p>
                    <img id="mDocDlFront" src="" alt="DL Front" class="h-28 w-full object-cover rounded-xl cursor-pointer hover:opacity-90 transition" onclick="window.open(this.src, '_blank')">
                </div>
                <div class="border border-amber-100 dark:border-zinc-700 rounded-2xl p-2 bg-[#F4F5F7] dark:bg-zinc-800">
                    <p class="text-[10px] font-bold text-slate-500 mb-1.5">DL Back</p>
                    <img id="mDocDlBack" src="" alt="DL Back" class="h-28 w-full object-cover rounded-xl cursor-pointer hover:opacity-90 transition" onclick="window.open(this.src, '_blank')">
                </div>
                <div class="border border-amber-100 dark:border-zinc-700 rounded-2xl p-2 bg-[#F4F5F7] dark:bg-zinc-800">
                    <p class="text-[10px] font-bold text-slate-500 mb-1.5">RC Book</p>
                    <img id="mDocRcBook" src="" alt="RC Book" class="h-28 w-full object-cover rounded-xl cursor-pointer hover:opacity-90 transition" onclick="window.open(this.src, '_blank')">
                </div>
            </div>
        </div>

        <!-- Bottom Action Bar -->
        <div class="border-t border-amber-100/70 dark:border-zinc-800 pt-4 flex flex-wrap items-center justify-between gap-2">
            <button type="button" id="mQuickEditBtn" class="px-4 py-2 rounded-xl bg-[#F4F5F7] dark:bg-zinc-800 text-slate-700 dark:text-zinc-200 font-bold text-xs hover:bg-amber-100 transition-colors">
                <i class="fa-regular fa-pen-to-square mr-1"></i> Edit Details
            </button>
            <div class="flex items-center gap-2">
                <button onclick="closeDriverModal()" class="px-4 py-2 rounded-xl border border-slate-200 dark:border-zinc-700 text-slate-600 dark:text-zinc-300 font-semibold text-xs hover:bg-slate-50 dark:hover:bg-zinc-800">
                    Close
                </button>
                <button type="button" id="mQuickRejectBtn" class="px-4 py-2 rounded-xl bg-red-50 text-red-600 hover:bg-red-100 font-bold text-xs border border-red-200 transition-colors">
                    Reject
                </button>
                <form id="mApproveForm" method="POST" action="">
                    @csrf
                    <button type="submit" id="mApproveBtn" class="px-5 py-2 rounded-xl bg-emerald-600 hover:bg-emerald-700 text-white font-bold text-xs shadow-sm transition-colors">
                        Approve Partner
                    </button>
                </form>
            </div>
        </div>
    </div>
</div>

<!-- REDESIGNED ADD DRIVER MODAL (Clean Login-Style Card & Sections) -->
<div id="addDriverModal" class="fixed inset-0 bg-black/50 backdrop-blur-sm z-50 hidden flex items-center justify-center p-4">
    <div class="bg-white dark:bg-zinc-900 rounded-[28px] max-w-2xl w-full max-h-[92vh] overflow-y-auto shadow-[0_28px_70px_-15px_rgba(0,0,0,0.45)] border border-amber-100 dark:border-zinc-800 p-6 sm:p-7 space-y-5">
        <div class="flex items-center justify-between border-b border-amber-100/70 dark:border-zinc-800 pb-4">
            <div class="flex items-center gap-3">
                <div class="w-10 h-10 rounded-xl bg-gradient-to-br from-amber-400 to-red-600 text-white font-bold flex items-center justify-center shadow-sm shadow-red-600/20">
                    <i class="fa-solid fa-user-plus text-sm"></i>
                </div>
                <div>
                    <h3 class="font-extrabold text-base text-slate-900 dark:text-white">Register New Driver Partner</h3>
                    <p class="text-[11px] text-slate-400">Onboard a driver directly into Namma Taxi fleet database</p>
                </div>
            </div>
            <button onclick="document.getElementById('addDriverModal').classList.add('hidden')" class="w-8 h-8 rounded-xl bg-[#F4F5F7] dark:bg-zinc-800 text-slate-500 hover:text-red-600 flex items-center justify-center">
                <i class="fa-solid fa-xmark text-sm"></i>
            </button>
        </div>

        <form action="{{ url('/admin/drivers/store') }}" method="POST" enctype="multipart/form-data" class="space-y-5 text-xs">
            @csrf

            <!-- Section 1: Personal Info -->
            <div class="p-4 rounded-2xl bg-[#FFFDF8] dark:bg-zinc-800/40 border border-amber-100/70 dark:border-zinc-800 space-y-3">
                <div class="flex items-center gap-2">
                    <span class="w-6 h-[3px] rounded-full bg-gradient-to-r from-amber-400 to-red-600"></span>
                    <p class="font-extrabold text-slate-800 dark:text-white uppercase text-[10px] tracking-wider">1. Personal & Location</p>
                </div>
                <div class="grid grid-cols-1 sm:grid-cols-2 gap-3">
                    <div>
                        <label class="block font-semibold text-slate-700 dark:text-zinc-300 mb-1.5">Full Name *</label>
                        <input type="text" name="name" required placeholder="Enter driver full name" class="soft-input w-full p-3 text-xs font-medium">
                    </div>
                    <div>
                        <label class="block font-semibold text-slate-700 dark:text-zinc-300 mb-1.5">Mobile Number (10 Digits) *</label>
                        <input type="tel" name="phone" required maxlength="15" placeholder="Enter 10-digit phone number" class="soft-input w-full p-3 text-xs font-mono font-medium">
                    </div>
                    <div>
                        <label class="block font-semibold text-slate-700 dark:text-zinc-300 mb-1.5">Email Address</label>
                        <input type="email" name="email" placeholder="Enter email (optional)" class="soft-input w-full p-3 text-xs font-medium">
                    </div>
                    <div class="grid grid-cols-2 gap-2">
                        <div>
                            <label class="block font-semibold text-slate-700 dark:text-zinc-300 mb-1.5">District *</label>
                            <select name="district" class="soft-input w-full p-3 text-xs font-semibold">
                                <option value="Coimbatore" selected>Coimbatore</option>
                                <option value="Chennai">Chennai</option>
                                <option value="Madurai">Madurai</option>
                                <option value="Salem">Salem</option>
                                <option value="Trichy">Trichy</option>
                                <option value="Tiruppur">Tiruppur</option>
                                <option value="Erode">Erode</option>
                                <option value="Tirunelveli">Tirunelveli</option>
                            </select>
                        </div>
                        <div>
                            <label class="block font-semibold text-slate-700 dark:text-zinc-300 mb-1.5">Area *</label>
                            <input type="text" name="area" required placeholder="e.g., RS Puram" class="soft-input w-full p-3 text-xs font-medium">
                        </div>
                    </div>
                </div>
            </div>

            <!-- Section 2: Vehicle & License -->
            <div class="p-4 rounded-2xl bg-[#FFFDF8] dark:bg-zinc-800/40 border border-amber-100/70 dark:border-zinc-800 space-y-3">
                <div class="flex items-center gap-2">
                    <span class="w-6 h-[3px] rounded-full bg-gradient-to-r from-amber-400 to-red-600"></span>
                    <p class="font-extrabold text-slate-800 dark:text-white uppercase text-[10px] tracking-wider">2. Vehicle & License Details</p>
                </div>
                <div class="grid grid-cols-1 sm:grid-cols-2 gap-3">
                    <div>
                        <label class="block font-semibold text-slate-700 dark:text-zinc-300 mb-1.5">Vehicle Category *</label>
                        <select name="vehicle_category" class="soft-input w-full p-3 text-xs font-semibold">
                            <option value="Auto Rickshaw">Auto Rickshaw</option>
                            <option value="Bike">Bike</option>
                            <option value="Daily Ride (Mini Cab)" selected>Daily Ride (Mini Cab)</option>
                            <option value="Prime Sedan">Prime Sedan</option>
                            <option value="SUV 6-Seater">SUV 6-Seater</option>
                        </select>
                    </div>
                    <div>
                        <label class="block font-semibold text-slate-700 dark:text-zinc-300 mb-1.5">Vehicle Model *</label>
                        <input type="text" name="vehicle_model" required placeholder="e.g., Maruti Swift / Bajaj RE" class="soft-input w-full p-3 text-xs font-medium">
                    </div>
                    <div>
                        <label class="block font-semibold text-slate-700 dark:text-zinc-300 mb-1.5">Vehicle Plate Number *</label>
                        <input type="text" name="vehicle_number" required placeholder="e.g., TN 38 AB 1234" class="soft-input w-full p-3 text-xs font-mono uppercase font-semibold">
                    </div>
                    <div>
                        <label class="block font-semibold text-slate-700 dark:text-zinc-300 mb-1.5">Driving License Number *</label>
                        <input type="text" name="license_number" required placeholder="e.g., TN3820220001234" class="soft-input w-full p-3 text-xs font-mono uppercase font-semibold">
                    </div>
                </div>
            </div>

            <!-- Section 3: Payout Bank Account (Optional) -->
            <div class="p-4 rounded-2xl bg-[#FFFDF8] dark:bg-zinc-800/40 border border-amber-100/70 dark:border-zinc-800 space-y-3">
                <div class="flex items-center gap-2">
                    <span class="w-6 h-[3px] rounded-full bg-gradient-to-r from-amber-400 to-red-600"></span>
                    <p class="font-extrabold text-slate-800 dark:text-white uppercase text-[10px] tracking-wider">3. Bank Payout Details (Optional)</p>
                </div>
                <div class="grid grid-cols-1 sm:grid-cols-2 gap-3">
                    <div>
                        <label class="block font-semibold text-slate-700 dark:text-zinc-300 mb-1.5">Bank Name</label>
                        <input type="text" name="bank_name" placeholder="e.g., State Bank of India" class="soft-input w-full p-3 text-xs font-medium">
                    </div>
                    <div>
                        <label class="block font-semibold text-slate-700 dark:text-zinc-300 mb-1.5">Branch Name</label>
                        <input type="text" name="branch_name" placeholder="e.g., RS Puram Branch" class="soft-input w-full p-3 text-xs font-medium">
                    </div>
                    <div>
                        <label class="block font-semibold text-slate-700 dark:text-zinc-300 mb-1.5">Account Number</label>
                        <input type="text" name="account_number" placeholder="Enter bank account number" class="soft-input w-full p-3 text-xs font-mono font-medium">
                    </div>
                    <div>
                        <label class="block font-semibold text-slate-700 dark:text-zinc-300 mb-1.5">IFSC Code</label>
                        <input type="text" name="ifsc_code" placeholder="e.g., SBIN0000823" class="soft-input w-full p-3 text-xs font-mono uppercase font-medium">
                    </div>
                </div>
            </div>

            <!-- Section 4: KYC Document Uploads -->
            <div class="p-4 rounded-2xl bg-[#FFFDF8] dark:bg-zinc-800/40 border border-amber-100/70 dark:border-zinc-800 space-y-3">
                <div class="flex items-center justify-between">
                    <div class="flex items-center gap-2">
                        <span class="w-6 h-[3px] rounded-full bg-gradient-to-r from-amber-400 to-red-600"></span>
                        <p class="font-extrabold text-slate-800 dark:text-white uppercase text-[10px] tracking-wider">4. KYC Document Uploads</p>
                    </div>
                    <span class="text-[10px] text-slate-400">JPG / PNG / PDF (Max 5MB)</span>
                </div>

                <div class="grid grid-cols-1 sm:grid-cols-2 gap-3">
                    <!-- Profile Photo -->
                    <label class="p-3 rounded-xl bg-[#F4F5F7] dark:bg-zinc-800 border border-dashed border-amber-300 dark:border-zinc-600 hover:border-red-500 cursor-pointer flex items-center gap-3 transition-colors">
                        <img id="prev_profile_photo" src="" alt="" class="w-11 h-11 rounded-lg object-cover hidden shrink-0 border border-amber-200">
                        <div id="icon_profile_photo" class="w-11 h-11 rounded-lg bg-amber-500/15 text-amber-600 flex items-center justify-center shrink-0">
                            <i class="fa-solid fa-camera text-sm"></i>
                        </div>
                        <div class="min-w-0 flex-1">
                            <p class="font-bold text-slate-800 dark:text-white">Profile Photo</p>
                            <p id="label_profile_photo" class="text-[10px] text-slate-400 truncate">Choose image...</p>
                        </div>
                        <input type="file" name="profile_photo" accept="image/*" class="hidden" onchange="previewDriverDoc(this, 'prev_profile_photo', 'icon_profile_photo', 'label_profile_photo')">
                    </label>

                    <!-- DL Front -->
                    <label class="p-3 rounded-xl bg-[#F4F5F7] dark:bg-zinc-800 border border-dashed border-amber-300 dark:border-zinc-600 hover:border-red-500 cursor-pointer flex items-center gap-3 transition-colors">
                        <img id="prev_license_front" src="" alt="" class="w-11 h-11 rounded-lg object-cover hidden shrink-0 border border-amber-200">
                        <div id="icon_license_front" class="w-11 h-11 rounded-lg bg-red-500/15 text-red-600 flex items-center justify-center shrink-0">
                            <i class="fa-solid fa-id-card text-sm"></i>
                        </div>
                        <div class="min-w-0 flex-1">
                            <p class="font-bold text-slate-800 dark:text-white">Driving License (Front)</p>
                            <p id="label_license_front" class="text-[10px] text-slate-400 truncate">Choose image / PDF...</p>
                        </div>
                        <input type="file" name="license_front" accept="image/*,.pdf" class="hidden" onchange="previewDriverDoc(this, 'prev_license_front', 'icon_license_front', 'label_license_front')">
                    </label>

                    <!-- DL Back -->
                    <label class="p-3 rounded-xl bg-[#F4F5F7] dark:bg-zinc-800 border border-dashed border-amber-300 dark:border-zinc-600 hover:border-red-500 cursor-pointer flex items-center gap-3 transition-colors">
                        <img id="prev_license_back" src="" alt="" class="w-11 h-11 rounded-lg object-cover hidden shrink-0 border border-amber-200">
                        <div id="icon_license_back" class="w-11 h-11 rounded-lg bg-amber-500/15 text-amber-600 flex items-center justify-center shrink-0">
                            <i class="fa-regular fa-id-card text-sm"></i>
                        </div>
                        <div class="min-w-0 flex-1">
                            <p class="font-bold text-slate-800 dark:text-white">Driving License (Back)</p>
                            <p id="label_license_back" class="text-[10px] text-slate-400 truncate">Choose image / PDF...</p>
                        </div>
                        <input type="file" name="license_back" accept="image/*,.pdf" class="hidden" onchange="previewDriverDoc(this, 'prev_license_back', 'icon_license_back', 'label_license_back')">
                    </label>

                    <!-- RC Book -->
                    <label class="p-3 rounded-xl bg-[#F4F5F7] dark:bg-zinc-800 border border-dashed border-amber-300 dark:border-zinc-600 hover:border-red-500 cursor-pointer flex items-center gap-3 transition-colors">
                        <img id="prev_rc_book" src="" alt="" class="w-11 h-11 rounded-lg object-cover hidden shrink-0 border border-amber-200">
                        <div id="icon_rc_book" class="w-11 h-11 rounded-lg bg-red-500/15 text-red-600 flex items-center justify-center shrink-0">
                            <i class="fa-solid fa-file-contract text-sm"></i>
                        </div>
                        <div class="min-w-0 flex-1">
                            <p class="font-bold text-slate-800 dark:text-white">Vehicle RC Book</p>
                            <p id="label_rc_book" class="text-[10px] text-slate-400 truncate">Choose image / PDF...</p>
                        </div>
                        <input type="file" name="rc_book" accept="image/*,.pdf" class="hidden" onchange="previewDriverDoc(this, 'prev_rc_book', 'icon_rc_book', 'label_rc_book')">
                    </label>
                </div>
            </div>

            <div class="flex items-center justify-end gap-2.5 pt-2">
                <button type="button" onclick="document.getElementById('addDriverModal').classList.add('hidden')" class="px-4 py-2.5 rounded-xl border border-slate-200 dark:border-zinc-700 text-slate-600 dark:text-zinc-300 font-semibold">
                    Cancel
                </button>
                <button type="submit" class="btn-namma-gradient px-6 py-2.5 rounded-xl font-extrabold text-xs uppercase tracking-wider">
                    Register Driver Partner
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

        <form id="editDriverForm" method="POST" action="" enctype="multipart/form-data" class="space-y-3 text-xs">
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

            <div class="pt-1">
                <label class="block font-bold text-slate-700 dark:text-zinc-300 mb-1.5 text-[10px] uppercase">Replace KYC Documents (Optional)</label>
                <div class="grid grid-cols-2 gap-2">
                    <div>
                        <span class="block text-[10px] text-slate-400 mb-1">Profile Photo</span>
                        <input type="file" name="profile_photo" accept="image/*" class="w-full text-[11px] text-slate-500 file:mr-2 file:py-1 file:px-2.5 file:rounded-lg file:border-0 file:bg-amber-50 file:text-red-600 file:font-semibold">
                    </div>
                    <div>
                        <span class="block text-[10px] text-slate-400 mb-1">DL Front</span>
                        <input type="file" name="license_front" accept="image/*,.pdf" class="w-full text-[11px] text-slate-500 file:mr-2 file:py-1 file:px-2.5 file:rounded-lg file:border-0 file:bg-amber-50 file:text-red-600 file:font-semibold">
                    </div>
                    <div>
                        <span class="block text-[10px] text-slate-400 mb-1">DL Back</span>
                        <input type="file" name="license_back" accept="image/*,.pdf" class="w-full text-[11px] text-slate-500 file:mr-2 file:py-1 file:px-2.5 file:rounded-lg file:border-0 file:bg-amber-50 file:text-red-600 file:font-semibold">
                    </div>
                    <div>
                        <span class="block text-[10px] text-slate-400 mb-1">RC Book</span>
                        <input type="file" name="rc_book" accept="image/*,.pdf" class="w-full text-[11px] text-slate-500 file:mr-2 file:py-1 file:px-2.5 file:rounded-lg file:border-0 file:bg-amber-50 file:text-red-600 file:font-semibold">
                    </div>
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
    function openDriverModal(driver) {
        document.getElementById('mDriverName').innerText = driver.name || '-';
        document.getElementById('mDriverId').innerText = driver.driver_id || ('DRV-TN-' + driver.id);
        document.getElementById('mPhone').innerText = driver.phone || '-';
        document.getElementById('mEmail').innerText = driver.email || 'Not provided';
        document.getElementById('mLocation').innerText = [driver.area, driver.district || driver.city].filter(Boolean).join(', ') || '-';
        document.getElementById('mJoined').innerText = driver.created_at ? new Date(driver.created_at).toLocaleDateString() : '-';

        document.getElementById('mCategory').innerText = driver.vehicle_category || '-';
        document.getElementById('mModel').innerText = driver.vehicle_model || '-';
        document.getElementById('mPlate').innerText = driver.vehicle_number || '-';
        document.getElementById('mLicense').innerText = driver.license_number || '-';

        document.getElementById('mRating').innerText = Number(driver.rating || 5).toFixed(1);
        document.getElementById('mTrips').innerText = driver.total_trips || 0;
        document.getElementById('mWallet').innerText = '₹' + Number(driver.wallet_balance || 0).toFixed(2);

        const statusBadge = document.getElementById('mStatusBadge');
        if (driver.account_status === 'approved') {
            statusBadge.className = 'px-2.5 py-0.5 rounded-full text-[10px] font-bold bg-emerald-50 text-emerald-700 border border-emerald-200';
            statusBadge.innerText = 'Approved';
            document.getElementById('mApproveBtn').classList.add('hidden');
        } else if (driver.account_status === 'rejected') {
            statusBadge.className = 'px-2.5 py-0.5 rounded-full text-[10px] font-bold bg-red-50 text-red-700 border border-red-200';
            statusBadge.innerText = 'Rejected';
            document.getElementById('mApproveBtn').classList.remove('hidden');
        } else {
            statusBadge.className = 'px-2.5 py-0.5 rounded-full text-[10px] font-bold bg-amber-50 text-amber-700 border border-amber-200';
            statusBadge.innerText = 'Pending';
            document.getElementById('mApproveBtn').classList.remove('hidden');
        }

        const dutyBadge = document.getElementById('mDutyBadge');
        if (driver.is_online) {
            dutyBadge.className = 'px-2 py-0.5 rounded-full text-[10px] font-bold bg-emerald-600 text-white';
            dutyBadge.innerText = 'ONLINE';
        } else {
            dutyBadge.className = 'px-2 py-0.5 rounded-full text-[10px] font-bold bg-slate-200 text-slate-600';
            dutyBadge.innerText = 'OFFLINE';
        }

        const rejBox = document.getElementById('mRejectionBox');
        if (driver.account_status === 'rejected' && driver.rejection_reason) {
            document.getElementById('mRejectionText').innerText = driver.rejection_reason;
            rejBox.classList.remove('hidden');
        } else {
            rejBox.classList.add('hidden');
        }

        const avatarImg = document.getElementById('mAvatarImg');
        const avatarFallback = document.getElementById('mAvatarFallback');
        if (driver.profile_photo_path) {
            avatarImg.src = driver.profile_photo_path;
            avatarImg.classList.remove('hidden');
            avatarFallback.classList.add('hidden');
        } else {
            avatarImg.classList.add('hidden');
            avatarFallback.classList.remove('hidden');
            avatarFallback.innerText = (driver.name || 'DR').substring(0, 2).toUpperCase();
        }

        document.getElementById('mBankName').innerText = driver.bank_name || 'N/A';
        document.getElementById('mAccountNo').innerText = driver.account_number || 'N/A';
        document.getElementById('mIfsc').innerText = driver.ifsc_code || 'N/A';
        document.getElementById('mPaymentStatus').innerText = driver.payment_amount ? ('₹' + Number(driver.payment_amount).toFixed(0) + ' (' + (driver.payment_status || 'Paid') + ')') : 'N/A';

        const placeholder = 'https://placehold.co/400x300/f4f5f7/94a3b8?text=No+Document';
        document.getElementById('mDocProfile').src = driver.profile_photo_path || placeholder;
        document.getElementById('mDocDlFront').src = driver.license_front_path || placeholder;
        document.getElementById('mDocDlBack').src = driver.license_back_path || placeholder;
        document.getElementById('mDocRcBook').src = driver.rc_book_path || placeholder;

        document.getElementById('mApproveForm').action = '/admin/drivers/' + driver.id + '/approve';
        document.getElementById('mQuickEditBtn').onclick = () => {
            closeDriverModal();
            openEditDriverModal(driver);
        };
        document.getElementById('mQuickRejectBtn').onclick = () => {
            closeDriverModal();
            openRejectModal(driver.id, driver.name);
        };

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

    function previewDriverDoc(input, imgId, iconId, labelId) {
        const img = document.getElementById(imgId);
        const icon = document.getElementById(iconId);
        const label = document.getElementById(labelId);
        const file = input.files && input.files[0];

        if (!file) return;
        label.innerText = file.name;

        if (file.type && file.type.startsWith('image/')) {
            const reader = new FileReader();
            reader.onload = function (e) {
                img.src = e.target.result;
                img.classList.remove('hidden');
                icon.classList.add('hidden');
            };
            reader.readAsDataURL(file);
        } else {
            img.classList.add('hidden');
            icon.classList.remove('hidden');
        }
    }
</script>
@endsection
