@extends('admin.layout')

@section('title', 'Promotions & Offers - DropX Admin')

@section('content')
<div class="space-y-6">
    <!-- Top Action Bar -->
    <div class="flex flex-col sm:flex-row sm:items-center justify-between gap-4">
        <div>
            <h1 class="text-2xl font-black text-slate-900 dark:text-white tracking-tight">Promotions & Discount Codes</h1>
            <p class="text-sm text-slate-500 dark:text-slate-400 mt-0.5">Manage live coupons, ride discounts, and driver incentives for Namma Taxi and Namma Driver apps</p>
        </div>
        <div class="flex items-center gap-2.5">
            <button onclick="openAddPromoModal()" class="inline-flex items-center gap-2 px-4 py-2.5 bg-emerald-600 hover:bg-emerald-700 active:bg-emerald-800 text-white font-semibold text-sm rounded-xl shadow-sm transition">
                <i class="fa-solid fa-plus text-xs"></i>
                <span>Add Promotion</span>
            </button>
        </div>
    </div>

    <!-- Stats Cards -->
    <div class="grid grid-cols-1 sm:grid-cols-2 lg:grid-cols-4 gap-4">
        <div class="bg-white dark:bg-slate-900 border border-slate-200/80 dark:border-slate-800 rounded-2xl p-5 shadow-xs flex items-center gap-4">
            <div class="w-12 h-12 rounded-xl bg-emerald-50 dark:bg-emerald-950/50 text-emerald-600 dark:text-emerald-400 flex items-center justify-center text-xl shrink-0">
                <i class="fa-solid fa-ticket"></i>
            </div>
            <div>
                <p class="text-xs font-semibold text-slate-500 dark:text-slate-400 uppercase tracking-wider">Total Coupons</p>
                <h3 class="text-2xl font-black text-slate-900 dark:text-white mt-0.5">{{ $promotions->total() }}</h3>
            </div>
        </div>
        <div class="bg-white dark:bg-slate-900 border border-slate-200/80 dark:border-slate-800 rounded-2xl p-5 shadow-xs flex items-center gap-4">
            <div class="w-12 h-12 rounded-xl bg-blue-50 dark:bg-blue-950/50 text-blue-600 dark:text-blue-400 flex items-center justify-center text-xl shrink-0">
                <i class="fa-solid fa-users"></i>
            </div>
            <div>
                <p class="text-xs font-semibold text-slate-500 dark:text-slate-400 uppercase tracking-wider">User App Offers</p>
                <h3 class="text-2xl font-black text-slate-900 dark:text-white mt-0.5">{{ $promotions->whereIn('applicable_app', ['user_app', 'both'])->count() }}</h3>
            </div>
        </div>
        <div class="bg-white dark:bg-slate-900 border border-slate-200/80 dark:border-slate-800 rounded-2xl p-5 shadow-xs flex items-center gap-4">
            <div class="w-12 h-12 rounded-xl bg-amber-50 dark:bg-amber-950/50 text-amber-600 dark:text-amber-400 flex items-center justify-center text-xl shrink-0">
                <i class="fa-solid fa-id-card"></i>
            </div>
            <div>
                <p class="text-xs font-semibold text-slate-500 dark:text-slate-400 uppercase tracking-wider">Driver Incentives</p>
                <h3 class="text-2xl font-black text-slate-900 dark:text-white mt-0.5">{{ $promotions->whereIn('applicable_app', ['driver_app', 'both'])->count() }}</h3>
            </div>
        </div>
        <div class="bg-white dark:bg-slate-900 border border-slate-200/80 dark:border-slate-800 rounded-2xl p-5 shadow-xs flex items-center gap-4">
            <div class="w-12 h-12 rounded-xl bg-red-50 dark:bg-red-950/50 text-red-600 dark:text-red-400 flex items-center justify-center text-xl shrink-0">
                <i class="fa-solid fa-bolt"></i>
            </div>
            <div>
                <p class="text-xs font-semibold text-slate-500 dark:text-slate-400 uppercase tracking-wider">Active Live</p>
                <h3 class="text-2xl font-black text-slate-900 dark:text-white mt-0.5">{{ $promotions->where('is_active', true)->count() }}</h3>
            </div>
        </div>
    </div>

    <!-- Search Bar -->
    <div class="bg-white dark:bg-zinc-900 p-4 rounded-[24px] border border-amber-100/80 dark:border-zinc-800 flex flex-col sm:flex-row gap-2.5 items-center justify-between">
        <form action="{{ url('/admin/promotions') }}" method="GET" class="flex items-center gap-2 w-full sm:w-auto flex-1">
            <div class="relative flex-1 min-w-[240px]">
                <i class="fa-solid fa-magnifying-glass absolute left-3.5 top-1/2 -translate-y-1/2 text-slate-400 text-xs"></i>
                <input type="text" name="search" value="{{ request('search') }}" placeholder="Search promo code, title, description..." class="w-full pl-9 pr-3.5 py-2.5 text-xs font-medium">
            </div>
            <button type="submit" class="btn-namma-gradient px-4 py-2.5 rounded-xl font-bold text-xs transition-all">
                Search
            </button>
            @if(request()->filled('search'))
                <a href="{{ url('/admin/promotions') }}" class="px-3 py-2 rounded-xl text-slate-500 hover:text-red-600 text-xs font-semibold">
                    Reset
                </a>
            @endif
        </form>
        <div class="text-xs text-slate-400 font-medium">
            Showing <strong class="text-slate-800 dark:text-white">{{ $promotions->count() }}</strong> of <strong class="text-slate-800 dark:text-white">{{ $promotions->total() }}</strong>
        </div>
    </div>

    <!-- Promotions Table Container -->
    <div class="bg-white dark:bg-slate-900 border border-slate-200/80 dark:border-slate-800 rounded-2xl shadow-xs overflow-hidden">
        <div class="p-5 border-b border-slate-200/80 dark:border-slate-800 flex flex-col sm:flex-row sm:items-center justify-between gap-4">
            <div class="flex items-center gap-3">
                <span class="w-2.5 h-2.5 rounded-full bg-emerald-500"></span>
                <h2 class="text-base font-bold text-slate-900 dark:text-white">Active Promotion Campaigns</h2>
            </div>
            <div class="text-xs text-slate-500 dark:text-slate-400">
                Showing {{ $promotions->firstItem() ?? 0 }} to {{ $promotions->lastItem() ?? 0 }} of {{ $promotions->total() }} entries
            </div>
        </div>

        <div class="overflow-x-auto">
            <table class="w-full text-left text-sm">
                <thead class="bg-slate-50 dark:bg-slate-800/60 text-xs uppercase font-bold text-slate-500 dark:text-slate-400 border-b border-slate-200/80 dark:border-slate-800">
                    <tr>
                        <th class="px-5 py-3.5">Promo Code</th>
                        <th class="px-5 py-3.5">Campaign Title</th>
                        <th class="px-5 py-3.5">Discount</th>
                        <th class="px-5 py-3.5">Target App</th>
                        <th class="px-5 py-3.5">Validity</th>
                        <th class="px-5 py-3.5">Status</th>
                        <th class="px-5 py-3.5 text-right">Actions</th>
                    </tr>
                </thead>
                <tbody class="divide-y divide-slate-200/80 dark:divide-slate-800 font-normal">
                    @forelse($promotions as $promo)
                    <tr class="hover:bg-slate-50/70 dark:hover:bg-slate-800/40 transition">
                        <!-- Code -->
                        <td class="px-5 py-4 whitespace-nowrap">
                            <span class="inline-flex items-center gap-1.5 px-3 py-1 rounded-lg bg-emerald-50 dark:bg-emerald-950/40 border border-emerald-200 dark:border-emerald-800 text-emerald-700 dark:text-emerald-300 font-mono font-bold text-xs tracking-wider">
                                <i class="fa-solid fa-tag text-[10px]"></i>
                                {{ $promo->promo_code }}
                            </span>
                        </td>

                        <!-- Title & Description -->
                        <td class="px-5 py-4">
                            <div class="font-bold text-slate-900 dark:text-white">{{ $promo->title }}</div>
                            <div class="text-xs text-slate-500 dark:text-slate-400 mt-0.5 line-clamp-1 max-w-xs">{{ $promo->description ?? 'No description provided' }}</div>
                        </td>

                        <!-- Discount -->
                        <td class="px-5 py-4 whitespace-nowrap">
                            <div class="font-bold text-slate-900 dark:text-white">{{ $promo->discount_percent }}% OFF</div>
                            <div class="text-xs text-slate-500 dark:text-slate-400">Up to ₹{{ number_format($promo->max_discount, 0) }}</div>
                        </td>

                        <!-- Target App -->
                        <td class="px-5 py-4 whitespace-nowrap">
                            @if($promo->applicable_app === 'user_app')
                                <span class="inline-flex items-center gap-1 px-2.5 py-1 rounded-md text-xs font-semibold bg-blue-50 dark:bg-blue-950/40 text-blue-700 dark:text-blue-300 border border-blue-200 dark:border-blue-800">
                                    <i class="fa-solid fa-taxi text-[10px]"></i> Namma Taxi (User)
                                </span>
                            @elseif($promo->applicable_app === 'driver_app')
                                <span class="inline-flex items-center gap-1 px-2.5 py-1 rounded-md text-xs font-semibold bg-amber-50 dark:bg-amber-950/40 text-amber-700 dark:text-amber-300 border border-amber-200 dark:border-amber-800">
                                    <i class="fa-solid fa-id-card text-[10px]"></i> Namma Driver
                                </span>
                            @else
                                <span class="inline-flex items-center gap-1 px-2.5 py-1 rounded-md text-xs font-semibold bg-red-50 dark:bg-red-950/40 text-red-700 dark:text-red-300 border border-red-200 dark:border-red-800">
                                    <i class="fa-solid fa-arrows-split-up-and-left text-[10px]"></i> Both Apps
                                </span>
                            @endif
                        </td>

                        <!-- Validity -->
                        <td class="px-5 py-4 whitespace-nowrap text-xs text-slate-600 dark:text-slate-400">
                            @if($promo->valid_until)
                                <div><i class="fa-regular fa-calendar-check mr-1 text-slate-400"></i>{{ \Carbon\Carbon::parse($promo->valid_until)->format('d M Y') }}</div>
                                @if(\Carbon\Carbon::parse($promo->valid_until)->isPast())
                                    <span class="text-[10px] text-red-500 font-semibold">Expired</span>
                                @else
                                    <span class="text-[10px] text-emerald-600 dark:text-emerald-400 font-semibold">Active</span>
                                @endif
                            @else
                                <span class="text-slate-400">Lifetime Valid</span>
                            @endif
                        </td>

                        <!-- Status -->
                        <td class="px-5 py-4 whitespace-nowrap">
                            @if($promo->is_active)
                                <span class="inline-flex items-center gap-1 px-2.5 py-0.5 rounded-full text-xs font-semibold bg-emerald-100 dark:bg-emerald-950/60 text-emerald-700 dark:text-emerald-400">
                                    <span class="w-1.5 h-1.5 rounded-full bg-emerald-500 animate-pulse"></span> Active
                                </span>
                            @else
                                <span class="inline-flex items-center gap-1 px-2.5 py-0.5 rounded-full text-xs font-semibold bg-slate-100 dark:bg-slate-800 text-slate-600 dark:text-slate-400">
                                    Paused
                                </span>
                            @endif
                        </td>

                        <!-- Actions -->
                        <td class="px-5 py-4 whitespace-nowrap text-right">
                            <div class="inline-flex items-center gap-1.5">
                                <button type="button" 
                                    onclick='openEditPromoModal(@json($promo))'
                                    class="p-2 rounded-lg text-slate-500 hover:text-emerald-600 hover:bg-emerald-50 dark:hover:bg-slate-800 transition" 
                                    title="Edit Promotion">
                                    <i class="fa-solid fa-pen-to-square text-sm"></i>
                                </button>
                                <form action="{{ route('admin.promotions.delete', $promo->id) }}" method="POST" onsubmit="return confirm('Are you sure you want to delete promo code {{ $promo->promo_code }}?')">
                                    @csrf
                                    <button type="submit" class="p-2 rounded-lg text-slate-500 hover:text-red-600 hover:bg-red-50 dark:hover:bg-slate-800 transition" title="Delete Promotion">
                                        <i class="fa-solid fa-trash text-sm"></i>
                                    </button>
                                </form>
                            </div>
                        </td>
                    </tr>
                    @empty
                    <tr>
                        <td colspan="7" class="px-5 py-12 text-center text-slate-400">
                            <i class="fa-solid fa-ticket text-3xl mb-2 text-slate-300 dark:text-slate-600"></i>
                            <p class="font-medium">No promotion campaigns created yet</p>
                        </td>
                    </tr>
                    @endforelse
                </tbody>
            </table>
        </div>

        @if($promotions->hasPages())
        <div class="p-4 border-t border-slate-200/80 dark:border-slate-800">
            {{ $promotions->links() }}
        </div>
        @endif
    </div>
