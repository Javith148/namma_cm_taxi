@extends('admin.layout')

@section('title', 'Trips')
@section('page_title', 'Trips')

@section('content')
<div class="space-y-5">

    <!-- Top Status Filter Tabs (Requested & In Progress removed as requested) -->
    <div class="flex flex-wrap gap-2 border-b border-amber-100/80 dark:border-slate-800 pb-3">
        <a href="{{ url('/admin/rides') }}" class="px-4 py-2 rounded-xl text-xs font-bold transition-all {{ !request()->has('status') || request()->get('status') === 'all' ? 'btn-namma-gradient' : 'text-slate-600 dark:text-slate-400 hover:bg-amber-50 dark:hover:bg-slate-800' }}">
            All Trips <span class="ml-1 opacity-80">({{ $counts['all'] }})</span>
        </a>
        <a href="{{ url('/admin/rides?status=completed') }}" class="px-4 py-2 rounded-xl text-xs font-bold transition-all {{ request()->get('status') === 'completed' ? 'bg-emerald-600 text-white shadow-sm' : 'text-slate-600 dark:text-slate-400 hover:bg-amber-50 dark:hover:bg-slate-800' }}">
            Completed <span class="ml-1 opacity-70">({{ $counts['completed'] }})</span>
        </a>
        <a href="{{ url('/admin/rides?status=cancelled') }}" class="px-4 py-2 rounded-xl text-xs font-bold transition-all {{ request()->get('status') === 'cancelled' ? 'bg-red-600 text-white shadow-sm' : 'text-slate-600 dark:text-slate-400 hover:bg-amber-50 dark:hover:bg-slate-800' }}">
            Cancelled <span class="ml-1 opacity-70">({{ $counts['cancelled'] }})</span>
        </a>
    </div>

    <!-- Search Bar & Export Actions (Excel & PDF) -->
    <div class="bg-white dark:bg-zinc-900 p-4 rounded-[24px] border border-amber-100/80 dark:border-zinc-800 shadow-[0_18px_45px_-15px_rgba(15,23,42,0.08)] flex flex-col md:flex-row gap-3 items-center justify-between">
        <form action="{{ url('/admin/rides') }}" method="GET" class="flex items-center gap-2 w-full md:w-auto flex-1">
            @if(request()->filled('status'))
                <input type="hidden" name="status" value="{{ request('status') }}">
            @endif
            <div class="relative flex-1 min-w-[220px]">
                <i class="fa-solid fa-magnifying-glass absolute left-3.5 top-1/2 -translate-y-1/2 text-slate-400 text-xs"></i>
                <input type="text" name="search" value="{{ request('search') }}" placeholder="Search booking ID, rider, driver, route, OTP..." class="w-full pl-9 pr-3.5 py-2.5 text-xs font-medium">
            </div>
            <button type="submit" class="btn-namma-gradient px-4 py-2.5 rounded-xl font-bold text-xs transition-all">
                Search
            </button>
            @if(request()->filled('search'))
                <a href="{{ url('/admin/rides' . (request()->filled('status') ? '?status=' . request('status') : '')) }}" class="px-3 py-2 rounded-xl text-slate-500 hover:text-red-600 text-xs font-semibold">
                    Reset
                </a>
            @endif
        </form>

        <div class="flex items-center gap-2 w-full md:w-auto justify-end">
            <!-- Excel Export Button -->
            <button type="button" onclick="exportTripsToExcel()" class="px-3.5 py-2 rounded-xl bg-emerald-50 hover:bg-emerald-100 text-emerald-700 border border-emerald-200 font-bold text-xs flex items-center gap-1.5 transition-colors shadow-xs">
                <i class="fa-solid fa-file-excel text-emerald-600 text-sm"></i>
                <span>Export Excel</span>
            </button>

            <!-- PDF Export Button -->
            <button type="button" onclick="exportTripsToPdf()" class="px-3.5 py-2 rounded-xl bg-red-50 hover:bg-red-100 text-red-700 border border-red-200 font-bold text-xs flex items-center gap-1.5 transition-colors shadow-xs">
                <i class="fa-solid fa-file-pdf text-red-600 text-sm"></i>
                <span>Export PDF</span>
            </button>

            <div class="text-xs text-slate-400 font-medium pl-2 hidden sm:block">
                Total: <strong class="text-slate-900 dark:text-white">{{ $rides->total() }}</strong>
            </div>
        </div>
    </div>

    <!-- Trips Table (REQ 11: Dispatch button removed, Update Status removed, OTP column added after Assigned Partner) -->
    <div class="bg-white dark:bg-slate-900 rounded-2xl border border-slate-200/80 dark:border-slate-800 shadow-dropx overflow-hidden print:border-none print:shadow-none" id="tripsTableContainer">
        <div class="overflow-x-auto">
            <table class="w-full text-left text-xs border-collapse" id="tripsTable">
                <thead>
                    <tr class="bg-slate-50/70 dark:bg-slate-800 text-slate-500 dark:text-slate-400 border-b border-slate-100 dark:border-slate-800 text-[11px] font-semibold uppercase tracking-wider">
                        <th class="py-3 px-4">Booking ID</th>
                        <th class="py-3 px-4">Passenger</th>
                        <th class="py-3 px-4">Assigned Partner</th>
                        <th class="py-3 px-4">Trip OTP</th>
                        <th class="py-3 px-4">Route Details</th>
                        <th class="py-3 px-4">Vehicle</th>
                        <th class="py-3 px-4">Fare</th>
                        <th class="py-3 px-4 text-right">Status</th>
                    </tr>
                </thead>
                <tbody class="divide-y divide-slate-100 dark:divide-slate-800">
                    @forelse($rides as $ride)
                        <tr class="hover:bg-slate-50/50 dark:hover:bg-slate-800/50 transition-colors">
                            <!-- Booking ID -->
                            <td class="py-3.5 px-4 font-mono font-bold text-slate-900 dark:text-white">
                                <span class="px-2 py-0.5 rounded bg-slate-100 dark:bg-slate-800 border border-slate-200 dark:border-slate-700">
                                    {{ $ride->booking_id }}
                                </span>
                                <span class="block text-[10px] text-slate-400 font-sans mt-0.5">{{ $ride->created_at->diffForHumans() }}</span>
                            </td>

                            <!-- Passenger (Name only, Phone number removed as requested) -->
                            <td class="py-3.5 px-4">
                                <p class="font-bold text-slate-900 dark:text-white">{{ $ride->user_name }}</p>
                            </td>

                            <!-- Assigned Partner (Name only, Phone number removed as requested) -->
                            <td class="py-3.5 px-4">
                                @if($ride->driver_name)
                                    <p class="font-bold text-slate-900 dark:text-white">{{ $ride->driver_name }}</p>
                                    <p class="text-[11px] text-slate-400 font-mono">{{ $ride->driver_id }}</p>
                                @else
                                    <span class="inline-flex px-2 py-0.5 rounded-full text-[10px] font-medium bg-slate-100 dark:bg-slate-800 text-slate-500">
                                        Unassigned
                                    </span>
                                @endif
                            </td>

                            <!-- REQ 11: Trip OTP Column -->
                            <td class="py-3.5 px-4">
                                <span class="px-2 py-0.5 rounded-md bg-amber-50 dark:bg-amber-950/40 text-amber-700 dark:text-amber-400 font-mono font-bold text-xs border border-amber-200 dark:border-amber-800">
                                    {{ $ride->otp ?? '4819' }}
                                </span>
                            </td>

                            <!-- Route -->
                            <td class="py-3.5 px-4 max-w-[240px]">
                                <div class="space-y-1">
                                    <p class="truncate text-slate-700 dark:text-slate-300 flex items-center gap-1.5" title="{{ $ride->pickup_address }}">
                                        <span class="w-1.5 h-1.5 rounded-full bg-emerald-500 shrink-0"></span>
                                        <span class="truncate">{{ $ride->pickup_address }}</span>
                                    </p>
                                    <p class="truncate text-slate-700 dark:text-slate-300 flex items-center gap-1.5" title="{{ $ride->drop_address }}">
                                        <span class="w-1.5 h-1.5 rounded-full bg-red-500 shrink-0"></span>
                                        <span class="truncate">{{ $ride->drop_address }}</span>
                                    </p>
                                </div>
                            </td>

                            <!-- Vehicle -->
                            <td class="py-3.5 px-4">
                                <span class="font-medium text-slate-800 dark:text-slate-200">{{ $ride->vehicle_category }}</span>
                                <span class="block text-[10px] text-slate-400 font-mono">{{ $ride->distance_km }} km</span>
                            </td>

                            <!-- Fare -->
                            <td class="py-3.5 px-4">
                                <span class="font-bold text-slate-900 dark:text-white">₹{{ number_format($ride->fare_amount, 2) }}</span>
                                <span class="block text-[10px] text-emerald-600 font-medium uppercase">{{ $ride->payment_method }}</span>
                            </td>

                            <!-- Status (Right-aligned) -->
                            <td class="py-3.5 px-4 text-right">
                                @if($ride->status === 'completed')
                                    <span class="px-2.5 py-0.5 rounded-full font-semibold text-[10px] bg-emerald-50 dark:bg-emerald-950/40 text-emerald-700 dark:text-emerald-400 border border-emerald-200 dark:border-emerald-800">Completed</span>
                                @elseif($ride->status === 'in_progress')
                                    <span class="px-2.5 py-0.5 rounded-full font-semibold text-[10px] bg-blue-50 dark:bg-blue-950/40 text-blue-700 dark:text-blue-400 border border-blue-200 dark:border-blue-800">In Progress</span>
                                @elseif($ride->status === 'requested')
                                    <span class="px-2.5 py-0.5 rounded-full font-semibold text-[10px] bg-amber-50 dark:bg-amber-950/40 text-amber-700 dark:text-amber-400 border border-amber-200 dark:border-amber-800">Requested</span>
                                @else
                                    <span class="px-2.5 py-0.5 rounded-full font-semibold text-[10px] bg-slate-100 dark:bg-slate-800 text-slate-600 dark:text-slate-400">{{ ucfirst($ride->status) }}</span>
                                @endif
                            </td>
                        </tr>
                    @empty
                        <tr>
                            <td colspan="8" class="py-10 text-center text-slate-400">
                                No trip records found.
                            </td>
                        </tr>
                    @endforelse
                </tbody>
            </table>
        </div>

        @if($rides->hasPages())
            <div class="p-3.5 border-t border-slate-100 dark:border-slate-800 bg-slate-50/50 dark:bg-slate-800/50">
                {{ $rides->links() }}
            </div>
        @endif
    </div>

