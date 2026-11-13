@extends('admin.layout')

@section('title', 'Payments & Reports')
@section('page_title', 'Payments Ledger')

@section('content')
<div class="space-y-5">

    <!-- Header & Export Actions (Excel + PDF) -->
    <div class="bg-white dark:bg-zinc-900 p-5 rounded-[24px] border border-amber-100/80 dark:border-zinc-800 shadow-[0_18px_45px_-15px_rgba(15,23,42,0.08)] flex flex-col sm:flex-row sm:items-center justify-between gap-4">
        <div>
            <div class="flex items-center gap-2.5">
                <span class="w-10 h-[3px] rounded-full bg-gradient-to-r from-amber-400 to-red-600 inline-block"></span>
                <span class="text-[11px] font-bold uppercase tracking-wider text-red-600">Financial Transactions</span>
            </div>
            <h2 class="text-lg font-extrabold text-slate-900 dark:text-white mt-1">Payments & Revenue Reports</h2>
            <p class="text-xs text-slate-500 dark:text-zinc-400">Trip fare collections and driver KYC fee transactions from database</p>
        </div>

        <div class="flex flex-wrap items-center gap-2.5">
            <a href="{{ url('/admin/payments/export-excel?' . http_build_query(request()->query())) }}"
               class="inline-flex items-center gap-2 px-4 py-2.5 rounded-xl bg-emerald-600 hover:bg-emerald-700 text-white font-bold text-xs shadow-sm transition-all">
                <i class="fa-solid fa-file-excel text-sm"></i>
                <span>Download Excel</span>
            </a>

            <button type="button" onclick="downloadPaymentsPDF()"
                    class="btn-namma-gradient inline-flex items-center gap-2 px-4 py-2.5 rounded-xl font-bold text-xs transition-all">
                <i class="fa-solid fa-file-pdf text-sm"></i>
                <span>Download PDF</span>
            </button>
        </div>
    </div>

    <!-- Summary KPI Cards -->
    <div class="grid grid-cols-1 sm:grid-cols-2 lg:grid-cols-4 gap-4">
        <div class="bg-white dark:bg-zinc-900 p-5 rounded-[24px] border border-amber-100/80 dark:border-zinc-800 flex items-center justify-between">
            <div>
                <p class="text-xs font-semibold text-slate-500">Total Collected</p>
                <h3 class="text-2xl font-extrabold text-slate-900 dark:text-white mt-1">₹{{ number_format($summary['total_amount'], 2) }}</h3>
            </div>
            <div class="w-11 h-11 rounded-2xl bg-gradient-to-br from-amber-400 to-red-600 text-white flex items-center justify-center text-base shadow-sm">
                <i class="fa-solid fa-indian-rupee-sign"></i>
            </div>
        </div>

        <div class="bg-white dark:bg-zinc-900 p-5 rounded-[24px] border border-amber-100/80 dark:border-zinc-800 flex items-center justify-between">
            <div>
                <p class="text-xs font-semibold text-slate-500">Trip Fares</p>
                <h3 class="text-2xl font-extrabold text-slate-900 dark:text-white mt-1">₹{{ number_format($summary['ride_amount'], 2) }}</h3>
            </div>
            <div class="w-11 h-11 rounded-2xl bg-amber-50 dark:bg-amber-950/40 text-amber-600 flex items-center justify-center text-base">
                <i class="fa-solid fa-taxi"></i>
            </div>
        </div>

        <div class="bg-white dark:bg-zinc-900 p-5 rounded-[24px] border border-amber-100/80 dark:border-zinc-800 flex items-center justify-between">
            <div>
                <p class="text-xs font-semibold text-slate-500">Driver KYC Fees</p>
                <h3 class="text-2xl font-extrabold text-slate-900 dark:text-white mt-1">₹{{ number_format($summary['onboarding_amount'], 2) }}</h3>
            </div>
            <div class="w-11 h-11 rounded-2xl bg-red-50 dark:bg-red-950/40 text-red-600 flex items-center justify-center text-base">
                <i class="fa-solid fa-id-card"></i>
            </div>
        </div>

        <div class="bg-white dark:bg-zinc-900 p-5 rounded-[24px] border border-amber-100/80 dark:border-zinc-800 flex items-center justify-between">
            <div>
                <p class="text-xs font-semibold text-slate-500">Transactions</p>
                <h3 class="text-2xl font-extrabold text-slate-900 dark:text-white mt-1">{{ $summary['total_count'] }}</h3>
            </div>
            <div class="w-11 h-11 rounded-2xl bg-emerald-50 dark:bg-emerald-950/40 text-emerald-600 flex items-center justify-center text-base">
                <i class="fa-solid fa-receipt"></i>
            </div>
        </div>
    </div>

    <!-- Search & Filters -->
    <div class="bg-white dark:bg-zinc-900 p-4 rounded-[24px] border border-amber-100/80 dark:border-zinc-800 flex flex-col md:flex-row gap-3 items-center justify-between">
        <form action="{{ url('/admin/payments') }}" method="GET" class="flex flex-wrap items-center gap-2.5 w-full flex-1">
            <div class="relative flex-1 min-w-[220px]">
                <i class="fa-solid fa-magnifying-glass absolute left-3.5 top-1/2 -translate-y-1/2 text-slate-400 text-xs"></i>
                <input type="text" name="search" value="{{ request('search') }}" placeholder="Search txn ID, customer, driver, method..." class="w-full pl-9 pr-3.5 py-2.5 text-xs font-medium">
            </div>

            <select name="type" class="py-2.5 px-3 text-xs font-semibold">
                <option value="all" {{ request('type', 'all') === 'all' ? 'selected' : '' }}>All Categories</option>
                <option value="ride" {{ request('type') === 'ride' ? 'selected' : '' }}>Trip Fares</option>
                <option value="onboarding" {{ request('type') === 'onboarding' ? 'selected' : '' }}>Driver KYC Fees</option>
            </select>

            <select name="status" class="py-2.5 px-3 text-xs font-semibold">
                <option value="all" {{ request('status', 'all') === 'all' ? 'selected' : '' }}>All Status</option>
                <option value="completed" {{ request('status') === 'completed' ? 'selected' : '' }}>Completed</option>
                <option value="pending" {{ request('status') === 'pending' ? 'selected' : '' }}>Pending</option>
            </select>

            <button type="submit" class="btn-namma-gradient px-4 py-2.5 rounded-xl font-bold text-xs">
                Search
            </button>

            @if(request()->filled('search') || request()->filled('type') || request()->filled('status'))
                <a href="{{ url('/admin/payments') }}" class="px-3 py-2 text-xs font-semibold text-slate-500 hover:text-red-600">
                    Reset
                </a>
            @endif
        </form>
    </div>

    <!-- Payments Table -->
    <div class="bg-white dark:bg-zinc-900 rounded-[24px] border border-amber-100/80 dark:border-zinc-800 overflow-hidden">
        <div class="overflow-x-auto">
            <table id="paymentsTable" class="w-full text-left text-xs border-collapse">
                <thead>
                    <tr class="bg-slate-50/70 dark:bg-zinc-900 text-slate-500 border-b border-amber-100/70 dark:border-zinc-800 text-[11px] font-semibold uppercase tracking-wider">
                        <th class="py-3.5 px-4">Txn / Ref ID</th>
                        <th class="py-3.5 px-4">Category</th>
                        <th class="py-3.5 px-4">Payer</th>
                        <th class="py-3.5 px-4">Details</th>
                        <th class="py-3.5 px-4">Method</th>
                        <th class="py-3.5 px-4">Amount</th>
                        <th class="py-3.5 px-4">Status</th>
                        <th class="py-3.5 px-4">Date</th>
                    </tr>
                </thead>
                <tbody class="divide-y divide-amber-100/50 dark:divide-zinc-800">
                    @forelse($payments as $pay)
                        <tr class="hover:bg-amber-50/30 dark:hover:bg-zinc-800/60 transition-colors">
                            <td class="py-3.5 px-4 font-mono font-bold text-slate-900 dark:text-white whitespace-nowrap">
                                {{ $pay['txn_id'] }}
                            </td>
                            <td class="py-3.5 px-4 whitespace-nowrap">
                                <span class="px-2.5 py-0.5 rounded-full text-[10px] font-bold {{ $pay['type'] === 'ride' ? 'bg-amber-50 text-amber-700 border border-amber-200' : 'bg-red-50 text-red-700 border border-red-200' }}">
                                    {{ $pay['type_label'] }}
                                </span>
                            </td>
                            <td class="py-3.5 px-4">
                                <p class="font-bold text-slate-900 dark:text-white">{{ $pay['payer_name'] }}</p>
                                <p class="text-[10px] text-slate-400 font-mono">{{ $pay['payer_phone'] }}</p>
                            </td>
                            <td class="py-3.5 px-4 max-w-[240px]">
                                <p class="text-slate-700 dark:text-zinc-300 truncate" title="{{ $pay['route_or_note'] }}">{{ $pay['route_or_note'] ?: '-' }}</p>
                                <p class="text-[10px] text-slate-400">{{ $pay['vehicle'] }} • {{ $pay['partner_name'] }}</p>
                            </td>
                            <td class="py-3.5 px-4 font-medium text-slate-700 dark:text-zinc-300">
                                {{ $pay['payment_method'] }}
                            </td>
                            <td class="py-3.5 px-4 font-extrabold text-slate-900 dark:text-white whitespace-nowrap">
                                ₹{{ number_format($pay['amount'], 2) }}
                            </td>
                            <td class="py-3.5 px-4">
                                @if($pay['status'] === 'completed')
                                    <span class="px-2.5 py-0.5 rounded-full text-[10px] font-bold bg-emerald-50 text-emerald-700 border border-emerald-200">Completed</span>
                                @else
                                    <span class="px-2.5 py-0.5 rounded-full text-[10px] font-bold bg-amber-50 text-amber-700 border border-amber-200">{{ ucfirst($pay['status']) }}</span>
                                @endif
                            </td>
                            <td class="py-3.5 px-4 text-[11px] text-slate-400 whitespace-nowrap">
                                {{ $pay['date'] ? \Carbon\Carbon::parse($pay['date'])->format('d M Y, h:i A') : '-' }}
                            </td>
                        </tr>
                    @empty
                        <tr>
                            <td colspan="8" class="py-10 text-center text-slate-400">
                                No payment records found matching your search criteria.
                            </td>
                        </tr>
                    @endforelse
                </tbody>
            </table>
        </div>
    </div>

