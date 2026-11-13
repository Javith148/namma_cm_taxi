@extends('admin.layout')

@section('title', 'Admin Management')
@section('page_title', 'Super Admin & Administrative Team')

@section('content')
<div class="space-y-5">

    <!-- Top Action Card -->
    <div class="bg-white dark:bg-zinc-900 p-4 rounded-[24px] border border-amber-100/80 dark:border-zinc-800 flex flex-col sm:flex-row items-center justify-between gap-3">
        <div>
            <h3 class="font-extrabold text-sm text-slate-900 dark:text-white">Admin Management</h3>
            <p class="text-[11px] text-slate-400">Manage Super Administrators and operations staff</p>
        </div>
        <button onclick="document.getElementById('createAdminModal').classList.remove('hidden')" class="btn-namma-gradient w-full sm:w-auto px-4 py-2.5 rounded-xl font-bold text-xs flex items-center justify-center gap-1.5 transition-all">
            <i class="fa-solid fa-plus text-xs"></i> Create Admin Account
        </button>
    </div>

    <!-- Search Bar -->
    <div class="bg-white dark:bg-zinc-900 p-4 rounded-[24px] border border-amber-100/80 dark:border-zinc-800 flex flex-col sm:flex-row gap-2.5 items-center justify-between">
        <form action="{{ url('/admin/admins') }}" method="GET" class="flex items-center gap-2 w-full sm:w-auto flex-1">
            <div class="relative flex-1 min-w-[240px]">
                <i class="fa-solid fa-magnifying-glass absolute left-3.5 top-1/2 -translate-y-1/2 text-slate-400 text-xs"></i>
                <input type="text" name="search" value="{{ request('search') }}" placeholder="Search admin name, email, phone, role..." class="w-full pl-9 pr-3.5 py-2.5 text-xs font-medium">
            </div>
            <button type="submit" class="btn-namma-gradient px-4 py-2.5 rounded-xl font-bold text-xs transition-all">
                Search
            </button>
            @if(request()->filled('search'))
                <a href="{{ url('/admin/admins') }}" class="px-3 py-2 rounded-xl text-slate-500 hover:text-red-600 text-xs font-semibold">
                    Reset
                </a>
            @endif
        </form>
        <div class="text-xs text-slate-400 font-medium">
            Total Admins: <strong class="text-slate-900 dark:text-white">{{ $admins->total() }}</strong>
        </div>
    </div>

    <!-- Admins Table -->
    <div class="bg-white dark:bg-slate-900 rounded-2xl border border-slate-200/80 dark:border-slate-800 shadow-dropx overflow-hidden">
        <div class="overflow-x-auto">
            <table class="w-full text-left text-xs border-collapse">
                <thead>
                    <tr class="bg-slate-50/70 dark:bg-slate-800 text-slate-500 dark:text-slate-400 border-b border-slate-100 dark:border-slate-800 text-[11px] font-semibold uppercase tracking-wider">
                        <th class="py-3 px-4">#</th>
                        <th class="py-3 px-4">Administrator</th>
                        <th class="py-3 px-4">Contact</th>
                        <th class="py-3 px-4">Role</th>
                        <th class="py-3 px-4">Status</th>
                        <th class="py-3 px-4">Last Login</th>
                        <th class="py-3 px-4 text-right">Actions</th>
                    </tr>
                </thead>
                <tbody class="divide-y divide-slate-100 dark:divide-slate-800">
                    @forelse($admins as $index => $admin)
                        <tr class="hover:bg-slate-50/50 dark:hover:bg-slate-800/50 transition-colors">
                            <td class="py-3.5 px-4 font-mono text-slate-400">
                                {{ $admins->firstItem() + $index }}
                            </td>
                            <td class="py-3.5 px-4">
                                <div class="flex items-center gap-2.5">
                                    <div class="w-8 h-8 rounded-lg {{ $admin->role === 'super_admin' ? 'bg-amber-500 text-slate-950' : 'bg-slate-100 dark:bg-slate-800 text-slate-700 dark:text-slate-300' }} font-bold text-xs flex items-center justify-center">
                                        {{ substr($admin->name, 0, 2) }}
                                    </div>
                                    <div>
                                        <p class="font-bold text-slate-900 dark:text-white">{{ $admin->name }}</p>
                                        <p class="text-[11px] text-slate-500 font-mono">{{ $admin->email }}</p>
                                    </div>
                                </div>
                            </td>
                            <td class="py-3.5 px-4 font-mono text-slate-600 dark:text-slate-400">
                                {{ $admin->phone ?? '-' }}
                            </td>
                            <td class="py-3.5 px-4">
                                @if($admin->role === 'super_admin')
                                    <span class="inline-flex items-center gap-1 px-2.5 py-0.5 rounded-full text-[10px] font-bold bg-amber-50 dark:bg-amber-950/40 text-amber-700 dark:text-amber-400 border border-amber-200 dark:border-amber-800">
                                        <i class="fa-solid fa-crown text-[8px]"></i> Super Admin
                                    </span>
                                @else
                                    <span class="inline-flex items-center gap-1 px-2.5 py-0.5 rounded-full text-[10px] font-semibold bg-blue-50 dark:bg-blue-950/40 text-blue-700 dark:text-blue-400 border border-blue-200 dark:border-blue-800">
                                        Admin
                                    </span>
                                @endif
                            </td>
                            <td class="py-3.5 px-4">
                                @if($admin->status === 'active')
                                    <span class="px-2 py-0.5 rounded-full text-[10px] font-semibold bg-emerald-50 dark:bg-emerald-950/40 text-emerald-700 dark:text-emerald-400 border border-emerald-200 dark:border-emerald-800">
                                        Active
                                    </span>
                                @else
                                    <span class="px-2 py-0.5 rounded-full text-[10px] font-semibold bg-slate-100 dark:bg-slate-800 text-slate-500">
                                        Inactive
                                    </span>
                                @endif
                            </td>
                            <td class="py-3.5 px-4 text-slate-400 text-[11px]">
                                {{ $admin->last_login_at ? \Carbon\Carbon::parse($admin->last_login_at)->diffForHumans() : 'Never' }}
                            </td>
                            <td class="py-3.5 px-4 text-right">
                                <div class="flex items-center justify-end gap-1">
                                    <button onclick="openEditAdminModal({{ $admin->toJson() }})" class="p-1.5 rounded-lg text-slate-500 hover:text-amber-600 hover:bg-slate-100 dark:hover:bg-slate-800 transition-colors" title="Edit Admin">
                                        <i class="fa-regular fa-pen-to-square text-xs"></i>
                                    </button>
                                    @if($admin->id !== session('admin_id'))
                                        <form action="{{ url('/admin/admins/' . $admin->id . '/delete') }}" method="POST" onsubmit="return confirm('Delete admin {{ $admin->name }}?');">
                                            @csrf
                                            <button type="submit" class="p-1.5 rounded-lg text-slate-400 hover:text-red-600 hover:bg-red-50 dark:hover:bg-red-950/30 transition-colors" title="Delete">
                                                <i class="fa-regular fa-trash-can text-xs"></i>
                                            </button>
                                        </form>
                                    @endif
                                </div>
                            </td>
                        </tr>
                    @empty
                        <tr>
                            <td colspan="7" class="py-10 text-center text-slate-400">
                                No admin accounts found.
                            </td>
                        </tr>
                    @endforelse
                </tbody>
            </table>
        </div>

        @if($admins->hasPages())
            <div class="p-3.5 border-t border-slate-100 dark:border-slate-800 bg-slate-50/50 dark:bg-slate-800/50">
                {{ $admins->links() }}
            </div>
        @endif
    </div>

