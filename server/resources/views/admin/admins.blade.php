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
                        <th class="py-3 px-4">Action Permissions</th>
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
                                @if($admin->role === 'super_admin')
                                    <span class="px-2 py-0.5 rounded-md text-[10px] font-bold bg-amber-50 dark:bg-amber-950/40 text-amber-700 dark:text-amber-400 border border-amber-200 dark:border-amber-800">
                                        All Menus (Full Action)
                                    </span>
                                @else
                                    @php
                                        $perms = is_array($admin->permissions) ? $admin->permissions : json_decode($admin->permissions ?? '[]', true);
                                    @endphp
                                    @if(empty($perms))
                                        <span class="px-2 py-0.5 rounded-md text-[10px] font-medium bg-slate-100 dark:bg-slate-800 text-slate-500">
                                            View Only (No Actions)
                                        </span>
                                    @else
                                        <div class="flex flex-wrap gap-1 max-w-xs">
                                            @foreach($perms as $p)
                                                <span class="px-1.5 py-0.5 rounded text-[9.5px] font-semibold bg-emerald-50 dark:bg-emerald-950/40 text-emerald-700 dark:text-emerald-300 border border-emerald-200 dark:border-emerald-800">
                                                    {{ ucfirst($p) }}
                                                </span>
                                            @endforeach
                                        </div>
                                    @endif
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
<div id="createAdminModal" class="fixed inset-0 bg-slate-900/50 backdrop-blur-xs z-50 hidden flex items-center justify-center p-3 sm:p-4">
    <div class="bg-white dark:bg-slate-900 rounded-3xl max-w-lg w-full max-h-[92vh] flex flex-col p-5 shadow-2xl border border-slate-200 dark:border-slate-800 animate-in fade-in zoom-in-95 duration-200">
        <div class="flex items-center justify-between border-b border-slate-100 dark:border-slate-800 pb-2.5 shrink-0">
            <h3 class="font-extrabold text-sm text-slate-900 dark:text-white">Create Admin Account</h3>
            <button onclick="document.getElementById('createAdminModal').classList.add('hidden')" class="w-6 h-6 rounded-lg text-slate-400 hover:text-slate-600 flex items-center justify-center">
                <i class="fa-solid fa-xmark text-xs"></i>
            </button>
        </div>

        <form action="{{ url('/admin/admins') }}" method="POST" class="flex flex-col flex-1 overflow-hidden mt-2 text-xs">
            @csrf

            <div class="overflow-y-auto pr-1.5 space-y-3 flex-1">
                <div class="grid grid-cols-1 sm:grid-cols-2 gap-2.5">
                    <div>
                        <label class="block font-semibold text-slate-700 dark:text-slate-300 mb-1">Full Name *</label>
                        <input type="text" name="name" required placeholder="Enter full name" class="w-full p-2 rounded-xl border border-slate-200 dark:border-slate-700 dark:bg-slate-800 dark:text-white focus:outline-none focus:ring-1 focus:ring-amber-500">
                    </div>
                    <div>
                        <label class="block font-semibold text-slate-700 dark:text-slate-300 mb-1">Email Address *</label>
                        <input type="email" name="email" required placeholder="Enter email" class="w-full p-2 rounded-xl border border-slate-200 dark:border-slate-700 dark:bg-slate-800 dark:text-white focus:outline-none focus:ring-1 focus:ring-amber-500">
                    </div>
                </div>

                <div class="grid grid-cols-1 sm:grid-cols-2 gap-2.5">
                    <div>
                        <label class="block font-semibold text-slate-700 dark:text-slate-300 mb-1">Mobile Number</label>
                        <input type="text" name="phone" placeholder="e.g. 9840123456" class="w-full p-2 rounded-xl border border-slate-200 dark:border-slate-700 dark:bg-slate-800 dark:text-white focus:outline-none focus:ring-1 focus:ring-amber-500">
                    </div>
                    <div>
                        <label class="block font-semibold text-slate-700 dark:text-slate-300 mb-1">Password * (Min 6)</label>
                        <input type="password" name="password" required placeholder="Create password" class="w-full p-2 rounded-xl border border-slate-200 dark:border-slate-700 dark:bg-slate-800 dark:text-white focus:outline-none focus:ring-1 focus:ring-amber-500">
                    </div>
                </div>

                <div class="grid grid-cols-2 gap-2.5">
                    <div>
                        <label class="block font-semibold text-slate-700 dark:text-slate-300 mb-1">Role *</label>
                        <select name="role" id="createRoleSelect" onchange="togglePermissionsByRole(this.value, 'create')" class="w-full p-2 rounded-xl border border-slate-200 dark:border-slate-700 dark:bg-slate-800 dark:text-white focus:outline-none focus:ring-1 focus:ring-amber-500">
                            <option value="admin">Operations Admin</option>
                            <option value="super_admin">Super Admin (All Actions)</option>
                        </select>
                    </div>
                    <div>
                        <label class="block font-semibold text-slate-700 dark:text-slate-300 mb-1">Status</label>
                        <select name="status" class="w-full p-2 rounded-xl border border-slate-200 dark:border-slate-700 dark:bg-slate-800 dark:text-white focus:outline-none focus:ring-1 focus:ring-amber-500">
                            <option value="active">Active</option>
                            <option value="inactive">Inactive</option>
                        </select>
                    </div>
                </div>

                <!-- Action Permissions Checkboxes (Point 5) -->
                <div class="pt-2 border-t border-slate-100 dark:border-slate-800">
                    <div class="flex items-center justify-between mb-1">
                        <label class="block font-bold text-slate-900 dark:text-white">
                            Action Permissions (Edit, Add, Delete செய்ய அனுமதி)
                        </label>
                        <span class="text-[10px] text-amber-600 dark:text-amber-400 font-semibold">Tick to grant Action access</span>
                    </div>
                    <p class="text-[10.5px] text-slate-400 mb-2 leading-relaxed">
                        தேர்வு செய்யப்படும் மெனுக்களில் மட்டுமே இந்த Admin பயனரால் Edit / Add / Delete செய்ய முடியும். மற்ற மெனுக்களில் பார்வையிட மட்டுமே முடியும்.
                    </p>

                    <div id="createPermsContainer" class="grid grid-cols-2 gap-2 p-2.5 rounded-xl bg-slate-50 dark:bg-slate-800/60 border border-slate-200 dark:border-slate-700">
                        <label class="flex items-center gap-2 cursor-pointer p-1 rounded-lg hover:bg-slate-100 dark:hover:bg-slate-700">
                            <input type="checkbox" name="permissions[]" value="rides" class="perm-create rounded text-amber-500 focus:ring-amber-500">
                            <span class="font-medium text-slate-700 dark:text-slate-300">Trips & Rides</span>
                        </label>
                        <label class="flex items-center gap-2 cursor-pointer p-1 rounded-lg hover:bg-slate-100 dark:hover:bg-slate-700">
                            <input type="checkbox" name="permissions[]" value="drivers" class="perm-create rounded text-amber-500 focus:ring-amber-500">
                            <span class="font-medium text-slate-700 dark:text-slate-300">Drivers Onboarding</span>
                        </label>
                        <label class="flex items-center gap-2 cursor-pointer p-1 rounded-lg hover:bg-slate-100 dark:hover:bg-slate-700">
                            <input type="checkbox" name="permissions[]" value="users" class="perm-create rounded text-amber-500 focus:ring-amber-500">
                            <span class="font-medium text-slate-700 dark:text-slate-300">Users Management</span>
                        </label>
                        <label class="flex items-center gap-2 cursor-pointer p-1 rounded-lg hover:bg-slate-100 dark:hover:bg-slate-700">
                            <input type="checkbox" name="permissions[]" value="fares" class="perm-create rounded text-amber-500 focus:ring-amber-500">
                            <span class="font-medium text-slate-700 dark:text-slate-300">Fares & Rentals</span>
                        </label>
                        <label class="flex items-center gap-2 cursor-pointer p-1 rounded-lg hover:bg-slate-100 dark:hover:bg-slate-700">
                            <input type="checkbox" name="permissions[]" value="banners" class="perm-create rounded text-amber-500 focus:ring-amber-500">
                            <span class="font-medium text-slate-700 dark:text-slate-300">App Banners</span>
                        </label>
                        <label class="flex items-center gap-2 cursor-pointer p-1 rounded-lg hover:bg-slate-100 dark:hover:bg-slate-700">
                            <input type="checkbox" name="permissions[]" value="notifications" class="perm-create rounded text-amber-500 focus:ring-amber-500">
                            <span class="font-medium text-slate-700 dark:text-slate-300">Push Notifications</span>
                        </label>
                        <label class="flex items-center gap-2 cursor-pointer p-1 rounded-lg hover:bg-slate-100 dark:hover:bg-slate-700">
                            <input type="checkbox" name="permissions[]" value="promotions" class="perm-create rounded text-amber-500 focus:ring-amber-500">
                            <span class="font-medium text-slate-700 dark:text-slate-300">Promo Coupons</span>
                        </label>
                        <label class="flex items-center gap-2 cursor-pointer p-1 rounded-lg hover:bg-slate-100 dark:hover:bg-slate-700">
                            <input type="checkbox" name="permissions[]" value="admins" class="perm-create rounded text-amber-500 focus:ring-amber-500">
                            <span class="font-medium text-slate-700 dark:text-slate-300">Admin Management</span>
                        </label>
                    </div>
                </div>
            </div>

            <div class="flex items-center justify-end gap-2 pt-3 mt-2 border-t border-slate-100 dark:border-slate-800 shrink-0">
                <button type="button" onclick="document.getElementById('createAdminModal').classList.add('hidden')" class="px-3.5 py-2 rounded-xl border border-slate-200 dark:border-slate-700 text-slate-600 dark:text-slate-400 font-semibold">
                    Cancel
                </button>
                <button type="submit" class="px-4 py-2 rounded-xl bg-slate-900 dark:bg-amber-500 text-white dark:text-slate-950 font-bold shadow-dropx">
                    Create Admin Account
                </button>
            </div>
        </form>
    </div>
