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

    @if(isset($recentBroadcasts) && $recentBroadcasts->count() > 0)
    <div class="bg-white dark:bg-zinc-900 rounded-[28px] border border-amber-100/80 dark:border-zinc-800 p-6 sm:p-8 shadow-[0_20px_50px_-15px_rgba(15,23,42,0.08)] space-y-4">
        <div class="flex items-center justify-between">
            <div class="flex items-center gap-2.5">
                <span class="w-2.5 h-2.5 rounded-full bg-emerald-500 animate-pulse"></span>
                <h3 class="text-sm font-extrabold text-slate-900 dark:text-white uppercase tracking-wider">Recently Sent Broadcasts</h3>
            </div>
            <span class="text-xs text-slate-400 font-semibold">{{ $recentBroadcasts->count() }} Broadcasts Logged</span>
        </div>
        <div class="divide-y divide-amber-100/60 dark:divide-zinc-800">
            @foreach($recentBroadcasts as $b)
            <div class="py-3.5 flex items-start justify-between gap-4">
                <div class="space-y-1">
                    <div class="flex items-center gap-2">
                        <span class="font-extrabold text-xs text-slate-900 dark:text-white">{{ $b->title }}</span>
                        <span class="px-2 py-0.5 rounded-full text-[10px] font-bold bg-amber-500/10 text-amber-600 uppercase">{{ $b->target_app }}</span>
                    </div>
                    <p class="text-xs text-slate-500 dark:text-zinc-400 leading-relaxed">{{ $b->message }}</p>
                </div>
                <span class="text-[10px] text-slate-400 font-semibold whitespace-nowrap">{{ $b->created_at->diffForHumans() }}</span>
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