</div>

<!-- CREATE ADMIN MODAL -->
<div id="createAdminModal" class="fixed inset-0 bg-slate-900/40 backdrop-blur-sm z-50 hidden flex items-center justify-center p-4">
    <div class="bg-white dark:bg-slate-900 rounded-2xl max-w-md w-full shadow-dropx-lg border border-slate-200 dark:border-slate-800 p-5 space-y-3">
        <div class="flex items-center justify-between border-b border-slate-100 dark:border-slate-800 pb-2.5">
            <h3 class="font-bold text-sm text-slate-900 dark:text-white">Create Admin Account</h3>
            <button onclick="document.getElementById('createAdminModal').classList.add('hidden')" class="w-6 h-6 rounded-lg text-slate-400 hover:text-slate-600 flex items-center justify-center">
                <i class="fa-solid fa-xmark text-xs"></i>
            </button>
        </div>

        <form action="{{ url('/admin/admins') }}" method="POST" class="space-y-2.5 text-xs">
            @csrf
            <div>
                <label class="block font-medium text-slate-700 dark:text-slate-300 mb-1">Full Name *</label>
                <input type="text" name="name" required placeholder="Enter full name" class="w-full p-2 rounded-lg border border-slate-200 dark:border-slate-700 dark:bg-slate-800 dark:text-white focus:outline-none focus:ring-1 focus:ring-amber-500">
            </div>
            <div>
                <label class="block font-medium text-slate-700 dark:text-slate-300 mb-1">Email Address *</label>
                <input type="email" name="email" required placeholder="Enter email address" class="w-full p-2 rounded-lg border border-slate-200 dark:border-slate-700 dark:bg-slate-800 dark:text-white focus:outline-none focus:ring-1 focus:ring-amber-500">
            </div>
            <div>
                <label class="block font-medium text-slate-700 dark:text-slate-300 mb-1">Mobile Number</label>
                <input type="text" name="phone" placeholder="Enter mobile number" class="w-full p-2 rounded-lg border border-slate-200 dark:border-slate-700 dark:bg-slate-800 dark:text-white focus:outline-none focus:ring-1 focus:ring-amber-500">
            </div>
            <div>
                <label class="block font-medium text-slate-700 dark:text-slate-300 mb-1">Password * (Min 6 Characters)</label>
                <input type="password" name="password" required placeholder="Enter login password" class="w-full p-2 rounded-lg border border-slate-200 dark:border-slate-700 dark:bg-slate-800 dark:text-white focus:outline-none focus:ring-1 focus:ring-amber-500">
            </div>
            <div class="grid grid-cols-2 gap-2">
                <div>
                    <label class="block font-medium text-slate-700 dark:text-slate-300 mb-1">Role *</label>
                    <select name="role" class="w-full p-2 rounded-lg border border-slate-200 dark:border-slate-700 dark:bg-slate-800 dark:text-white focus:outline-none focus:ring-1 focus:ring-amber-500">
                        <option value="admin">Operations Admin</option>
                        <option value="super_admin">Super Admin</option>
                    </select>
                </div>
                <div>
                    <label class="block font-medium text-slate-700 dark:text-slate-300 mb-1">Status</label>
                    <select name="status" class="w-full p-2 rounded-lg border border-slate-200 dark:border-slate-700 dark:bg-slate-800 dark:text-white focus:outline-none focus:ring-1 focus:ring-amber-500">
                        <option value="active">Active</option>
                        <option value="inactive">Inactive</option>
                    </select>
                </div>
            </div>

            <div class="flex items-center justify-end gap-2 pt-2 border-t border-slate-100 dark:border-slate-800">
                <button type="button" onclick="document.getElementById('createAdminModal').classList.add('hidden')" class="px-3 py-1.5 rounded-lg border border-slate-200 dark:border-slate-700 text-slate-600 dark:text-slate-400 font-semibold">
                    Cancel
                </button>
                <button type="submit" class="px-3.5 py-1.5 rounded-lg bg-slate-900 dark:bg-amber-500 text-white dark:text-slate-950 font-bold shadow-dropx">
                    Create Admin
                </button>
            </div>
        </form>
    </div>