</div>

<!-- EDIT ADMIN MODAL -->
<div id="editAdminModal" class="fixed inset-0 bg-slate-900/50 backdrop-blur-xs z-50 hidden flex items-center justify-center p-3 sm:p-4">
    <div class="bg-white dark:bg-slate-900 rounded-3xl max-w-lg w-full max-h-[92vh] flex flex-col p-5 shadow-2xl border border-slate-200 dark:border-slate-800 animate-in fade-in zoom-in-95 duration-200">
        <div class="flex items-center justify-between border-b border-slate-100 dark:border-slate-800 pb-2.5 shrink-0">
            <h3 class="font-extrabold text-sm text-slate-900 dark:text-white">Edit Admin Account</h3>
            <button onclick="document.getElementById('editAdminModal').classList.add('hidden')" class="w-6 h-6 rounded-lg text-slate-400 hover:text-slate-600 flex items-center justify-center">
                <i class="fa-solid fa-xmark text-xs"></i>
            </button>
        </div>

        <form id="editAdminForm" method="POST" action="" class="flex flex-col flex-1 overflow-hidden mt-2 text-xs">
            @csrf

            <div class="overflow-y-auto pr-1.5 space-y-3 flex-1">
                <div class="grid grid-cols-1 sm:grid-cols-2 gap-2.5">
                    <div>
                        <label class="block font-semibold text-slate-700 dark:text-slate-300 mb-1">Full Name</label>
                        <input type="text" id="editName" name="name" required class="w-full p-2 rounded-xl border border-slate-200 dark:border-slate-700 dark:bg-slate-800 dark:text-white focus:outline-none focus:ring-1 focus:ring-amber-500">
                    </div>
                    <div>
                        <label class="block font-semibold text-slate-700 dark:text-slate-300 mb-1">Email Address</label>
                        <input type="email" id="editEmail" name="email" required class="w-full p-2 rounded-xl border border-slate-200 dark:border-slate-700 dark:bg-slate-800 dark:text-white focus:outline-none focus:ring-1 focus:ring-amber-500">
                    </div>
                </div>

                <div class="grid grid-cols-1 sm:grid-cols-2 gap-2.5">
                    <div>
                        <label class="block font-semibold text-slate-700 dark:text-slate-300 mb-1">Mobile Number</label>
                        <input type="text" id="editPhone" name="phone" class="w-full p-2 rounded-xl border border-slate-200 dark:border-slate-700 dark:bg-slate-800 dark:text-white focus:outline-none focus:ring-1 focus:ring-amber-500">
                    </div>
                    <div>
                        <label class="block font-semibold text-slate-700 dark:text-slate-300 mb-1">New Password (Leave blank to keep current)</label>
                        <input type="password" name="password" placeholder="Leave blank to keep" class="w-full p-2 rounded-xl border border-slate-200 dark:border-slate-700 dark:bg-slate-800 dark:text-white focus:outline-none focus:ring-1 focus:ring-amber-500">
                    </div>
                </div>

                <div class="grid grid-cols-2 gap-2.5">
                    <div>
                        <label class="block font-semibold text-slate-700 dark:text-slate-300 mb-1">Role</label>
                        <select id="editRole" name="role" onchange="togglePermissionsByRole(this.value, 'edit')" class="w-full p-2 rounded-xl border border-slate-200 dark:border-slate-700 dark:bg-slate-800 dark:text-white focus:outline-none focus:ring-1 focus:ring-amber-500">
                            <option value="admin">Operations Admin</option>
                            <option value="super_admin">Super Admin (All Actions)</option>
                        </select>
                    </div>
                    <div>
                        <label class="block font-semibold text-slate-700 dark:text-slate-300 mb-1">Status</label>
                        <select id="editStatus" name="status" class="w-full p-2 rounded-xl border border-slate-200 dark:border-slate-700 dark:bg-slate-800 dark:text-white focus:outline-none focus:ring-1 focus:ring-amber-500">
                            <option value="active">Active</option>
                            <option value="inactive">Inactive</option>
                        </select>
                    </div>
                </div>

                <!-- Action Permissions Checkboxes (Point 5) -->
                <div class="pt-2 border-t border-slate-100 dark:border-slate-800">
                    <div class="flex items-center justify-between mb-1">
                        <label class="block font-bold text-slate-900 dark:text-white">
                            Action Permissions (Edit, Add, Delete செய்ய அனுமதி)
                        </label>
                        <span class="text-[10px] text-amber-600 dark:text-amber-400 font-semibold">Tick to grant Action access</span>
                    </div>
                    <p class="text-[10.5px] text-slate-400 mb-2 leading-relaxed">
                        தேர்வு செய்யப்படும் மெனுக்களில் மட்டுமே இந்த Admin பயனரால் Edit / Add / Delete செய்ய முடியும். மற்ற மெனுக்களில் பார்வையிட மட்டுமே முடியும்.
                    </p>

                    <div id="editPermsContainer" class="grid grid-cols-2 gap-2 p-2.5 rounded-xl bg-slate-50 dark:bg-slate-800/60 border border-slate-200 dark:border-slate-700">
                        <label class="flex items-center gap-2 cursor-pointer p-1 rounded-lg hover:bg-slate-100 dark:hover:bg-slate-700">
                            <input type="checkbox" id="edit_perm_rides" name="permissions[]" value="rides" class="perm-edit rounded text-amber-500 focus:ring-amber-500">
                            <span class="font-medium text-slate-700 dark:text-slate-300">Trips & Rides</span>
                        </label>
                        <label class="flex items-center gap-2 cursor-pointer p-1 rounded-lg hover:bg-slate-100 dark:hover:bg-slate-700">
                            <input type="checkbox" id="edit_perm_drivers" name="permissions[]" value="drivers" class="perm-edit rounded text-amber-500 focus:ring-amber-500">
                            <span class="font-medium text-slate-700 dark:text-slate-300">Drivers Onboarding</span>
                        </label>
                        <label class="flex items-center gap-2 cursor-pointer p-1 rounded-lg hover:bg-slate-100 dark:hover:bg-slate-700">
                            <input type="checkbox" id="edit_perm_users" name="permissions[]" value="users" class="perm-edit rounded text-amber-500 focus:ring-amber-500">
                            <span class="font-medium text-slate-700 dark:text-slate-300">Users Management</span>
                        </label>
                        <label class="flex items-center gap-2 cursor-pointer p-1 rounded-lg hover:bg-slate-100 dark:hover:bg-slate-700">
                            <input type="checkbox" id="edit_perm_fares" name="permissions[]" value="fares" class="perm-edit rounded text-amber-500 focus:ring-amber-500">
                            <span class="font-medium text-slate-700 dark:text-slate-300">Fares & Rentals</span>
                        </label>
                        <label class="flex items-center gap-2 cursor-pointer p-1 rounded-lg hover:bg-slate-100 dark:hover:bg-slate-700">
                            <input type="checkbox" id="edit_perm_banners" name="permissions[]" value="banners" class="perm-edit rounded text-amber-500 focus:ring-amber-500">
                            <span class="font-medium text-slate-700 dark:text-slate-300">App Banners</span>
                        </label>
                        <label class="flex items-center gap-2 cursor-pointer p-1 rounded-lg hover:bg-slate-100 dark:hover:bg-slate-700">
                            <input type="checkbox" id="edit_perm_notifications" name="permissions[]" value="notifications" class="perm-edit rounded text-amber-500 focus:ring-amber-500">
                            <span class="font-medium text-slate-700 dark:text-slate-300">Push Notifications</span>
                        </label>
                        <label class="flex items-center gap-2 cursor-pointer p-1 rounded-lg hover:bg-slate-100 dark:hover:bg-slate-700">
                            <input type="checkbox" id="edit_perm_promotions" name="permissions[]" value="promotions" class="perm-edit rounded text-amber-500 focus:ring-amber-500">
                            <span class="font-medium text-slate-700 dark:text-slate-300">Promo Coupons</span>
                        </label>
                        <label class="flex items-center gap-2 cursor-pointer p-1 rounded-lg hover:bg-slate-100 dark:hover:bg-slate-700">
                            <input type="checkbox" id="edit_perm_admins" name="permissions[]" value="admins" class="perm-edit rounded text-amber-500 focus:ring-amber-500">
                            <span class="font-medium text-slate-700 dark:text-slate-300">Admin Management</span>
                        </label>
                    </div>
                </div>
            </div>

            <div class="flex items-center justify-end gap-2 pt-3 mt-2 border-t border-slate-100 dark:border-slate-800 shrink-0">
                <button type="button" onclick="document.getElementById('editAdminModal').classList.add('hidden')" class="px-3.5 py-2 rounded-xl border border-slate-200 dark:border-slate-700 text-slate-600 dark:text-slate-400 font-semibold">
                    Cancel
                </button>
                <button type="submit" class="px-4 py-2 rounded-xl bg-slate-900 dark:bg-amber-500 text-white dark:text-slate-950 font-bold shadow-dropx">
                    Save Changes
                </button>
            </div>
        </form>
    </div>
