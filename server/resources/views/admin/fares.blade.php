@extends('admin.layout')

@section('title', 'Pricing & Fares - Namma Admin')
@section('page_title', 'Vehicle Tier Fare Settings')

@section('content')
<div class="space-y-6">

    <!-- Header Description -->
    <div class="bg-white dark:bg-slate-900 p-4 rounded-2xl border border-slate-200/80 dark:border-slate-800 shadow-dropx flex flex-col sm:flex-row items-center justify-between gap-3">
        <div>
            <h3 class="font-bold text-sm text-slate-900 dark:text-white">Live App Fare & Pricing Structure</h3>
            <p class="text-[11px] text-slate-500 dark:text-slate-400">Manage base rate, per km rate, and minimum trip fares. Stored directly in MySQL and synced with both User & Driver apps.</p>
        </div>
        <div class="px-3 py-1 rounded-full bg-emerald-50 dark:bg-emerald-950/50 text-emerald-700 dark:text-emerald-400 text-xs font-semibold flex items-center gap-1.5 border border-emerald-200 dark:border-emerald-800">
            <span class="w-2 h-2 rounded-full bg-emerald-500 animate-pulse"></span> Live Synced with Apps
        </div>
    </div>

    @if(session('success'))
        <div class="p-4 bg-emerald-50 dark:bg-emerald-950/40 border border-emerald-200 dark:border-emerald-800 rounded-2xl flex items-center gap-3 text-emerald-800 dark:text-emerald-300 text-xs font-semibold shadow-xs">
            <i class="fa-solid fa-circle-check text-base text-emerald-600"></i>
            <span>{{ session('success') }}</span>
        </div>
    @endif

    @if(session('error'))
        <div class="p-4 bg-red-50 dark:bg-red-950/40 border border-red-200 dark:border-red-800 rounded-2xl flex items-center gap-3 text-red-700 dark:text-red-300 text-xs font-semibold shadow-xs">
            <i class="fa-solid fa-triangle-exclamation text-base text-red-600"></i>
            <span>{{ session('error') }}</span>
        </div>
    @endif

    @php
        $canEdit = $currentAdmin ? $currentAdmin->canAction('fares') : true;
    @endphp

    <!-- Vehicle Tier Fares -->
    <div class="space-y-3">
        <div class="flex items-center justify-between">
            <div class="flex items-center gap-2">
                <div class="w-7 h-7 rounded-lg bg-amber-500 text-slate-950 flex items-center justify-center text-xs font-black">
                    <i class="fa-solid fa-taxi"></i>
                </div>
                <h4 class="font-extrabold text-sm text-slate-900 dark:text-white">Vehicle Tier Fares</h4>
            </div>
            <span class="text-xs text-slate-400 font-semibold">{{ $fares->count() }} Tiers</span>
        </div>

        <div class="grid grid-cols-1 md:grid-cols-2 lg:grid-cols-4 gap-4">
            @foreach($fares as $fare)
                <div class="bg-white dark:bg-slate-900 rounded-2xl border border-slate-200/80 dark:border-slate-800 shadow-dropx p-5 flex flex-col justify-between">
                    <div>
                        <!-- Header -->
                        <div class="flex items-center justify-between pb-3 border-b border-slate-100 dark:border-slate-800">
                            <div>
                                <h4 class="font-bold text-slate-900 dark:text-white text-sm">{{ $fare->vehicle_category }}</h4>
                                <span class="text-[10px] text-slate-400 font-medium">Standard Tier</span>
                            </div>
                            <span class="px-2 py-0.5 rounded-full text-[10px] font-semibold {{ $fare->is_active ? 'bg-emerald-50 text-emerald-700 border border-emerald-200 dark:bg-emerald-950/40 dark:text-emerald-400' : 'bg-slate-100 text-slate-500' }}">
                                {{ $fare->is_active ? 'Active' : 'Disabled' }}
                            </span>
                        </div>

                        <!-- Form -->
                        <form action="{{ url('/admin/fares/' . $fare->id) }}" method="POST" class="mt-3.5 space-y-3 text-xs">
                            @csrf
                            <div>
                                <label class="block font-medium text-slate-600 dark:text-slate-300 mb-1">Base Fare (₹)</label>
                                <input type="number" step="0.5" name="base_fare" value="{{ $fare->base_fare }}" required {{ !$canEdit ? 'disabled' : '' }} class="w-full p-2 rounded-lg border border-slate-200 dark:border-slate-700 dark:bg-slate-800 dark:text-white font-semibold text-slate-800 focus:outline-none focus:ring-1 focus:ring-amber-500">
                            </div>

                            <div>
                                <label class="block font-medium text-slate-600 dark:text-slate-300 mb-1">Per Km Rate (₹/km)</label>
                                <input type="number" step="0.5" name="per_km_rate" value="{{ $fare->per_km_rate }}" required {{ !$canEdit ? 'disabled' : '' }} class="w-full p-2 rounded-lg border border-slate-200 dark:border-slate-700 dark:bg-slate-800 dark:text-white font-semibold text-slate-800 focus:outline-none focus:ring-1 focus:ring-amber-500">
                            </div>

                            <div>
                                <label class="block font-medium text-slate-600 dark:text-slate-300 mb-1">Minimum Trip Fare (₹)</label>
                                <input type="number" step="0.5" name="min_fare" value="{{ $fare->min_fare }}" required {{ !$canEdit ? 'disabled' : '' }} class="w-full p-2 rounded-lg border border-slate-200 dark:border-slate-700 dark:bg-slate-800 dark:text-white font-semibold text-slate-800 focus:outline-none focus:ring-1 focus:ring-amber-500">
                            </div>

                            <div>
                                <label class="block font-medium text-slate-600 dark:text-slate-300 mb-1">Service Description</label>
                                <textarea name="description" rows="2" {{ !$canEdit ? 'disabled' : '' }} class="w-full p-2 rounded-lg border border-slate-200 dark:border-slate-700 dark:bg-slate-800 dark:text-white text-slate-600 focus:outline-none focus:ring-1 focus:ring-amber-500 text-[11px]">{{ $fare->description }}</textarea>
                            </div>

                            <div class="flex items-center gap-2 pt-1">
                                <input type="checkbox" name="is_active" id="active_{{ $fare->id }}" value="1" {{ $fare->is_active ? 'checked' : '' }} {{ !$canEdit ? 'disabled' : '' }} class="rounded text-amber-500 focus:ring-amber-500">
                                <label for="active_{{ $fare->id }}" class="text-[11px] text-slate-600 dark:text-slate-300 font-medium cursor-pointer">Active in User App</label>
                            </div>

                            @if($canEdit)
                                <button type="submit" class="w-full mt-2 py-2 px-3 rounded-lg bg-slate-900 hover:bg-slate-800 dark:bg-amber-500 dark:hover:bg-amber-600 text-white dark:text-slate-950 font-bold text-xs shadow-dropx transition-colors">
                                    Update Tier Rates
                                </button>
                            @else
                                <div class="w-full mt-2 py-2 px-3 rounded-lg bg-slate-100 dark:bg-slate-800 text-slate-400 text-center text-xs font-semibold">
                                    <i class="fa-solid fa-lock text-[10px] mr-1"></i> View Only Permission
                                </div>
                            @endif
                        </form>
                    </div>
                </div>
            @endforeach
        </div>
    </div>

</div>
@endsection