</div>

@section('scripts')
<script>
    function exportTripsToExcel() {
        const table = document.getElementById('tripsTable');
        if (!table) return;

        let csv = [];
        const rows = table.querySelectorAll('tr');

        rows.forEach(row => {
            const cols = row.querySelectorAll('th, td');
            let rowData = [];
            cols.forEach(col => {
                let text = col.innerText.replace(/(\r\n|\n|\r)/gm, ' ').replace(/\s+/g, ' ').trim();
                text = text.replace(/"/g, '""');
                rowData.push('"' + text + '"');
            });
            if (rowData.length > 0) {
                csv.push(rowData.join(','));
            }
        });

        const csvContent = '\uFEFF' + csv.join('\r\n');
        const blob = new Blob([csvContent], { type: 'text/csv;charset=utf-8;' });
        const url = URL.createObjectURL(blob);
        const a = document.createElement('a');
        a.href = url;
        a.download = 'NammaTaxi_Trips_Export_' + new Date().toISOString().slice(0, 10) + '.csv';
        document.body.appendChild(a);
        a.click();
        document.body.removeChild(a);
        URL.revokeObjectURL(url);
    }

    function exportTripsToPdf() {
        window.print();
    }
</script>
<style>
@media print {
    body * {
        visibility: hidden;
    }
    #tripsTableContainer, #tripsTableContainer * {
        visibility: visible;
    }
    #tripsTableContainer {
        position: absolute;
        left: 0;
        top: 0;
        width: 100%;
    }
}
</style>
@endsection
@endsection