</div>

@endsection

@section('scripts')
<script>
    function togglePermissionsByRole(role, mode) {
        const cls = mode === 'create' ? '.perm-create' : '.perm-edit';
        const boxes = document.querySelectorAll(cls);
        if (role === 'super_admin') {
            boxes.forEach(b => {
                b.checked = true;
                b.disabled = true;
            });
        } else {
            boxes.forEach(b => {
                b.disabled = false;
            });
        }
    }

    function openEditAdminModal(admin) {
        document.getElementById('editName').value = admin.name;
        document.getElementById('editEmail').value = admin.email;
        document.getElementById('editPhone').value = admin.phone || '';
        document.getElementById('editRole').value = admin.role;
        document.getElementById('editStatus').value = admin.status;
        document.getElementById('editAdminForm').action = '/admin/admins/' + admin.id + '/update';

        // Populate Permissions
        let perms = admin.permissions;
        if (typeof perms === 'string') {
            try { perms = JSON.parse(perms); } catch(e) { perms = []; }
        }
        if (!Array.isArray(perms)) {
            perms = [];
        }

        const isSuper = admin.role === 'super_admin';
        const modules = ['rides', 'drivers', 'users', 'fares', 'banners', 'notifications', 'promotions', 'admins'];
        modules.forEach(m => {
            const cb = document.getElementById('edit_perm_' + m);
            if (cb) {
                cb.checked = isSuper || perms.includes(m);
                cb.disabled = isSuper;
            }
        });

        document.getElementById('editAdminModal').classList.remove('hidden');
    }
</script>
@endsection
