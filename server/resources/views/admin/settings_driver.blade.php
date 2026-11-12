@extends('admin.layout')

@section('title', 'Namma Driver Settings - DropX Admin')

@section('content')
<div class="space-y-6 max-w-5xl">
    <!-- Top Header -->
    <div class="flex flex-col sm:flex-row sm:items-center justify-between gap-4">
        <div>
            <div class="inline-flex items-center gap-2 px-2.5 py-1 rounded-md bg-amber-50 dark:bg-amber-950/40 text-amber-700 dark:text-amber-300 border border-amber-200 dark:border-amber-800 text-xs font-semibold mb-2">
                <i class="fa-solid fa-id-card"></i> Driver Partner Configuration
            </div>
            <h1 class="text-2xl font-black text-slate-900 dark:text-white tracking-tight">Namma Driver Settings</h1>
            <p class="text-sm text-slate-500 dark:text-slate-400 mt-0.5">Configure driver commission rates, broadcast search radius, KYC document checks, and payout rules</p>
        </div>
        <div class="flex items-center gap-2.5">
            <button type="button" onclick="simulateSaveDriverSettings()" class="inline-flex items-center gap-2 px-5 py-2.5 bg-amber-600 hover:bg-amber-700 active:bg-amber-800 text-white font-semibold text-sm rounded-xl shadow-sm transition">
                <i class="fa-solid fa-floppy-disk text-xs"></i>
                <span>Save All Changes</span>
            </button>
        </div>
    </div>

    <!-- Alert Banner -->
    <div id="saveToastDriver" class="hidden p-4 rounded-xl bg-emerald-50 dark:bg-emerald-950/40 border border-emerald-200 dark:border-emerald-800 text-emerald-800 dark:text-emerald-300 text-sm flex items-center gap-3">
        <i class="fa-solid fa-circle-check text-emerald-600 dark:text-emerald-400 text-lg"></i>
        <span>Namma Driver configuration parameters saved successfully.</span>
    </div>

    <!-- Setting Sections -->
    <div class="grid grid-cols-1 gap-6">

        <!-- 1. Commission & Settlement -->
        <div class="bg-white dark:bg-slate-900 border border-slate-200/80 dark:border-slate-800 rounded-2xl p-6 shadow-xs space-y-5">
            <div class="flex items-center gap-3 pb-4 border-b border-slate-100 dark:border-slate-800">
                <div class="w-10 h-10 rounded-xl bg-emerald-50 dark:bg-emerald-950/50 text-emerald-600 dark:text-emerald-400 flex items-center justify-center text-lg">
                    <i class="fa-solid fa-percent"></i>
                </div>
                <div>
                    <h2 class="text-base font-bold text-slate-900 dark:text-white">Platform Commission & Payouts</h2>
                    <p class="text-xs text-slate-500 dark:text-slate-400">Set commission rate per trip and bank payout settlement schedules</p>
                </div>
            </div>

            <div class="grid grid-cols-1 md:grid-cols-3 gap-4">
                <div>
                    <label class="block text-xs font-bold text-slate-700 dark:text-slate-300 uppercase mb-1">Platform Commission</label>
                    <div class="relative">
                        <input type="number" step="0.5" min="0" max="30" value="10.0" class="w-full px-3.5 py-2.5 rounded-xl border border-slate-200 dark:border-slate-800 bg-slate-50 dark:bg-slate-800/60 text-slate-900 dark:text-white focus:ring-2 focus:ring-amber-500 outline-hidden font-semibold">
                        <span class="absolute right-3 top-2.5 text-xs text-slate-400 font-bold">%</span>
                    </div>
                    <p class="text-[11px] text-slate-400 mt-1">Percentage deducted from completed ride fare</p>
                </div>

                <div>
                    <label class="block text-xs font-bold text-slate-700 dark:text-slate-300 uppercase mb-1">Payout Settlement Cycle</label>
                    <select class="w-full px-3.5 py-2.5 rounded-xl border border-slate-200 dark:border-slate-800 bg-slate-50 dark:bg-slate-800/60 text-slate-900 dark:text-white focus:ring-2 focus:ring-amber-500 outline-hidden font-semibold">
                        <option value="daily" selected>Daily Midnight Auto-Payout</option>
                        <option value="weekly">Weekly Every Monday</option>
                        <option value="manual">Manual Admin Payout Review</option>
                    </select>
                    <p class="text-[11px] text-slate-400 mt-1">Direct IMPS / NEFT transfer schedule to driver bank account</p>
                </div>

                <div>
                    <label class="block text-xs font-bold text-slate-700 dark:text-slate-300 uppercase mb-1">Instant Cashout Fee</label>
                    <div class="relative">
                        <input type="number" min="0" value="5" class="w-full px-3.5 py-2.5 rounded-xl border border-slate-200 dark:border-slate-800 bg-slate-50 dark:bg-slate-800/60 text-slate-900 dark:text-white focus:ring-2 focus:ring-amber-500 outline-hidden font-semibold">
                        <span class="absolute right-3 top-2.5 text-xs text-slate-400 font-bold">₹</span>
                    </div>
                    <p class="text-[11px] text-slate-400 mt-1">Fee for on-demand immediate bank withdrawal</p>
                </div>
            </div>
        </div>

        <!-- 2. Dispatch Radius & Trip Request Timeout -->
        <div class="bg-white dark:bg-slate-900 border border-slate-200/80 dark:border-slate-800 rounded-2xl p-6 shadow-xs space-y-5">
            <div class="flex items-center gap-3 pb-4 border-b border-slate-100 dark:border-slate-800">
                <div class="w-10 h-10 rounded-xl bg-blue-50 dark:bg-blue-950/50 text-blue-600 dark:text-blue-400 flex items-center justify-center text-lg">
                    <i class="fa-solid fa-satellite-dish"></i>
                </div>
                <div>
                    <h2 class="text-base font-bold text-slate-900 dark:text-white">Dispatch Radius & Response Timeout</h2>
                    <p class="text-xs text-slate-500 dark:text-slate-400">Configure pickup proximity and driver ring timer</p>
                </div>
            </div>

            <div class="grid grid-cols-1 md:grid-cols-3 gap-4">
                <div>
                    <label class="block text-xs font-bold text-slate-700 dark:text-slate-300 uppercase mb-1">Driver Search Radius</label>
                    <div class="relative">
                        <input type="number" step="0.5" min="1" max="25" value="5.0" class="w-full px-3.5 py-2.5 rounded-xl border border-slate-200 dark:border-slate-800 bg-slate-50 dark:bg-slate-800/60 text-slate-900 dark:text-white focus:ring-2 focus:ring-amber-500 outline-hidden font-semibold">
                        <span class="absolute right-3 top-2.5 text-xs text-slate-400 font-bold">KM</span>
                    </div>
                    <p class="text-[11px] text-slate-400 mt-1">Drivers within this radius receive ride requests</p>
                </div>

                <div>
                    <label class="block text-xs font-bold text-slate-700 dark:text-slate-300 uppercase mb-1">Trip Offer Timeout</label>
                    <div class="relative">
                        <input type="number" min="10" max="60" value="15" class="w-full px-3.5 py-2.5 rounded-xl border border-slate-200 dark:border-slate-800 bg-slate-50 dark:bg-slate-800/60 text-slate-900 dark:text-white focus:ring-2 focus:ring-amber-500 outline-hidden font-semibold">
                        <span class="absolute right-3 top-2.5 text-xs text-slate-400 font-bold">Sec</span>
                    </div>
                    <p class="text-[11px] text-slate-400 mt-1">Time allowed for driver to accept before offering to next</p>
                </div>

                <div>
                    <label class="block text-xs font-bold text-slate-700 dark:text-slate-300 uppercase mb-1">Auto Offline on Skips</label>
                    <div class="relative">
                        <input type="number" min="1" max="10" value="3" class="w-full px-3.5 py-2.5 rounded-xl border border-slate-200 dark:border-slate-800 bg-slate-50 dark:bg-slate-800/60 text-slate-900 dark:text-white focus:ring-2 focus:ring-amber-500 outline-hidden font-semibold">
                        <span class="absolute right-3 top-2.5 text-xs text-slate-400 font-bold">Times</span>
                    </div>
                    <p class="text-[11px] text-slate-400 mt-1">Consecutive ignores before setting driver offline</p>
                </div>
            </div>
        </div>

        <!-- 3. Driver Onboarding & Document Verification -->
        <div class="bg-white dark:bg-slate-900 border border-slate-200/80 dark:border-slate-800 rounded-2xl p-6 shadow-xs space-y-5">
            <div class="flex items-center gap-3 pb-4 border-b border-slate-100 dark:border-slate-800">
                <div class="w-10 h-10 rounded-xl bg-emerald-50 dark:bg-emerald-950/50 text-emerald-600 dark:text-emerald-400 flex items-center justify-center text-lg">
                    <i class="fa-solid fa-user-check"></i>
                </div>
                <div>
                    <h2 class="text-base font-bold text-slate-900 dark:text-white">KYC Verification & Onboarding</h2>
                    <p class="text-xs text-slate-500 dark:text-slate-400">Rules for new partner registration and mandatory documentation</p>
                </div>
            </div>

            <div class="grid grid-cols-1 md:grid-cols-2 gap-4">
                <div>
                    <label class="block text-xs font-bold text-slate-700 dark:text-slate-300 uppercase mb-1">Onboarding Verification Fee</label>
                    <div class="relative">
                        <input type="number" min="0" value="10" class="w-full px-3.5 py-2.5 rounded-xl border border-slate-200 dark:border-slate-800 bg-slate-50 dark:bg-slate-800/60 text-slate-900 dark:text-white focus:ring-2 focus:ring-amber-500 outline-hidden font-semibold">
                        <span class="absolute right-3 top-2.5 text-xs text-slate-400 font-bold">₹</span>
                    </div>
                    <p class="text-[11px] text-slate-400 mt-1">One-time registration document processing fee</p>
                </div>

                <div>
                    <label class="block text-xs font-bold text-slate-700 dark:text-slate-300 uppercase mb-1">Driver Partner Approval SLA</label>
                    <input type="text" value="Within 24 Hours" readonly class="w-full px-3.5 py-2.5 rounded-xl border border-slate-200 dark:border-slate-800 bg-slate-100 dark:bg-slate-800/40 text-slate-700 dark:text-slate-300 outline-hidden font-semibold">
                    <p class="text-[11px] text-slate-400 mt-1">Displayed to drivers during registration pending review</p>
                </div>
            </div>

            <div class="space-y-3 pt-2">
                <div class="flex items-center justify-between p-3.5 rounded-xl bg-slate-50 dark:bg-slate-800/50 border border-slate-200/80 dark:border-slate-800">
                    <div>
                        <div class="text-sm font-bold text-slate-900 dark:text-white">Driving License Mandatory Check</div>
                        <div class="text-xs text-slate-500 dark:text-slate-400">Require front and back photos before allowing online status</div>
                    </div>
                    <input type="checkbox" checked class="w-4 h-4 rounded text-amber-600 focus:ring-amber-500">
                </div>

                <div class="flex items-center justify-between p-3.5 rounded-xl bg-slate-50 dark:bg-slate-800/50 border border-slate-200/80 dark:border-slate-800">
                    <div>
                        <div class="text-sm font-bold text-slate-900 dark:text-white">Vehicle RC Book Mandatory Check</div>
                        <div class="text-xs text-slate-500 dark:text-slate-400">Require valid registration certificate document upload</div>
                    </div>
                    <input type="checkbox" checked class="w-4 h-4 rounded text-amber-600 focus:ring-amber-500">
                </div>

                <div class="flex items-center justify-between p-3.5 rounded-xl bg-slate-50 dark:bg-slate-800/50 border border-slate-200/80 dark:border-slate-800">
                    <div>
                        <div class="text-sm font-bold text-slate-900 dark:text-white">Bank Account & IFSC Verification</div>
                        <div class="text-xs text-slate-500 dark:text-slate-400">Driver must submit payout account details during onboarding</div>
                    </div>
                    <input type="checkbox" checked class="w-4 h-4 rounded text-amber-600 focus:ring-amber-500">
                </div>
            </div>
        </div>

        <!-- 4. Driver Support Hotline & Emergency -->
        <div class="bg-white dark:bg-slate-900 border border-slate-200/80 dark:border-slate-800 rounded-2xl p-6 shadow-xs space-y-5">
            <div class="flex items-center gap-3 pb-4 border-b border-slate-100 dark:border-slate-800">
                <div class="w-10 h-10 rounded-xl bg-purple-50 dark:bg-purple-950/50 text-purple-600 dark:text-purple-400 flex items-center justify-center text-lg">
                    <i class="fa-solid fa-headset"></i>
                </div>
                <div>
                    <h2 class="text-base font-bold text-slate-900 dark:text-white">Driver Partner Helpdesk & Emergency</h2>
                    <p class="text-xs text-slate-500 dark:text-slate-400">Direct phone numbers and WhatsApp support for drivers</p>
                </div>
            </div>

            <div class="grid grid-cols-1 md:grid-cols-2 gap-4">
                <div>
                    <label class="block text-xs font-bold text-slate-700 dark:text-slate-300 uppercase mb-1">Partner Helpline Hotline</label>
                    <input type="text" value="+91 422 230 4501" class="w-full px-3.5 py-2.5 rounded-xl border border-slate-200 dark:border-slate-800 bg-slate-50 dark:bg-slate-800/60 text-slate-900 dark:text-white focus:ring-2 focus:ring-amber-500 outline-hidden font-semibold">
                    <p class="text-[11px] text-slate-400 mt-1">Available 24x7 for road emergencies and app support</p>
                </div>

                <div>
                    <label class="block text-xs font-bold text-slate-700 dark:text-slate-300 uppercase mb-1">Partner WhatsApp Support Desk</label>
                    <input type="text" value="+91 98422 55670" class="w-full px-3.5 py-2.5 rounded-xl border border-slate-200 dark:border-slate-800 bg-slate-50 dark:bg-slate-800/60 text-slate-900 dark:text-white focus:ring-2 focus:ring-amber-500 outline-hidden font-semibold">
                    <p class="text-[11px] text-slate-400 mt-1">For document re-uploads and account activation queries</p>
                </div>
            </div>
        </div>

    </div>
</div>

<script>
function simulateSaveDriverSettings() {
    const toast = document.getElementById('saveToastDriver');
    toast.classList.remove('hidden');
    window.scrollTo({ top: 0, behavior: 'smooth' });
    setTimeout(() => {
        toast.classList.add('hidden');
    }, 4000);
}
</script>
@endsection