</div>

<!-- Add Promotion Modal -->
<div id="addPromoModal" class="fixed inset-0 z-50 hidden bg-slate-900/60 backdrop-blur-xs flex items-center justify-center p-4 overflow-y-auto">
    <div class="bg-white dark:bg-slate-900 rounded-2xl max-w-lg w-full p-6 border border-slate-200 dark:border-slate-800 shadow-xl my-8">
        <div class="flex items-center justify-between pb-4 border-b border-slate-100 dark:border-slate-800">
            <h3 class="text-lg font-bold text-slate-900 dark:text-white flex items-center gap-2">
                <i class="fa-solid fa-tag text-emerald-600"></i>
                Create New Promotion
            </h3>
            <button onclick="closeAddPromoModal()" class="text-slate-400 hover:text-slate-600 dark:hover:text-white">
                <i class="fa-solid fa-xmark text-lg"></i>
            </button>
        </div>

        <form action="{{ route('admin.promotions.store') }}" method="POST" class="mt-4 space-y-4">
            @csrf
            <div>
                <label class="block text-xs font-bold text-slate-700 dark:text-slate-300 uppercase mb-1">Promo Code</label>
                <input type="text" name="promo_code" required class="w-full px-3.5 py-2.5 rounded-xl border border-slate-200 dark:border-slate-800 bg-slate-50 dark:bg-slate-800/60 text-slate-900 dark:text-white uppercase font-mono font-bold tracking-wider focus:ring-2 focus:ring-emerald-500 outline-hidden" placeholder="KOVAI50">
            </div>

            <div>
                <label class="block text-xs font-bold text-slate-700 dark:text-slate-300 uppercase mb-1">Campaign Title</label>
                <input type="text" name="title" required class="w-full px-3.5 py-2.5 rounded-xl border border-slate-200 dark:border-slate-800 bg-slate-50 dark:bg-slate-800/60 text-slate-900 dark:text-white focus:ring-2 focus:ring-emerald-500 outline-hidden" placeholder="Special Weekend Discount">
            </div>

            <div>
                <label class="block text-xs font-bold text-slate-700 dark:text-slate-300 uppercase mb-1">Description</label>
                <textarea name="description" rows="2" class="w-full px-3.5 py-2.5 rounded-xl border border-slate-200 dark:border-slate-800 bg-slate-50 dark:bg-slate-800/60 text-slate-900 dark:text-white focus:ring-2 focus:ring-emerald-500 outline-hidden" placeholder="Get flat 50% discount on all local taxi bookings across Coimbatore"></textarea>
            </div>

            <div class="grid grid-cols-2 gap-3">
                <div>
                    <label class="block text-xs font-bold text-slate-700 dark:text-slate-300 uppercase mb-1">Discount %</label>
                    <input type="number" step="0.01" min="1" max="100" name="discount_percent" required class="w-full px-3.5 py-2.5 rounded-xl border border-slate-200 dark:border-slate-800 bg-slate-50 dark:bg-slate-800/60 text-slate-900 dark:text-white focus:ring-2 focus:ring-emerald-500 outline-hidden" placeholder="20">
                </div>
                <div>
                    <label class="block text-xs font-bold text-slate-700 dark:text-slate-300 uppercase mb-1">Max Cap (₹)</label>
                    <input type="number" step="0.01" min="0" name="max_discount" required class="w-full px-3.5 py-2.5 rounded-xl border border-slate-200 dark:border-slate-800 bg-slate-50 dark:bg-slate-800/60 text-slate-900 dark:text-white focus:ring-2 focus:ring-emerald-500 outline-hidden" placeholder="100">
                </div>
            </div>

            <div class="grid grid-cols-2 gap-3">
                <div>
                    <label class="block text-xs font-bold text-slate-700 dark:text-slate-300 uppercase mb-1">Target App</label>
                    <select name="applicable_app" required class="w-full px-3.5 py-2.5 rounded-xl border border-slate-200 dark:border-slate-800 bg-slate-50 dark:bg-slate-800/60 text-slate-900 dark:text-white focus:ring-2 focus:ring-emerald-500 outline-hidden">
                        <option value="user_app">Namma Taxi (User App)</option>
                        <option value="driver_app">Namma Driver (Driver App)</option>
                        <option value="both">Both Apps</option>
                    </select>
                </div>
                <div>
                    <label class="block text-xs font-bold text-slate-700 dark:text-slate-300 uppercase mb-1">Valid Until</label>
                    <input type="date" name="valid_until" class="w-full px-3.5 py-2.5 rounded-xl border border-slate-200 dark:border-slate-800 bg-slate-50 dark:bg-slate-800/60 text-slate-900 dark:text-white focus:ring-2 focus:ring-emerald-500 outline-hidden">
                </div>
            </div>

            <div class="flex items-center gap-2 pt-2">
                <input type="checkbox" id="is_active" name="is_active" value="1" checked class="w-4 h-4 rounded text-emerald-600 focus:ring-emerald-500 border-slate-300 dark:border-slate-700 dark:bg-slate-800">
                <label for="is_active" class="text-sm font-semibold text-slate-700 dark:text-slate-300">Activate promotion immediately</label>
            </div>

            <div class="pt-4 border-t border-slate-100 dark:border-slate-800 flex justify-end gap-3">
                <button type="button" onclick="closeAddPromoModal()" class="px-4 py-2 text-sm font-semibold text-slate-600 dark:text-slate-400 hover:bg-slate-100 dark:hover:bg-slate-800 rounded-xl transition">Cancel</button>
                <button type="submit" class="px-5 py-2 text-sm font-semibold text-white bg-emerald-600 hover:bg-emerald-700 rounded-xl shadow-sm transition">Create Promo</button>
            </div>
        </form>
    </div>