</div>
@endsection

@section('scripts')
<script src="https://cdnjs.cloudflare.com/ajax/libs/jspdf/2.5.1/jspdf.umd.min.js"></script>
<script src="https://cdnjs.cloudflare.com/ajax/libs/jspdf-autotable/3.8.2/jspdf.plugin.autotable.min.js"></script>
<script>
    const paymentsExportData = @json($payments->values());

    function downloadPaymentsPDF() {
        const { jsPDF } = window.jspdf;
        const doc = new jsPDF('l', 'pt', 'a4');

        doc.setFontSize(16);
        doc.setTextColor(220, 38, 38);
        doc.text('NAMMA CM TAXI - PAYMENTS LEDGER REPORT', 40, 42);

        doc.setFontSize(9);
        doc.setTextColor(100, 116, 139);
        doc.text('Generated on: ' + new Date().toLocaleString() + '   |   Total Entries: ' + paymentsExportData.length, 40, 60);

        const rows = paymentsExportData.map(r => [
            r.txn_id || '-',
            r.type_label || '-',
            (r.payer_name || '-') + ' (' + (r.payer_phone || '-') + ')',
            r.vehicle || '-',
            r.payment_method || '-',
            'INR ' + Number(r.amount || 0).toFixed(2),
            (r.status || '-').toUpperCase(),
            r.date ? new Date(r.date).toLocaleString() : '-'
        ]);

        doc.autoTable({
            startY: 75,
            head: [['Txn ID', 'Category', 'Payer', 'Vehicle', 'Method', 'Amount', 'Status', 'Date']],
            body: rows,
            styles: { fontSize: 8, cellPadding: 5 },
            headStyles: { fillColor: [220, 38, 38], textColor: 255, fontStyle: 'bold' },
            alternateRowStyles: { fillColor: [255, 251, 235] }
        });

        doc.save('namma_taxi_payments_' + new Date().toISOString().slice(0, 10) + '.pdf');
    }
</script>
@endsection
