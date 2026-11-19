@extends('admin.layout')

@section('title', 'Notifications')
@section('page_title', 'Push Notifications')

@section('content')
<div class="max-w-5xl space-y-6">

    <div class="bg-white dark:bg-zinc-900 rounded-[28px] border border-amber-100/80 dark:border-zinc-800 p-6 sm:p-8 shadow-[0_20px_50px_-15px_rgba(15,23,42,0.08)]">
        <div class="grid grid-cols-1 lg:grid-cols-12 gap-8 items-center">

            <!-- Form Side -->
            <div class="lg:col-span-7 space-y-5">
                <div class="space-y-2">
                    <div class="flex items-center gap-2.5">
                        <span class="w-10 h-[3px] rounded-full bg-gradient-to-r from-amber-400 to-red-600 inline-block"></span>
                        <span class="text-[11px] font-bold uppercase tracking-wider text-red-600">App Broadcast Center</span>
                    </div>
                    <h2 class="text-2xl font-extrabold text-slate-900 dark:text-white tracking-tight">Send Push Notification</h2>
                    <p class="text-xs text-slate-500 dark:text-zinc-400">Broadcast offers, fare updates, or operational announcements directly to Namma Taxi & Namma Driver apps.</p>
                </div>

                <form action="{{ url('/admin/notifications/push') }}" method="POST" class="space-y-4 text-xs">
                    @csrf
                    <div>
                        <label class="block font-bold text-slate-700 dark:text-zinc-300 mb-1.5">Target Application</label>
                        <select name="target_app" id="notifTargetSelect" onchange="updateNotifPreview()" class="w-full p-3.5 text-xs font-semibold">
                            <option value="both">Both Apps ({{ $userCount }} Users + {{ $driverCount }} Drivers)</option>
                            <option value="user">Namma Taxi User App ({{ $userCount }} Users)</option>
                            <option value="driver">Namma Driver Partner App ({{ $driverCount }} Drivers)</option>
                        </select>
                    </div>

                    <div>
                        <label class="block font-bold text-slate-700 dark:text-zinc-300 mb-1.5">Notification Title</label>
                        <input type="text" name="title" id="notifTitleInput" oninput="updateNotifPreview()" required placeholder="Enter notification title" class="w-full p-3.5 text-xs font-medium">
                    </div>

                    <div class="grid grid-cols-1 sm:grid-cols-2 gap-4">
                        <div>
                            <label class="block font-bold text-slate-700 dark:text-zinc-300 mb-1.5">Schedule / Send Time</label>
                            <input type="datetime-local" name="send_time" value="{{ now()->format('Y-m-d\TH:i') }}" class="w-full p-3.5 text-xs font-medium">
                            <span class="text-[10px] text-slate-400 mt-1 block">Specify when this notification should be stamped & dispatched</span>
                        </div>
                        <div>
                            <label class="block font-bold text-slate-700 dark:text-zinc-300 mb-1.5">Auto-Expire Time (Deactivate)</label>
                            <input type="datetime-local" name="expires_at" class="w-full p-3.5 text-xs font-medium">
                            <span class="text-[10px] text-slate-400 mt-1 block">When reached, auto-deactivates so nobody will receive it</span>
                        </div>
                    </div>

                    <div>
                        <label class="block font-bold text-slate-700 dark:text-zinc-300 mb-1.5">Message Body</label>
                        <textarea name="message" id="notifBodyInput" oninput="updateNotifPreview()" rows="4" required placeholder="Write clear message for riders or driver partners..." class="w-full p-3.5 text-xs font-medium"></textarea>
                    </div>

                    <button type="submit" class="btn-namma-gradient w-full py-3.5 px-5 rounded-xl font-extrabold text-xs uppercase tracking-wider flex items-center justify-center gap-2">
                        <i class="fa-solid fa-paper-plane"></i>
                        <span>Send Push Notification</span>
                    </button>
                </form>
            </div>

            <!-- Live Mobile Notification Preview -->
            <div class="lg:col-span-5">
                <div class="rounded-[24px] bg-[#FFF4DF] dark:bg-zinc-800/80 border border-amber-200/70 dark:border-zinc-700 p-6 space-y-4">
                    <div class="flex items-center justify-between">
                        <span class="text-[11px] font-bold uppercase tracking-wider text-red-600">Live Device Preview</span>
                        <span class="px-2 py-0.5 rounded-full text-[10px] font-bold bg-white dark:bg-zinc-900 text-slate-700 dark:text-zinc-300">FCM Push</span>
                    </div>

                    <div class="bg-white dark:bg-zinc-900 rounded-2xl p-4 shadow-md border border-amber-100 dark:border-zinc-700 space-y-2">
                        <div class="flex items-center justify-between">
                            <div class="flex items-center gap-2">
                                <div class="w-6 h-6 rounded-lg bg-gradient-to-br from-amber-400 to-red-600 text-white flex items-center justify-center text-[10px]">
                                    <i class="fa-solid fa-taxi"></i>
                                </div>
                                <span class="text-[11px] font-extrabold text-slate-800 dark:text-white">NAMMA CM TAXI</span>
                            </div>
                            <span class="text-[10px] text-slate-400">now</span>
                        </div>
                        <p id="previewTitle" class="text-xs font-extrabold text-slate-900 dark:text-white">Notification title appears here</p>
                        <p id="previewBody" class="text-[11px] text-slate-500 dark:text-zinc-400 leading-relaxed">Your message preview will appear here as you type.</p>
                        <div class="pt-2 border-t border-amber-100/70 dark:border-zinc-800 text-[10px] font-semibold text-amber-600">
                            Audience: <span id="previewTarget">Both Namma Taxi & Driver Apps</span>
                        </div>
                    </div>

                    <div class="grid grid-cols-2 gap-2.5 pt-2 text-center">
                        <div class="bg-white/80 dark:bg-zinc-900 rounded-xl p-3 border border-amber-100 dark:border-zinc-700">
                            <p class="text-[10px] font-semibold text-slate-400 uppercase">Users</p>
                            <p class="text-lg font-extrabold text-slate-900 dark:text-white">{{ $userCount }}</p>
                        </div>
                        <div class="bg-white/80 dark:bg-zinc-900 rounded-xl p-3 border border-amber-100 dark:border-zinc-700">
                            <p class="text-[10px] font-semibold text-slate-400 uppercase">Drivers</p>
                            <p class="text-lg font-extrabold text-slate-900 dark:text-white">{{ $driverCount }}</p>
                        </div>
                    </div>
                </div>
            </div>

        </div>
    </div>

    <!-- SECTION 1: Active Notifications (Live on User / Driver App Devices) -->
    @if(isset($activeBroadcasts) && $activeBroadcasts->count() > 0)
    <div class="bg-white dark:bg-zinc-900 rounded-[28px] border border-amber-100/80 dark:border-zinc-800 p-6 sm:p-8 shadow-[0_20px_50px_-15px_rgba(15,23,42,0.08)] space-y-4">
        <div class="flex items-center justify-between">
            <div class="flex items-center gap-2.5">
                <span class="w-2.5 h-2.5 rounded-full bg-emerald-500 animate-pulse"></span>
                <h3 class="text-sm font-extrabold text-slate-900 dark:text-white uppercase tracking-wider">Active Device Notifications</h3>
            </div>
            <span class="text-xs text-slate-400 font-semibold">{{ $activeBroadcasts->count() }} Live on Apps</span>
        </div>
        <p class="text-xs text-slate-500">These notifications are currently active in user/driver app drawers. Clicking "Delete from Devices" removes them from mobile screens while safely archiving them in Sent History below.</p>
        <div class="divide-y divide-amber-100/60 dark:divide-zinc-800">
            @foreach($activeBroadcasts as $b)
            <div class="py-4 flex flex-col sm:flex-row sm:items-center justify-between gap-4">
                <div class="space-y-1 flex-1">
                    <div class="flex flex-wrap items-center gap-2">
                        <span class="font-extrabold text-xs text-slate-900 dark:text-white">{{ $b->title }}</span>
                        <span class="px-2 py-0.5 rounded-full text-[10px] font-bold bg-amber-500/10 text-amber-600 uppercase">{{ $b->target_app }}</span>
                        <span class="text-[10px] text-slate-400 font-mono">{{ $b->created_at->format('d M Y, h:i A') }}</span>
                        @if($b->expires_at)
                            <span class="px-2 py-0.5 rounded-full text-[10px] font-bold bg-rose-50 text-rose-600 border border-rose-200">
                                <i class="fa-solid fa-hourglass-end mr-1 text-[9px]"></i>Expires {{ $b->expires_at->format('d M, h:i A') }} ({{ $b->expires_at->diffForHumans() }})
                            </span>
                        @endif
                    </div>
                    <p class="text-xs text-slate-500 dark:text-zinc-400 leading-relaxed">{{ $b->message }}</p>
                </div>
                <form action="{{ url('/admin/notifications/' . $b->id . '/delete-active') }}" method="POST" onsubmit="return confirm('Remove this notification from active mobile screens? (It will be preserved in History)')">
                    @csrf
                    <button type="submit" class="px-3.5 py-1.5 rounded-xl bg-red-50 hover:bg-red-100 text-red-600 font-bold text-xs flex items-center gap-1.5 transition-colors border border-red-200 shadow-xs">
                        <i class="fa-solid fa-trash-can text-[11px]"></i>
                        <span>Delete from Devices</span>
                    </button>
                </form>
            </div>
            @endforeach
        </div>
    </div>
    @endif

    <!-- SECTION 2: Complete Sent Broadcast History (Preserved Forever) -->
    @php
        $historyList = isset($broadcastHistory) && $broadcastHistory->count() > 0 ? $broadcastHistory : (isset($recentBroadcasts) ? $recentBroadcasts : collect([]));
    @endphp
    @if($historyList->count() > 0)
    <div class="bg-white dark:bg-zinc-900 rounded-[28px] border border-amber-100/80 dark:border-zinc-800 p-6 sm:p-8 shadow-[0_20px_50px_-15px_rgba(15,23,42,0.08)] space-y-4">
        <div class="flex items-center justify-between">
            <div class="flex items-center gap-2.5">
                <i class="fa-solid fa-clock-rotate-left text-amber-500"></i>
                <h3 class="text-sm font-extrabold text-slate-900 dark:text-white uppercase tracking-wider">Sent Notification History</h3>
            </div>
            <span class="text-xs text-slate-400 font-semibold">{{ $historyList->count() }} Total Logged</span>
        </div>
        <p class="text-xs text-slate-500">Complete historical audit trail of all messages sent through the broadcast system, including sent timestamps and delivery targets.</p>
        <div class="divide-y divide-amber-100/60 dark:divide-zinc-800">
            @foreach($historyList as $b)
            <div class="py-3.5 flex items-start justify-between gap-4">
                <div class="space-y-1">
                    <div class="flex flex-wrap items-center gap-2">
                        <span class="font-extrabold text-xs text-slate-900 dark:text-white">{{ $b->title }}</span>
                        <span class="px-2 py-0.5 rounded-full text-[10px] font-bold bg-amber-500/10 text-amber-600 uppercase">{{ $b->target_app }}</span>
                        @if(isset($b->is_active) && !$b->is_active)
                            @if($b->expires_at && $b->expires_at->isPast())
                                <span class="px-2 py-0.5 rounded-full text-[10px] font-bold bg-rose-50 text-rose-600 border border-rose-200">
                                    <i class="fa-solid fa-clock text-[9px] mr-1"></i>Expired (Auto-Deactivated)
                                </span>
                            @else
                                <span class="px-2 py-0.5 rounded-full text-[10px] font-bold bg-slate-100 text-slate-500">Deleted from Devices</span>
                            @endif
                        @else
                            <span class="px-2 py-0.5 rounded-full text-[10px] font-bold bg-emerald-50 text-emerald-700">Active</span>
                            @if($b->expires_at)
                                <span class="text-[10px] font-mono text-slate-400">Expires: {{ $b->expires_at->format('d M, h:i A') }}</span>
                            @endif
                        @endif
                    </div>
                    <p class="text-xs text-slate-500 dark:text-zinc-400 leading-relaxed">{{ $b->message }}</p>
                </div>
                <div class="text-right whitespace-nowrap">
                    <span class="block text-[11px] font-mono font-bold text-slate-700 dark:text-zinc-300">{{ $b->created_at->format('d M Y, h:i A') }}</span>
                    <span class="block text-[10px] text-slate-400">{{ $b->created_at->diffForHumans() }}</span>
                </div>
            </div>
            @endforeach
        </div>
    </div>
    @endif

</div>
@endsection

@section('scripts')
<script>
    function updateNotifPreview() {
        const title = document.getElementById('notifTitleInput').value.trim();
        const body = document.getElementById('notifBodyInput').value.trim();
        const target = document.getElementById('notifTargetSelect').value;

        document.getElementById('previewTitle').innerText = title || 'Notification title appears here';
        document.getElementById('previewBody').innerText = body || 'Your message preview will appear here as you type.';
        document.getElementById('previewTarget').innerText = target;
    }
</script>
@endsection
