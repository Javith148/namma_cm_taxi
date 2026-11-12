@extends('admin.layout')

@section('title', 'Pricing & Fares')
@section('page_title', 'Vehicle Tier Fare Settings')

@section('content')
<div class="space-y-5">

    <!-- Header Description -->
    <div class="bg-white p-4 rounded-2xl border border-slate-200/80 shadow-dropx flex flex-col sm:flex-row items-center justify-between gap-3">
        <div>
            <h3 class="font-bold text-sm text-slate-900">Coimbatore Fare Structure</h3>
            <p class="text-[11px] text-slate-400">Manage base rate, per km calculation and minimum fare thresholds</p>
        </div>
        <div class="px-2.5 py-1 rounded-full bg-emerald-50 text-emerald-700 text-xs font-semibold flex items-center gap-1.5 border border-emerald-200">
            <span class="w-1.5 h-1.5 rounded-full bg-emerald-500"></span> Live Synced with Apps
        </div>
    </div>

    <!-- Fare Cards Grid -->
    <div class="grid grid-cols-1 md:grid-cols-2 lg:grid-cols-4 gap-4">
        @foreach($fares as $fare)
            <div class="bg-white rounded-2xl border border-slate-200/80 shadow-dropx p-5 flex flex-col justify-between">
                <div>
                    <!-- Header -->
                    <div class="flex items-center justify-between pb-3 border-b border-slate-100">
                        <div>
                            <h4 class="font-bold text-slate-900 text-sm">{{ $fare->vehicle_category }}</h4>
                            <span class="text-[10px] text-slate-400 font-medium">Coimbatore City</span>
                        </div>
                        <span class="px-2 py-0.5 rounded-full text-[10px] font-semibold {{ $fare->is_active ? 'bg-emerald-50 text-emerald-700 border border-emerald-200' : 'bg-slate-100 text-slate-500' }}">
                            {{ $fare->is_active ? 'Active' : 'Disabled' }}
                        </span>
                    </div>

                    <!-- Form -->
                    <form action="{{ url('/admin/fares/' . $fare->id) }}" method="POST" class="mt-3.5 space-y-3 text-xs">
                        @csrf
                        <div>
                            <label class="block font-medium text-slate-600 mb-1">Base Fare (₹)</label>
                            <input type="number" step="0.5" name="base_fare" value="{{ $fare->base_fare }}" required class="w-full p-2 rounded-lg border border-slate-200 font-semibold text-slate-800 focus:outline-none focus:ring-1 focus:ring-amber-500">
                        </div>

                        <div>
                            <label class="block font-medium text-slate-600 mb-1">Per Kilometer Rate (₹/km)</label>
                            <input type="number" step="0.5" name="per_km_rate" value="{{ $fare->per_km_rate }}" required class="w-full p-2 rounded-lg border border-slate-200 font-semibold text-slate-800 focus:outline-none focus:ring-1 focus:ring-amber-500">
                        </div>

                        <div>
                            <label class="block font-medium text-slate-600 mb-1">Minimum Trip Fare (₹)</label>
                            <input type="number" step="0.5" name="min_fare" value="{{ $fare->min_fare }}" required class="w-full p-2 rounded-lg border border-slate-200 font-semibold text-slate-800 focus:outline-none focus:ring-1 focus:ring-amber-500">
                        </div>

                        <div>
                            <label class="block font-medium text-slate-600 mb-1">Service Description</label>
                            <textarea name="description" rows="2" class="w-full p-2 rounded-lg border border-slate-200 text-slate-600 focus:outline-none focus:ring-1 focus:ring-amber-500 text-[11px]">{{ $fare->description }}</textarea>
                        </div>

                        <div class="flex items-center gap-2 pt-1">
                            <input type="checkbox" name="is_active" id="active_{{ $fare->id }}" value="1" {{ $fare->is_active ? 'checked' : '' }} class="rounded text-amber-500 focus:ring-amber-500">
                            <label for="active_{{ $fare->id }}" class="text-[11px] text-slate-600 font-medium cursor-pointer">Active in User App</label>
                        </div>

                        <button type="submit" class="w-full mt-2 py-2 px-3 rounded-lg bg-slate-900 hover:bg-slate-800 text-white font-semibold text-xs shadow-dropx transition-colors">
                            Update Rates
                        </button>
                    </form>
                </div>
            </div>
        @endforeach
    </div>

</div>
@endsection