</div>

<!-- Edit Promotion Modal -->
<div id="editPromoModal" class="fixed inset-0 z-50 hidden bg-slate-900/60 backdrop-blur-xs flex items-center justify-center p-4 overflow-y-auto">
    <div class="bg-white dark:bg-slate-900 rounded-2xl max-w-lg w-full p-6 border border-slate-200 dark:border-slate-800 shadow-xl my-8">
        <div class="flex items-center justify-between pb-4 border-b border-slate-100 dark:border-slate-800">
            <h3 class="text-lg font-bold text-slate-900 dark:text-white flex items-center gap-2">
                <i class="fa-solid fa-pen-to-square text-emerald-600"></i>
                Edit Promotion Campaign
            </h3>
            <button onclick="closeEditPromoModal()" class="text-slate-400 hover:text-slate-600 dark:hover:white">
                <i class="fa-solid fa-xmark text-lg"></i>
            </button>
        </div>

        <form id="editPromoForm" method="POST" class="mt-4 space-y-4">
            @csrf
            <div>
                <label class="block text-xs font-bold text-slate-700 dark:text-slate-300 uppercase mb-1">Promo Code</label>
                <input type="text" id="edit_promo_code" name="promo_code" required class="w-full px-3.5 py-2.5 rounded-xl border border-slate-200 dark:border-slate-800 bg-slate-50 dark:bg-slate-800/60 text-slate-900 dark:text-white uppercase font-mono font-bold tracking-wider focus:ring-2 focus:ring-emerald-500 outline-hidden">
            </div>

            <div>
                <label class="block text-xs font-bold text-slate-700 dark:text-slate-300 uppercase mb-1">Campaign Title</label>
                <input type="text" id="edit_title" name="title" required class="w-full px-3.5 py-2.5 rounded-xl border border-slate-200 dark:border-slate-800 bg-slate-50 dark:bg-slate-800/60 text-slate-900 dark:text-white focus:ring-2 focus:ring-emerald-500 outline-hidden">
            </div>

            <div>
                <label class="block text-xs font-bold text-slate-700 dark:text-slate-300 uppercase mb-1">Description</label>
                <textarea id="edit_description" name="description" rows="2" class="w-full px-3.5 py-2.5 rounded-xl border border-slate-200 dark:border-slate-800 bg-slate-50 dark:bg-slate-800/60 text-slate-900 dark:text-white focus:ring-2 focus:ring-emerald-500 outline-hidden"></textarea>
            </div>

            <div class="grid grid-cols-2 gap-3">
                <div>
                    <label class="block text-xs font-bold text-slate-700 dark:text-slate-300 uppercase mb-1">Discount %</label>
                    <input type="number" step="0.01" min="1" max="100" id="edit_discount_percent" name="discount_percent" required class="w-full px-3.5 py-2.5 rounded-xl border border-slate-200 dark:border-slate-800 bg-slate-50 dark:bg-slate-800/60 text-slate-900 dark:text-white focus:ring-2 focus:ring-emerald-500 outline-hidden">
                </div>
                <div>
                    <label class="block text-xs font-bold text-slate-700 dark:text-slate-300 uppercase mb-1">Max Cap (₹)</label>
                    <input type="number" step="0.01" min="0" id="edit_max_discount" name="max_discount" required class="w-full px-3.5 py-2.5 rounded-xl border border-slate-200 dark:border-slate-800 bg-slate-50 dark:bg-slate-800/60 text-slate-900 dark:text-white focus:ring-2 focus:ring-emerald-500 outline-hidden">
                </div>
            </div>

            <div class="grid grid-cols-2 gap-3">
                <div>
                    <label class="block text-xs font-bold text-slate-700 dark:text-slate-300 uppercase mb-1">Target App</label>
                    <select id="edit_applicable_app" name="applicable_app" required class="w-full px-3.5 py-2.5 rounded-xl border border-slate-200 dark:border-slate-800 bg-slate-50 dark:bg-slate-800/60 text-slate-900 dark:text-white focus:ring-2 focus:ring-emerald-500 outline-hidden">
                        <option value="user_app">Namma Taxi (User App)</option>
                        <option value="driver_app">Namma Driver (Driver App)</option>
                        <option value="both">Both Apps</option>
                    </select>
                </div>
                <div>
                    <label class="block text-xs font-bold text-slate-700 dark:text-slate-300 uppercase mb-1">Valid Until</label>
                    <input type="date" id="edit_valid_until" name="valid_until" class="w-full px-3.5 py-2.5 rounded-xl border border-slate-200 dark:border-slate-800 bg-slate-50 dark:bg-slate-800/60 text-slate-900 dark:text-white focus:ring-2 focus:ring-emerald-500 outline-hidden">
                </div>
            </div>

            <div class="flex items-center gap-2 pt-2">
                <input type="checkbox" id="edit_is_active" name="is_active" value="1" class="w-4 h-4 rounded text-emerald-600 focus:ring-emerald-500 border-slate-300 dark:border-slate-700 dark:bg-slate-800">
                <label for="edit_is_active" class="text-sm font-semibold text-slate-700 dark:text-slate-300">Active status</label>
            </div>

            <div class="pt-4 border-t border-slate-100 dark:border-slate-800 flex justify-end gap-3">
                <button type="button" onclick="closeEditPromoModal()" class="px-4 py-2 text-sm font-semibold text-slate-600 dark:text-slate-400 hover:bg-slate-100 dark:hover:bg-slate-800 rounded-xl transition">Cancel</button>
                <button type="submit" class="px-5 py-2 text-sm font-semibold text-white bg-emerald-600 hover:bg-emerald-700 rounded-xl shadow-sm transition">Save Changes</button>
            </div>
        </form>
    </div>
</div>

<script>
function openAddPromoModal() {
    document.getElementById('addPromoModal').classList.remove('hidden');
}
function closeAddPromoModal() {
    document.getElementById('addPromoModal').classList.add('hidden');
}

function openEditPromoModal(promo) {
    const form = document.getElementById('editPromoForm');
    form.action = `/admin/promotions/${promo.id}/update`;
    document.getElementById('edit_promo_code').value = promo.promo_code || '';
    document.getElementById('edit_title').value = promo.title || '';
    document.getElementById('edit_description').value = promo.description || '';
    document.getElementById('edit_discount_percent').value = promo.discount_percent || '';
    document.getElementById('edit_max_discount').value = promo.max_discount || '';
    document.getElementById('edit_applicable_app').value = promo.applicable_app || 'both';
    document.getElementById('edit_valid_until').value = promo.valid_until ? promo.valid_until.substring(0, 10) : '';
    document.getElementById('edit_is_active').checked = Boolean(promo.is_active);

    document.getElementById('editPromoModal').classList.remove('hidden');
}
function closeEditPromoModal() {
    document.getElementById('editPromoModal').classList.add('hidden');
}
</script>
@endsection
