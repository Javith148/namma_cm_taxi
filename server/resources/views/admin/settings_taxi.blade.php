@extends('admin.layout')

@section('title', 'Namma Taxi Settings - DropX Admin')

@section('content')
<div class="space-y-6 max-w-5xl">
    <!-- Top Header -->
    <div class="flex flex-col sm:flex-row sm:items-center justify-between gap-4">
        <div>
            <div class="inline-flex items-center gap-2 px-2.5 py-1 rounded-md bg-blue-50 dark:bg-blue-950/40 text-blue-700 dark:text-blue-300 border border-blue-200 dark:border-blue-800 text-xs font-semibold mb-2">
                <i class="fa-solid fa-taxi"></i> User App Configuration
            </div>
            <h1 class="text-2xl font-black text-slate-900 dark:text-white tracking-tight">Namma Taxi Settings</h1>
            <p class="text-sm text-slate-500 dark:text-slate-400 mt-0.5">Control pricing rules, ride cancellation policies, SOS helpline, and customer app behaviors</p>
        </div>
        <div class="flex items-center gap-2.5">
            <button type="button" onclick="simulateSaveSettings()" class="inline-flex items-center gap-2 px-5 py-2.5 bg-blue-600 hover:bg-blue-700 active:bg-blue-800 text-white font-semibold text-sm rounded-xl shadow-sm transition">
                <i class="fa-solid fa-floppy-disk text-xs"></i>
                <span>Save All Changes</span>
            </button>
        </div>
    </div>

    <!-- Alert Banner -->
    <div id="saveToast" class="hidden p-4 rounded-xl bg-emerald-50 dark:bg-emerald-950/40 border border-emerald-200 dark:border-emerald-800 text-emerald-800 dark:text-emerald-300 text-sm flex items-center gap-3">
        <i class="fa-solid fa-circle-check text-emerald-600 dark:text-emerald-400 text-lg"></i>
        <span>Namma Taxi application configuration has been updated successfully.</span>
    </div>

    <!-- Setting Sections -->
    <div class="grid grid-cols-1 gap-6">

        <!-- 1. Surge & Night Fare Rules -->
        <div class="bg-white dark:bg-slate-900 border border-slate-200/80 dark:border-slate-800 rounded-2xl p-6 shadow-xs space-y-5">
            <div class="flex items-center justify-between pb-4 border-b border-slate-100 dark:border-slate-800">
                <div class="flex items-center gap-3">
                    <div class="w-10 h-10 rounded-xl bg-amber-50 dark:bg-amber-950/50 text-amber-600 dark:text-amber-400 flex items-center justify-center text-lg">
                        <i class="fa-solid fa-bolt"></i>
                    </div>
                    <div>
                        <h2 class="text-base font-bold text-slate-900 dark:text-white">Surge & Dynamic Fare Rules</h2>
                        <p class="text-xs text-slate-500 dark:text-slate-400">Configure peak-time multipliers and night hour charges for Coimbatore</p>
                    </div>
                </div>
                <label class="relative inline-flex items-center cursor-pointer">
                    <input type="checkbox" checked class="sr-only peer">
                    <div class="w-11 h-6 bg-slate-200 peer-focus:outline-hidden rounded-full peer dark:bg-slate-700 peer-checked:after:translate-x-full peer-checked:after:border-white after:content-[''] after:absolute after:top-[2px] after:start-[2px] after:bg-white after:border-slate-300 after:border after:rounded-full after:h-5 after:w-5 after:transition-all dark:border-slate-600 peer-checked:bg-emerald-600"></div>
                </label>
            </div>

            <div class="grid grid-cols-1 md:grid-cols-3 gap-4">
                <div>
                    <label class="block text-xs font-bold text-slate-700 dark:text-slate-300 uppercase mb-1">Max Surge Multiplier</label>
                    <div class="relative">
                        <input type="number" step="0.1" min="1.0" max="3.0" value="1.8" class="w-full px-3.5 py-2.5 rounded-xl border border-slate-200 dark:border-slate-800 bg-slate-50 dark:bg-slate-800/60 text-slate-900 dark:text-white focus:ring-2 focus:ring-blue-500 outline-hidden font-semibold">
                        <span class="absolute right-3 top-2.5 text-xs text-slate-400 font-bold">x</span>
                    </div>
                    <p class="text-[11px] text-slate-400 mt-1">Maximum surge rate applied during heavy rain or peak office hours</p>
                </div>

                <div>
                    <label class="block text-xs font-bold text-slate-700 dark:text-slate-300 uppercase mb-1">Night Fare Start Time</label>
                    <input type="time" value="22:00" class="w-full px-3.5 py-2.5 rounded-xl border border-slate-200 dark:border-slate-800 bg-slate-50 dark:bg-slate-800/60 text-slate-900 dark:text-white focus:ring-2 focus:ring-blue-500 outline-hidden font-semibold">
                    <p class="text-[11px] text-slate-400 mt-1">Default start time for night multiplier</p>
                </div>

                <div>
                    <label class="block text-xs font-bold text-slate-700 dark:text-slate-300 uppercase mb-1">Night Fare End Time</label>
                    <input type="time" value="05:00" class="w-full px-3.5 py-2.5 rounded-xl border border-slate-200 dark:border-slate-800 bg-slate-50 dark:bg-slate-800/60 text-slate-900 dark:text-white focus:ring-2 focus:ring-blue-500 outline-hidden font-semibold">
                    <p class="text-[11px] text-slate-400 mt-1">Normal daytime rates resume after this</p>
                </div>
            </div>

            <div class="grid grid-cols-1 md:grid-cols-2 gap-4 pt-2">
                <div>
                    <label class="block text-xs font-bold text-slate-700 dark:text-slate-300 uppercase mb-1">Night Multiplier Factor</label>
                    <input type="number" step="0.05" min="1.0" max="2.0" value="1.25" class="w-full px-3.5 py-2.5 rounded-xl border border-slate-200 dark:border-slate-800 bg-slate-50 dark:bg-slate-800/60 text-slate-900 dark:text-white focus:ring-2 focus:ring-blue-500 outline-hidden font-semibold">
                    <p class="text-[11px] text-slate-400 mt-1">E.g. 1.25 equals 25% night allowance on base rate</p>
                </div>
                <div>
                    <label class="block text-xs font-bold text-slate-700 dark:text-slate-300 uppercase mb-1">Waiting Charge (Per Minute)</label>
                    <input type="number" step="0.5" min="0" value="2.0" class="w-full px-3.5 py-2.5 rounded-xl border border-slate-200 dark:border-slate-800 bg-slate-50 dark:bg-slate-800/60 text-slate-900 dark:text-white focus:ring-2 focus:ring-blue-500 outline-hidden font-semibold">
                    <p class="text-[11px] text-slate-400 mt-1">Applies after first 3 free waiting minutes</p>
                </div>
            </div>
        </div>

        <!-- 2. Ride Cancellation & Booking Rules -->
        <div class="bg-white dark:bg-slate-900 border border-slate-200/80 dark:border-slate-800 rounded-2xl p-6 shadow-xs space-y-5">
            <div class="flex items-center gap-3 pb-4 border-b border-slate-100 dark:border-slate-800">
                <div class="w-10 h-10 rounded-xl bg-red-50 dark:bg-red-950/50 text-red-600 dark:text-red-400 flex items-center justify-center text-lg">
                    <i class="fa-solid fa-ban"></i>
                </div>
                <div>
                    <h2 class="text-base font-bold text-slate-900 dark:text-white">Cancellation & Booking Safety</h2>
                    <p class="text-xs text-slate-500 dark:text-slate-400">Manage user cancellation window, penalty fee, and ride limits</p>
                </div>
            </div>

            <div class="grid grid-cols-1 md:grid-cols-3 gap-4">
                <div>
                    <label class="block text-xs font-bold text-slate-700 dark:text-slate-300 uppercase mb-1">Free Cancellation Window</label>
                    <div class="relative">
                        <input type="number" min="1" max="15" value="3" class="w-full px-3.5 py-2.5 rounded-xl border border-slate-200 dark:border-slate-800 bg-slate-50 dark:bg-slate-800/60 text-slate-900 dark:text-white focus:ring-2 focus:ring-blue-500 outline-hidden font-semibold">
                        <span class="absolute right-3 top-2.5 text-xs text-slate-400 font-bold">Mins</span>
                    </div>
                    <p class="text-[11px] text-slate-400 mt-1">No fee if user cancels within this duration</p>
                </div>

                <div>
                    <label class="block text-xs font-bold text-slate-700 dark:text-slate-300 uppercase mb-1">User Cancellation Fee</label>
                    <div class="relative">
                        <input type="number" min="0" value="25" class="w-full px-3.5 py-2.5 rounded-xl border border-slate-200 dark:border-slate-800 bg-slate-50 dark:bg-slate-800/60 text-slate-900 dark:text-white focus:ring-2 focus:ring-blue-500 outline-hidden font-semibold">
                        <span class="absolute right-3 top-2.5 text-xs text-slate-400 font-bold">₹</span>
                    </div>
                    <p class="text-[11px] text-slate-400 mt-1">Fee credited directly to the assigned driver</p>
                </div>

                <div>
                    <label class="block text-xs font-bold text-slate-700 dark:text-slate-300 uppercase mb-1">Max Active Bookings</label>
                    <input type="number" min="1" max="3" value="1" class="w-full px-3.5 py-2.5 rounded-xl border border-slate-200 dark:border-slate-800 bg-slate-50 dark:bg-slate-800/60 text-slate-900 dark:text-white focus:ring-2 focus:ring-blue-500 outline-hidden font-semibold">
                    <p class="text-[11px] text-slate-400 mt-1">Concurrent active trips allowed per user</p>
                </div>
            </div>

            <div class="flex items-center justify-between p-4 rounded-xl bg-slate-50 dark:bg-slate-800/50 border border-slate-200/80 dark:border-slate-800">
                <div class="space-y-0.5">
                    <div class="font-bold text-sm text-slate-900 dark:text-white">Require OTP Verification Before Ride Start</div>
                    <div class="text-xs text-slate-500 dark:text-slate-400">Driver must enter 4-digit passenger OTP before meter starts</div>
                </div>
                <input type="checkbox" checked class="w-4 h-4 rounded text-blue-600 focus:ring-blue-500">
            </div>
        </div>

        <!-- 3. Safety Helpline & SOS Support -->
        <div class="bg-white dark:bg-slate-900 border border-slate-200/80 dark:border-slate-800 rounded-2xl p-6 shadow-xs space-y-5">
            <div class="flex items-center gap-3 pb-4 border-b border-slate-100 dark:border-slate-800">
                <div class="w-10 h-10 rounded-xl bg-purple-50 dark:bg-purple-950/50 text-purple-600 dark:text-purple-400 flex items-center justify-center text-lg">
                    <i class="fa-solid fa-shield-heart"></i>
                </div>
                <div>
                    <h2 class="text-base font-bold text-slate-900 dark:text-white">Passenger Safety & Emergency Helpline</h2>
                    <p class="text-xs text-slate-500 dark:text-slate-400">Emergency dispatch numbers connected to in-app SOS button</p>
                </div>
            </div>

            <div class="grid grid-cols-1 md:grid-cols-2 gap-4">
                <div>
                    <label class="block text-xs font-bold text-slate-700 dark:text-slate-300 uppercase mb-1">Police Control Helpline</label>
                    <input type="text" value="112" class="w-full px-3.5 py-2.5 rounded-xl border border-slate-200 dark:border-slate-800 bg-slate-50 dark:bg-slate-800/60 text-slate-900 dark:text-white focus:ring-2 focus:ring-blue-500 outline-hidden font-semibold">
                    <p class="text-[11px] text-slate-400 mt-1">Dialed directly when user taps emergency SOS</p>
                </div>

                <div>
                    <label class="block text-xs font-bold text-slate-700 dark:text-slate-300 uppercase mb-1">Namma Taxi 24x7 Support Desk</label>
                    <input type="text" value="+91 422 230 4500" class="w-full px-3.5 py-2.5 rounded-xl border border-slate-200 dark:border-slate-800 bg-slate-50 dark:bg-slate-800/60 text-slate-900 dark:text-white focus:ring-2 focus:ring-blue-500 outline-hidden font-semibold">
                    <p class="text-[11px] text-slate-400 mt-1">Customer support hotline for ride disputes & lost items</p>
                </div>
            </div>
        </div>

        <!-- 4. App Maintenance & Updates -->
        <div class="bg-white dark:bg-slate-900 border border-slate-200/80 dark:border-slate-800 rounded-2xl p-6 shadow-xs space-y-5">
            <div class="flex items-center gap-3 pb-4 border-b border-slate-100 dark:border-slate-800">
                <div class="w-10 h-10 rounded-xl bg-slate-100 dark:bg-slate-800 text-slate-700 dark:text-slate-300 flex items-center justify-center text-lg">
                    <i class="fa-solid fa-mobile-screen-button"></i>
                </div>
                <div>
                    <h2 class="text-base font-bold text-slate-900 dark:text-white">App Version & Maintenance Banner</h2>
                    <p class="text-xs text-slate-500 dark:text-slate-400">Control store update requirements and broadcast notices to user devices</p>
                </div>
            </div>

            <div class="grid grid-cols-1 md:grid-cols-2 gap-4">
                <div>
                    <label class="block text-xs font-bold text-slate-700 dark:text-slate-300 uppercase mb-1">Minimum Supported Version</label>
                    <input type="text" value="1.0.4" class="w-full px-3.5 py-2.5 rounded-xl border border-slate-200 dark:border-slate-800 bg-slate-50 dark:bg-slate-800/60 text-slate-900 dark:text-white focus:ring-2 focus:ring-blue-500 outline-hidden font-semibold font-mono">
                    <p class="text-[11px] text-slate-400 mt-1">Users below this version will see a forced upgrade alert</p>
                </div>

                <div>
                    <label class="block text-xs font-bold text-slate-700 dark:text-slate-300 uppercase mb-1">Maintenance Mode</label>
                    <select class="w-full px-3.5 py-2.5 rounded-xl border border-slate-200 dark:border-slate-800 bg-slate-50 dark:bg-slate-800/60 text-slate-900 dark:text-white focus:ring-2 focus:ring-blue-500 outline-hidden font-semibold">
                        <option value="0" selected>Live & Active (Normal Operations)</option>
                        <option value="1">Maintenance Mode (Block New Bookings)</option>
                    </select>
                </div>
            </div>

            <div>
                <label class="block text-xs font-bold text-slate-700 dark:text-slate-300 uppercase mb-1">In-App Announcement Banner</label>
                <input type="text" value="Welcome to Namma Taxi Coimbatore! Enjoy 20% off on your first 3 rides with coupon KOVAI20." class="w-full px-3.5 py-2.5 rounded-xl border border-slate-200 dark:border-slate-800 bg-slate-50 dark:bg-slate-800/60 text-slate-900 dark:text-white focus:ring-2 focus:ring-blue-500 outline-hidden">
                <p class="text-[11px] text-slate-400 mt-1">Displayed in a marquee header card on the user app home screen</p>
            </div>
        </div>

    </div>
</div>

<script>
function simulateSaveSettings() {
    const toast = document.getElementById('saveToast');
    toast.classList.remove('hidden');
    window.scrollTo({ top: 0, behavior: 'smooth' });
    setTimeout(() => {
        toast.classList.add('hidden');
    }, 4000);
}
</script>
@endsection