</div>

<!-- EDIT ADMIN MODAL -->
<div id="editAdminModal" class="fixed inset-0 bg-slate-900/40 backdrop-blur-sm z-50 hidden flex items-center justify-center p-4">
    <div class="bg-white dark:bg-slate-900 rounded-2xl max-w-md w-full shadow-dropx-lg border border-slate-200 dark:border-slate-800 p-5 space-y-3">
        <div class="flex items-center justify-between border-b border-slate-100 dark:border-slate-800 pb-2.5">
            <h3 class="font-bold text-sm text-slate-900 dark:text-white">Edit Admin Account</h3>
            <button onclick="document.getElementById('editAdminModal').classList.add('hidden')" class="w-6 h-6 rounded-lg text-slate-400 hover:text-slate-600 flex items-center justify-center">
                <i class="fa-solid fa-xmark text-xs"></i>
            </button>
        </div>

        <form id="editAdminForm" method="POST" action="" class="space-y-2.5 text-xs">
            @csrf
            <div>
                <label class="block font-medium text-slate-700 dark:text-slate-300 mb-1">Full Name</label>
                <input type="text" id="editName" name="name" required class="w-full p-2 rounded-lg border border-slate-200 dark:border-slate-700 dark:bg-slate-800 dark:text-white focus:outline-none focus:ring-1 focus:ring-amber-500">
            </div>
            <div>
                <label class="block font-medium text-slate-700 dark:text-slate-300 mb-1">Email Address</label>
                <input type="email" id="editEmail" name="email" required class="w-full p-2 rounded-lg border border-slate-200 dark:border-slate-700 dark:bg-slate-800 dark:text-white focus:outline-none focus:ring-1 focus:ring-amber-500">
            </div>
            <div>
                <label class="block font-medium text-slate-700 dark:text-slate-300 mb-1">Mobile Number</label>
                <input type="text" id="editPhone" name="phone" class="w-full p-2 rounded-lg border border-slate-200 dark:border-slate-700 dark:bg-slate-800 dark:text-white focus:outline-none focus:ring-1 focus:ring-amber-500">
            </div>
            <div>
                <label class="block font-medium text-slate-700 dark:text-slate-300 mb-1">New Password (Leave blank to keep unchanged)</label>
                <input type="password" name="password" placeholder="Enter new password if changing" class="w-full p-2 rounded-lg border border-slate-200 dark:border-slate-700 dark:bg-slate-800 dark:text-white focus:outline-none focus:ring-1 focus:ring-amber-500">
            </div>
            <div class="grid grid-cols-2 gap-2">
                <div>
                    <label class="block font-medium text-slate-700 dark:text-slate-300 mb-1">Role</label>
                    <select id="editRole" name="role" class="w-full p-2 rounded-lg border border-slate-200 dark:border-slate-700 dark:bg-slate-800 dark:text-white focus:outline-none focus:ring-1 focus:ring-amber-500">
                        <option value="admin">Operations Admin</option>
                        <option value="super_admin">Super Admin</option>
                    </select>
                </div>
                <div>
                    <label class="block font-medium text-slate-700 dark:text-slate-300 mb-1">Status</label>
                    <select id="editStatus" name="status" class="w-full p-2 rounded-lg border border-slate-200 dark:border-slate-700 dark:bg-slate-800 dark:text-white focus:outline-none focus:ring-1 focus:ring-amber-500">
                        <option value="active">Active</option>
                        <option value="inactive">Inactive</option>
                    </select>
                </div>
            </div>

            <div class="flex items-center justify-end gap-2 pt-2 border-t border-slate-100 dark:border-slate-800">
                <button type="button" onclick="document.getElementById('editAdminModal').classList.add('hidden')" class="px-3 py-1.5 rounded-lg border border-slate-200 dark:border-slate-700 text-slate-600 dark:text-slate-400 font-semibold">
                    Cancel
                </button>
                <button type="submit" class="px-3.5 py-1.5 rounded-lg bg-slate-900 dark:bg-amber-500 text-white dark:text-slate-950 font-bold shadow-dropx">
                    Save Changes
                </button>
            </div>
        </form>
    </div>
</div>

@endsection

@section('scripts')
<script>
    function openEditAdminModal(admin) {
        document.getElementById('editName').value = admin.name;
        document.getElementById('editEmail').value = admin.email;
        document.getElementById('editPhone').value = admin.phone || '';
        document.getElementById('editRole').value = admin.role;
        document.getElementById('editStatus').value = admin.status;
        document.getElementById('editAdminForm').action = '/admin/admins/' + admin.id + '/update';
        document.getElementById('editAdminModal').classList.remove('hidden');
    }
</script>
@endsection
