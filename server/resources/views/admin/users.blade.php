@extends('admin.layout')

@section('title', 'Users')
@section('page_title', 'Users')

@section('content')
<div class="space-y-5">

    <!-- Top Info Bar (REQ 9: Add Rider button removed) -->
    <div class="bg-white dark:bg-slate-900 p-4 rounded-2xl border border-slate-200/80 dark:border-slate-800 shadow-dropx flex flex-col sm:flex-row items-center justify-between gap-3">
        <div>
            <h3 class="font-bold text-sm text-slate-900 dark:text-white">Registered Users</h3>
            <p class="text-[11px] text-slate-400">User accounts registered through Namma Taxi passenger app</p>
        </div>
        <div class="text-xs text-slate-400 font-medium">
            Total Users: <strong class="text-slate-900 dark:text-white">{{ $users->total() }}</strong>
        </div>
    </div>

    <!-- Search Bar -->
    <div class="bg-white dark:bg-slate-900 p-3.5 rounded-2xl border border-slate-200/80 dark:border-slate-800 shadow-dropx flex flex-col sm:flex-row gap-2.5 items-center justify-between">
        <form action="{{ url('/admin/users') }}" method="GET" class="flex items-center gap-2 w-full sm:w-auto flex-1">
            <div class="relative flex-1 min-w-[240px]">
                <i class="fa-solid fa-magnifying-glass absolute left-3 top-2.5 text-slate-400 text-xs"></i>
                <input type="text" name="search" value="{{ request('search') }}" placeholder="Search user by name, email..." class="w-full pl-8 pr-3 py-1.5 rounded-lg border border-slate-200 dark:border-slate-700 dark:bg-slate-800 dark:text-white text-xs focus:outline-none focus:ring-1 focus:ring-amber-500">
            </div>
            <button type="submit" class="px-3.5 py-1.5 rounded-lg bg-slate-900 dark:bg-slate-800 hover:bg-slate-800 text-white font-semibold text-xs shadow-dropx transition-colors">
                Search
            </button>
            @if(request()->has('search'))
                <a href="{{ url('/admin/users') }}" class="px-2.5 py-1.5 rounded-lg text-slate-500 hover:text-slate-700 text-xs font-medium">
                    Reset
                </a>
            @endif
        </form>

        <div class="text-xs text-slate-400 font-medium">
            Showing <strong class="text-slate-800 dark:text-white">{{ $users->count() }}</strong> of <strong class="text-slate-800 dark:text-white">{{ $users->total() }}</strong>
        </div>
    </div>

    <!-- DropX Clean Table (REQ 9: Mobile Number column removed) -->
    <div class="bg-white dark:bg-slate-900 rounded-2xl border border-slate-200/80 dark:border-slate-800 shadow-dropx overflow-hidden">
        <div class="overflow-x-auto">
            <table class="w-full text-left text-xs border-collapse">
                <thead>
                    <tr class="bg-slate-50/70 dark:bg-slate-800 text-slate-500 dark:text-slate-400 border-b border-slate-100 dark:border-slate-800 text-[11px] font-semibold uppercase tracking-wider">
                        <th class="py-3 px-4">#</th>
                        <th class="py-3 px-4">User Name</th>
                        <th class="py-3 px-4">Email Address</th>
                        <th class="py-3 px-4">Gender</th>
                        <th class="py-3 px-4">Joined On</th>
                        <th class="py-3 px-4 text-right">Actions</th>
                    </tr>
                </thead>
                <tbody class="divide-y divide-slate-100 dark:divide-slate-800">
                    @forelse($users as $index => $user)
                        <tr class="hover:bg-slate-50/50 dark:hover:bg-slate-800/50 transition-colors">
                            <td class="py-3.5 px-4 font-mono text-slate-400">
                                {{ $users->firstItem() + $index }}
                            </td>
                            <td class="py-3.5 px-4">
                                <div class="flex items-center gap-2.5">
                                    <div class="w-8 h-8 rounded-full bg-slate-100 dark:bg-slate-800 border border-slate-200 dark:border-slate-700 text-slate-700 dark:text-slate-300 font-bold text-xs flex items-center justify-center">
                                        {{ substr($user->name, 0, 2) }}
                                    </div>
                                    <span class="font-bold text-slate-900 dark:text-white">{{ $user->name }}</span>
                                </div>
                            </td>
                            <td class="py-3.5 px-4 text-slate-500 dark:text-slate-400">
                                {{ $user->email ?? 'Not provided' }}
                            </td>
                            <td class="py-3.5 px-4">
                                <span class="px-2 py-0.5 rounded text-[10px] font-medium bg-slate-100 dark:bg-slate-800 text-slate-600 dark:text-slate-300">
                                    {{ $user->gender ?? 'Unspecified' }}
                                </span>
                            </td>
                            <td class="py-3.5 px-4 text-slate-400">
                                {{ $user->created_at ? $user->created_at->format('d M Y') : '-' }}
                            </td>
                            <td class="py-3.5 px-4 text-right">
                                <form action="{{ url('/admin/users/' . $user->id . '/delete') }}" method="POST" onsubmit="return confirm('Remove user {{ $user->name }}?');">
                                    @csrf
                                    <button type="submit" class="p-1.5 rounded-lg text-slate-400 hover:text-red-600 hover:bg-red-50 dark:hover:bg-red-950/30 transition-colors" title="Delete User">
                                        <i class="fa-regular fa-trash-can text-xs"></i>
                                    </button>
                                </form>
                            </td>
                        </tr>
                    @empty
                        <tr>
                            <td colspan="6" class="py-10 text-center text-slate-400">
                                No registered user accounts found.
                            </td>
                        </tr>
                    @endforelse
                </tbody>
            </table>
        </div>

        @if($users->hasPages())
            <div class="p-3.5 border-t border-slate-100 dark:border-slate-800 bg-slate-50/50 dark:bg-slate-800/50">
                {{ $users->links() }}
            </div>
        @endif
    </div>

</div>
@endsection
