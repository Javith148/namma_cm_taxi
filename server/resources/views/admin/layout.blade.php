<!DOCTYPE html>
<html lang="en" class="h-full">
<head>
    <meta charset="UTF-8">
    <meta name="viewport" content="width=device-width, initial-scale=1.0">
    <title>@yield('title', 'Dashboard') - Namma Taxi & Driver Admin</title>

    <!-- Tailwind CSS CDN with Dark Mode Support -->
    <script src="https://cdn.tailwindcss.com"></script>
    <script>
        tailwind.config = {
            darkMode: 'class',
            theme: {
                extend: {
                    colors: {
                        brand: {
                            50: '#fffbeb',
                            100: '#fef3c7',
                            200: '#fde68a',
                            500: '#f59e0b',
                            600: '#d97706',
                            700: '#b45309',
                        },
                        slate: {
                            50: '#f8fafc',
                            100: '#f1f5f9',
                            200: '#e2e8f0',
                            300: '#cbd5e1',
                            400: '#94a3b8',
                            500: '#64748b',
                            600: '#475569',
                            700: '#334155',
                            800: '#1e293b',
                            900: '#0f172a',
                            950: '#020617',
                        }
                    },
                    fontFamily: {
                        sans: ['Plus Jakarta Sans', 'Inter', 'sans-serif'],
                    },
                    boxShadow: {
                        'dropx': '0 1px 3px 0 rgba(0, 0, 0, 0.05), 0 1px 2px -1px rgba(0, 0, 0, 0.05)',
                        'dropx-md': '0 4px 6px -1px rgba(0, 0, 0, 0.05), 0 2px 4px -2px rgba(0, 0, 0, 0.05)',
                        'dropx-lg': '0 10px 15px -3px rgba(0, 0, 0, 0.04), 0 4px 6px -4px rgba(0, 0, 0, 0.04)',
                    }
                }
            }
        }
    </script>

    <!-- Google Fonts -->
    <link rel="preconnect" href="https://fonts.googleapis.com">
    <link rel="preconnect" href="https://fonts.gstatic.com" crossorigin>
    <link href="https://fonts.googleapis.com/css2?family=Plus+Jakarta+Sans:wght@400;500;600;700;800&family=Inter:wght@400;500;600;700&display=swap" rel="stylesheet">

    <!-- FontAwesome 6 Icons -->
    <link rel="stylesheet" href="https://cdnjs.cloudflare.com/ajax/libs/font-awesome/6.5.1/css/all.min.css">

    <!-- Chart.js for DropX Analytics -->
    <script src="https://cdn.jsdelivr.net/npm/chart.js"></script>

    <!-- Leaflet CSS & JS for Interactive Zone Map -->
    <link rel="stylesheet" href="https://unpkg.com/leaflet@1.9.4/dist/leaflet.css" />
    <script src="https://unpkg.com/leaflet@1.9.4/dist/leaflet.js"></script>

    <style>
        body {
            font-family: 'Plus Jakarta Sans', 'Inter', sans-serif;
            background-color: #F8FAFC;
            color: #0F172A;
        }
        .dark body {
            background-color: #0B1120;
            color: #F8FAFC;
        }
        .dark .bg-white {
            background-color: #0F172A !important;
            border-color: #1E293B !important;
            color: #F8FAFC !important;
        }
        .dark .bg-slate-50 {
            background-color: #1E293B !important;
            color: #E2E8F0 !important;
        }
        .dark .border-slate-200, .dark .border-slate-100 {
            border-color: #1E293B !important;
        }
        .dark .text-slate-900, .dark .text-slate-800, .dark .text-slate-700 {
            color: #F8FAFC !important;
        }
        .dark .text-slate-500, .dark .text-slate-400 {
            color: #94A3B8 !important;
        }
        /* Custom scrollbar */
        ::-webkit-scrollbar { width: 5px; height: 5px; }
        ::-webkit-scrollbar-track { background: transparent; }
        ::-webkit-scrollbar-thumb { background: #E2E8F0; border-radius: 9999px; }
        ::-webkit-scrollbar-thumb:hover { background: #CBD5E1; }
    </style>
</head>
<body class="min-h-screen flex bg-[#F8FAFC] dark:bg-[#0B1120] transition-colors duration-200">

    <!-- DropX Style Sidebar -->
    <aside id="sidebar" class="w-64 bg-white dark:bg-slate-900 border-r border-slate-200/80 dark:border-slate-800 flex flex-col shrink-0 fixed inset-y-0 left-0 z-30 transition-transform duration-300 -translate-x-full lg:translate-x-0">
        <!-- Brand Logo Area -->
        <div class="h-16 px-6 flex items-center justify-between border-b border-slate-100 dark:border-slate-800">
            <a href="{{ url('/admin') }}" class="flex items-center gap-3">
                <div class="w-9 h-9 rounded-xl bg-gradient-to-br from-amber-500 to-amber-600 flex items-center justify-center text-white shadow-sm shadow-amber-500/20">
                    <i class="fa-solid fa-taxi text-sm"></i>
                </div>
                <div>
                    <div class="flex items-center gap-1.5">
                        <span class="font-extrabold text-base tracking-tight text-slate-900 dark:text-white">Namma<span class="text-amber-500">Taxi</span></span>
                        <span class="text-[9px] font-bold px-1.5 py-0.2 rounded bg-slate-100 dark:bg-slate-800 text-slate-600 dark:text-slate-300 uppercase border border-slate-200 dark:border-slate-700">Admin</span>
                    </div>
                    <p class="text-[10px] text-slate-400 font-medium">Coimbatore Mobility Hub</p>
                </div>
            </a>
            <button onclick="toggleSidebar()" class="lg:hidden text-slate-400 hover:text-slate-600 p-1">
                <i class="fa-solid fa-xmark text-lg"></i>
            </button>
        </div>

        <!-- Navigation Menu -->
        <nav class="flex-1 overflow-y-auto px-3.5 py-4 space-y-6">
            <!-- 1. CORE -->
            <div>
                <p class="px-3 text-[10px] font-bold uppercase tracking-wider text-slate-400 mb-2">Core</p>
                <div class="space-y-1">
                    <a href="{{ url('/admin') }}" class="flex items-center gap-3 px-3 py-2 rounded-lg text-xs font-semibold transition-all {{ request()->is('admin') ? 'bg-amber-500/10 text-amber-700 dark:text-amber-400 font-bold border-l-2 border-amber-500' : 'text-slate-600 dark:text-slate-400 hover:text-slate-900 dark:hover:text-white hover:bg-slate-50 dark:hover:bg-slate-800' }}">
                        <i class="fa-solid fa-grid-2 w-4 text-center text-sm {{ request()->is('admin') ? 'text-amber-600' : 'text-slate-400' }}"></i>
                        <span>Dashboard</span>
                    </a>
                </div>
            </div>

            <!-- 2. TRIPS (PLACED RIGHT AFTER CORE AS REQUESTED IN REQ 10) -->
            <div>
                <p class="px-3 text-[10px] font-bold uppercase tracking-wider text-slate-400 mb-2">Operations</p>
                <div class="space-y-1">
                    <a href="{{ url('/admin/rides') }}" class="flex items-center justify-between px-3 py-2 rounded-lg text-xs font-semibold transition-all {{ request()->is('admin/rides*') ? 'bg-amber-500/10 text-amber-700 dark:text-amber-400 font-bold border-l-2 border-amber-500' : 'text-slate-600 dark:text-slate-400 hover:text-slate-900 dark:hover:text-white hover:bg-slate-50 dark:hover:bg-slate-800' }}">
                        <div class="flex items-center gap-3">
                            <i class="fa-solid fa-route w-4 text-center text-sm {{ request()->is('admin/rides*') ? 'text-amber-600' : 'text-slate-400' }}"></i>
                            <span>Trips</span>
                        </div>
                        <span class="text-[11px] font-medium px-2 py-0.5 rounded-full bg-slate-100 dark:bg-slate-800 text-slate-600 dark:text-slate-400">
                            {{ \App\Models\NammaRide::count() }}
                        </span>
                    </a>
                </div>
            </div>

            <!-- 3. DRIVER PARTNER FLEET (REQ 5) -->
            <div>
                <div class="flex items-center justify-between px-3 mb-2">
                    <p class="text-[10px] font-bold uppercase tracking-wider text-slate-400">Driver Partner Fleet</p>
                    <span class="text-[9px] font-semibold text-slate-400">Driver App</span>
                </div>
                <div class="space-y-1">
                    <a href="{{ url('/admin/drivers') }}" class="flex items-center justify-between px-3 py-2 rounded-lg text-xs font-semibold transition-all {{ request()->is('admin/drivers') && !request()->has('status') ? 'bg-amber-500/10 text-amber-700 dark:text-amber-400 font-bold border-l-2 border-amber-500' : 'text-slate-600 dark:text-slate-400 hover:text-slate-900 dark:hover:text-white hover:bg-slate-50 dark:hover:bg-slate-800' }}">
                        <div class="flex items-center gap-3">
                            <i class="fa-solid fa-users w-4 text-center text-sm {{ request()->is('admin/drivers') && !request()->has('status') ? 'text-amber-600' : 'text-slate-400' }}"></i>
                            <span>All Drivers</span>
                        </div>
                        <span class="text-[11px] font-medium px-2 py-0.5 rounded-full bg-slate-100 dark:bg-slate-800 text-slate-600 dark:text-slate-400">
                            {{ \App\Models\NammaDriverRegister::count() }}
                        </span>
                    </a>

                    <a href="{{ url('/admin/drivers?status=pending') }}" class="flex items-center justify-between px-3 py-2 rounded-lg text-xs font-semibold transition-all {{ request()->get('status') === 'pending' ? 'bg-amber-500/10 text-amber-700 dark:text-amber-400 font-bold border-l-2 border-amber-500' : 'text-slate-600 dark:text-slate-400 hover:text-slate-900 dark:hover:text-white hover:bg-slate-50 dark:hover:bg-slate-800' }}">
                        <div class="flex items-center gap-3">
                            <i class="fa-solid fa-clock-rotate-left w-4 text-center text-sm {{ request()->get('status') === 'pending' ? 'text-amber-600' : 'text-amber-500' }}"></i>
                            <span>Verification Queue</span>
                        </div>
                        @php $pendingCount = \App\Models\NammaDriverRegister::where('account_status', 'pending')->count(); @endphp
                        @if($pendingCount > 0)
                            <span class="text-[10px] font-bold px-2 py-0.5 rounded-full bg-amber-100 text-amber-800 border border-amber-200">
                                {{ $pendingCount }}
                            </span>
                        @endif
                    </a>

                    <a href="{{ url('/admin/drivers?status=approved') }}" class="flex items-center justify-between px-3 py-2 rounded-lg text-xs font-semibold transition-all {{ request()->get('status') === 'approved' ? 'bg-amber-500/10 text-amber-700 dark:text-amber-400 font-bold border-l-2 border-amber-500' : 'text-slate-600 dark:text-slate-400 hover:text-slate-900 dark:hover:text-white hover:bg-slate-50 dark:hover:bg-slate-800' }}">
                        <div class="flex items-center gap-3">
                            <i class="fa-solid fa-circle-check w-4 text-center text-sm {{ request()->get('status') === 'approved' ? 'text-amber-600' : 'text-emerald-500' }}"></i>
                            <span>Approved Partners</span>
                        </div>
                        <span class="text-[11px] font-medium px-2 py-0.5 rounded-full bg-slate-100 dark:bg-slate-800 text-slate-600 dark:text-slate-400">
                            {{ \App\Models\NammaDriverRegister::where('account_status', 'approved')->count() }}
                        </span>
                    </a>
                </div>
            </div>

            <!-- 4. USERS (REQ 9: RENAMED TO USERS) -->
            <div>
                <p class="px-3 text-[10px] font-bold uppercase tracking-wider text-slate-400 mb-2">Customers</p>
                <div class="space-y-1">
                    <a href="{{ url('/admin/users') }}" class="flex items-center justify-between px-3 py-2 rounded-lg text-xs font-semibold transition-all {{ request()->is('admin/users*') ? 'bg-amber-500/10 text-amber-700 dark:text-amber-400 font-bold border-l-2 border-amber-500' : 'text-slate-600 dark:text-slate-400 hover:text-slate-900 dark:hover:text-white hover:bg-slate-50 dark:hover:bg-slate-800' }}">
                        <div class="flex items-center gap-3">
                            <i class="fa-solid fa-user-group w-4 text-center text-sm {{ request()->is('admin/users*') ? 'text-amber-600' : 'text-slate-400' }}"></i>
                            <span>Users</span>
                        </div>
                        <span class="text-[11px] font-medium px-2 py-0.5 rounded-full bg-slate-100 dark:bg-slate-800 text-slate-600 dark:text-slate-400">
                            {{ \App\Models\NammaUserRegister::count() }}
                        </span>
                    </a>
                </div>
            </div>

            <!-- 5. PRICING & ZONE (REQ 12: RENAMED TO ZONE) -->
            <div>
                <p class="px-3 text-[10px] font-bold uppercase tracking-wider text-slate-400 mb-2">Pricing & Zone</p>
                <div class="space-y-1">
                    <a href="{{ url('/admin/fares') }}" class="flex items-center gap-3 px-3 py-2 rounded-lg text-xs font-semibold transition-all {{ request()->is('admin/fares*') ? 'bg-amber-500/10 text-amber-700 dark:text-amber-400 font-bold border-l-2 border-amber-500' : 'text-slate-600 dark:text-slate-400 hover:text-slate-900 dark:hover:text-white hover:bg-slate-50 dark:hover:bg-slate-800' }}">
                        <i class="fa-solid fa-tags w-4 text-center text-sm {{ request()->is('admin/fares*') ? 'text-amber-600' : 'text-slate-400' }}"></i>
                        <span>Pricing & Fares</span>
                    </a>

                    <a href="{{ url('/admin/areas') }}" class="flex items-center gap-3 px-3 py-2 rounded-lg text-xs font-semibold transition-all {{ request()->is('admin/areas*') ? 'bg-amber-500/10 text-amber-700 dark:text-amber-400 font-bold border-l-2 border-amber-500' : 'text-slate-600 dark:text-slate-400 hover:text-slate-900 dark:hover:text-white hover:bg-slate-50 dark:hover:bg-slate-800' }}">
                        <i class="fa-solid fa-map-location-dot w-4 text-center text-sm {{ request()->is('admin/areas*') ? 'text-amber-600' : 'text-slate-400' }}"></i>
                        <span>Zone</span>
                    </a>
                </div>
            </div>

            <!-- 6. PROMOTIONS (REQ 15) -->
            <div>
                <p class="px-3 text-[10px] font-bold uppercase tracking-wider text-slate-400 mb-2">Marketing</p>
                <div class="space-y-1">
                    <a href="{{ url('/admin/promotions') }}" class="flex items-center justify-between px-3 py-2 rounded-lg text-xs font-semibold transition-all {{ request()->is('admin/promotions*') ? 'bg-amber-500/10 text-amber-700 dark:text-amber-400 font-bold border-l-2 border-amber-500' : 'text-slate-600 dark:text-slate-400 hover:text-slate-900 dark:hover:text-white hover:bg-slate-50 dark:hover:bg-slate-800' }}">
                        <div class="flex items-center gap-3">
                            <i class="fa-solid fa-ticket-simple w-4 text-center text-sm {{ request()->is('admin/promotions*') ? 'text-amber-600' : 'text-slate-400' }}"></i>
                            <span>Promotions</span>
                        </div>
                        <span class="text-[11px] font-medium px-2 py-0.5 rounded-full bg-slate-100 dark:bg-slate-800 text-slate-600 dark:text-slate-400">
                            {{ \App\Models\NammaPromotion::count() }}
                        </span>
                    </a>
                </div>
            </div>

            <!-- 7. APP SETTINGS & SUPER ADMIN (REQ 2 & REQ 13) -->
            <div>
                <p class="px-3 text-[10px] font-bold uppercase tracking-wider text-slate-400 mb-2">Settings & Admin</p>
                <div class="space-y-1">
                    <a href="{{ url('/admin/settings/taxi') }}" class="flex items-center gap-3 px-3 py-2 rounded-lg text-xs font-semibold transition-all {{ request()->is('admin/settings/taxi*') ? 'bg-amber-500/10 text-amber-700 dark:text-amber-400 font-bold border-l-2 border-amber-500' : 'text-slate-600 dark:text-slate-400 hover:text-slate-900 dark:hover:text-white hover:bg-slate-50 dark:hover:bg-slate-800' }}">
                        <i class="fa-solid fa-sliders w-4 text-center text-sm {{ request()->is('admin/settings/taxi*') ? 'text-amber-600' : 'text-slate-400' }}"></i>
                        <span>Namma Taxi Settings</span>
                    </a>

                    <a href="{{ url('/admin/settings/driver') }}" class="flex items-center gap-3 px-3 py-2 rounded-lg text-xs font-semibold transition-all {{ request()->is('admin/settings/driver*') ? 'bg-amber-500/10 text-amber-700 dark:text-amber-400 font-bold border-l-2 border-amber-500' : 'text-slate-600 dark:text-slate-400 hover:text-slate-900 dark:hover:text-white hover:bg-slate-50 dark:hover:bg-slate-800' }}">
                        <i class="fa-solid fa-gears w-4 text-center text-sm {{ request()->is('admin/settings/driver*') ? 'text-amber-600' : 'text-slate-400' }}"></i>
                        <span>Namma Driver Settings</span>
                    </a>

                    <a href="{{ url('/admin/admins') }}" class="flex items-center gap-3 px-3 py-2 rounded-lg text-xs font-semibold transition-all {{ request()->is('admin/admins*') ? 'bg-amber-500/10 text-amber-700 dark:text-amber-400 font-bold border-l-2 border-amber-500' : 'text-slate-600 dark:text-slate-400 hover:text-slate-900 dark:hover:text-white hover:bg-slate-50 dark:hover:bg-slate-800' }}">
                        <i class="fa-solid fa-user-shield w-4 text-center text-sm {{ request()->is('admin/admins*') ? 'text-amber-600' : 'text-slate-400' }}"></i>
                        <span>Admin Management</span>
                    </a>
                </div>
            </div>
        </nav>
        <!-- (REQ 4: Admin Manager MySQL Online container removed completely from sidebar!) -->
    </aside>

    <!-- Backdrop for Mobile -->
    <div id="sidebarBackdrop" onclick="toggleSidebar()" class="fixed inset-0 bg-slate-900/30 backdrop-blur-sm z-20 hidden lg:hidden"></div>

    <!-- Main Content Area -->
    <div class="flex-1 flex flex-col min-w-0 lg:pl-64">

        <!-- Top Header Navigation (REQ 3: Live Time, Dark Theme, Profile, Push Notification) -->
        <header class="h-16 bg-white/90 dark:bg-slate-900/90 backdrop-blur-md border-b border-slate-200/80 dark:border-slate-800 px-4 sm:px-6 sticky top-0 z-20 flex items-center justify-between">
            <!-- Left: Toggle & Page Title -->
            <div class="flex items-center gap-3">
                <button onclick="toggleSidebar()" class="lg:hidden p-2 rounded-lg text-slate-500 hover:bg-slate-100 dark:hover:bg-slate-800">
                    <i class="fa-solid fa-bars text-sm"></i>
                </button>
                <h1 class="text-base sm:text-lg font-bold text-slate-900 dark:text-white tracking-tight">
                    @yield('page_title', 'Dashboard')
                </h1>
            </div>

            <!-- Right: Dark Mode, Live Time, Push Notification, Profile (REQ 3 & 14) -->
            <div class="flex items-center gap-3">
                <!-- Current Time & Day (REQ 3) -->
                <div class="hidden sm:flex items-center gap-2 px-3 py-1.5 rounded-lg bg-slate-100 dark:bg-slate-800 border border-slate-200 dark:border-slate-700 text-xs text-slate-700 dark:text-slate-300 font-semibold">
                    <i class="fa-regular fa-clock text-amber-500"></i>
                    <span id="liveClock">Loading time...</span>
                </div>

                <!-- Dark Theme Toggle (REQ 3) -->
                <button onclick="toggleDarkMode()" class="p-2 rounded-lg text-slate-500 hover:text-slate-700 dark:text-slate-400 dark:hover:text-white hover:bg-slate-100 dark:hover:bg-slate-800 transition-colors" title="Toggle Dark / Light Mode">
                    <i id="themeIcon" class="fa-regular fa-moon text-sm"></i>
                </button>

                <!-- Push Notification Modal Trigger (REQ 14) -->
                <button onclick="document.getElementById('pushNotificationModal').classList.remove('hidden')" class="p-2 rounded-lg text-slate-500 hover:text-amber-600 dark:text-slate-400 dark:hover:text-amber-400 hover:bg-slate-100 dark:hover:bg-slate-800 transition-colors relative" title="Broadcast Push Notification">
                    <i class="fa-solid fa-bullhorn text-sm"></i>
                    <span class="absolute top-1.5 right-1.5 w-1.5 h-1.5 rounded-full bg-amber-500"></span>
                </button>

                <div class="h-5 w-px bg-slate-200 dark:bg-slate-700"></div>

                <!-- User Profile Dropdown (REQ 3) -->
                <div class="relative" id="profileDropdownContainer">
                    <button onclick="toggleProfileDropdown()" class="flex items-center gap-2 p-1 rounded-lg hover:bg-slate-100 dark:hover:bg-slate-800 transition-colors">
                        <div class="w-8 h-8 rounded-lg bg-amber-500 text-slate-950 font-bold text-xs flex items-center justify-center shadow-dropx">
                            {{ substr(session('admin_name', $currentAdmin->name ?? 'AD'), 0, 2) }}
                        </div>
                        <div class="hidden md:block text-left">
                            <p class="text-xs font-bold text-slate-900 dark:text-white leading-tight">
                                {{ $currentAdmin->name ?? 'Super Admin' }}
                            </p>
                            <p class="text-[10px] text-slate-400 font-medium capitalize">
                                {{ str_replace('_', ' ', $currentAdmin->role ?? 'super_admin') }}
                            </p>
                        </div>
                        <i class="fa-solid fa-chevron-down text-[10px] text-slate-400 hidden md:block ml-1"></i>
                    </button>

                    <!-- Dropdown Menu -->
                    <div id="profileDropdown" class="hidden absolute right-0 mt-2 w-48 bg-white dark:bg-slate-900 rounded-2xl shadow-dropx-lg border border-slate-200 dark:border-slate-800 py-1.5 text-xs z-50">
                        <div class="px-3.5 py-2 border-b border-slate-100 dark:border-slate-800">
                            <p class="font-bold text-slate-900 dark:text-white">{{ $currentAdmin->name ?? 'Admin' }}</p>
                            <p class="text-[10px] text-slate-400 truncate">{{ $currentAdmin->email ?? 'admin@nammataxi.com' }}</p>
                        </div>
                        <a href="{{ url('/admin/admins') }}" class="flex items-center gap-2.5 px-3.5 py-2 text-slate-700 dark:text-slate-300 hover:bg-slate-50 dark:hover:bg-slate-800">
                            <i class="fa-solid fa-user-shield text-slate-400"></i> Admin Team
                        </a>
                        <a href="{{ url('/admin/settings/taxi') }}" class="flex items-center gap-2.5 px-3.5 py-2 text-slate-700 dark:text-slate-300 hover:bg-slate-50 dark:hover:bg-slate-800">
                            <i class="fa-solid fa-sliders text-slate-400"></i> Settings
                        </a>
                        <div class="border-t border-slate-100 dark:border-slate-800 my-1"></div>
                        <a href="{{ url('/admin/logout') }}" class="flex items-center gap-2.5 px-3.5 py-2 text-red-600 hover:bg-red-50 dark:hover:bg-red-950/30 font-semibold">
                            <i class="fa-solid fa-arrow-right-from-bracket"></i> Sign Out
                        </a>
                    </div>
                </div>
            </div>
        </header>

        <!-- Flash Messages -->
        <div class="px-4 sm:px-6 pt-4">
            @if(session('success'))
                <div class="p-3.5 mb-3 rounded-xl bg-emerald-50 dark:bg-emerald-950/30 border border-emerald-200 dark:border-emerald-800 text-emerald-800 dark:text-emerald-300 flex items-center justify-between text-xs font-medium shadow-dropx">
                    <div class="flex items-center gap-2.5">
                        <i class="fa-solid fa-circle-check text-emerald-600 text-sm"></i>
                        <span>{{ session('success') }}</span>
                    </div>
                    <button onclick="this.parentElement.remove()" class="text-emerald-500 hover:text-emerald-800 p-1">
                        <i class="fa-solid fa-xmark"></i>
                    </button>
                </div>
            @endif

            @if(session('warning'))
                <div class="p-3.5 mb-3 rounded-xl bg-amber-50 dark:bg-amber-950/30 border border-amber-200 dark:border-amber-800 text-amber-800 dark:text-amber-300 flex items-center justify-between text-xs font-medium shadow-dropx">
                    <div class="flex items-center gap-2.5">
                        <i class="fa-solid fa-triangle-exclamation text-amber-600 text-sm"></i>
                        <span>{{ session('warning') }}</span>
                    </div>
                    <button onclick="this.parentElement.remove()" class="text-amber-500 hover:text-amber-800 p-1">
                        <i class="fa-solid fa-xmark"></i>
                    </button>
                </div>
            @endif

            @if(session('error'))
                <div class="p-3.5 mb-3 rounded-xl bg-red-50 dark:bg-red-950/30 border border-red-200 dark:border-red-800 text-red-800 dark:text-red-300 flex items-center justify-between text-xs font-medium shadow-dropx">
                    <div class="flex items-center gap-2.5">
                        <i class="fa-solid fa-circle-exclamation text-red-600 text-sm"></i>
                        <span>{{ session('error') }}</span>
                    </div>
                    <button onclick="this.parentElement.remove()" class="text-red-500 hover:text-red-800 p-1">
                        <i class="fa-solid fa-xmark"></i>
                    </button>
                </div>
            @endif
        </div>

        <!-- Page Main Canvas -->
        <main class="flex-1 p-4 sm:p-6">
            @yield('content')
        </main>

        <!-- Clean Footer -->
        <footer class="bg-white dark:bg-slate-900 border-t border-slate-200/80 dark:border-slate-800 px-6 py-4 text-xs text-slate-500 dark:text-slate-400 flex flex-col sm:flex-row items-center justify-between gap-2">
            <p>© 2026 <strong>Namma Taxi & Driver Operations</strong>. Coimbatore, Tamil Nadu.</p>
            <div class="flex items-center gap-3 text-[11px]">
                <span class="text-emerald-600 font-semibold"><i class="fa-solid fa-circle text-[7px] mr-1"></i>2-Day JWT Active</span>
                <span>•</span>
                <span>Driver App v1.0</span>
                <span>•</span>
                <span>User App v1.0</span>
            </div>
        </footer>
    </div>

    <!-- PUSH NOTIFICATION MODAL (REQ 14) -->
    <div id="pushNotificationModal" class="fixed inset-0 bg-slate-900/40 backdrop-blur-sm z-50 hidden flex items-center justify-center p-4">
        <div class="bg-white dark:bg-slate-900 rounded-2xl max-w-md w-full shadow-dropx-lg border border-slate-200 dark:border-slate-800 p-6 space-y-4">
            <div class="flex items-center justify-between border-b border-slate-100 dark:border-slate-800 pb-3">
                <div class="flex items-center gap-2.5">
                    <div class="w-8 h-8 rounded-lg bg-amber-500 text-slate-950 font-bold flex items-center justify-center">
                        <i class="fa-solid fa-paper-plane text-xs"></i>
                    </div>
                    <div>
                        <h3 class="font-bold text-sm text-slate-900 dark:text-white">Broadcast Push Notification</h3>
                        <p class="text-[11px] text-slate-400">Send instant alerts to mobile apps</p>
                    </div>
                </div>
                <button onclick="document.getElementById('pushNotificationModal').classList.add('hidden')" class="w-6 h-6 rounded-lg text-slate-400 hover:text-slate-600 flex items-center justify-center">
                    <i class="fa-solid fa-xmark text-xs"></i>
                </button>
            </div>

            <form action="{{ url('/admin/notifications/push') }}" method="POST" class="space-y-3 text-xs">
                @csrf
                <div>
                    <label class="block font-semibold text-slate-700 dark:text-slate-300 mb-1">Target Application</label>
                    <select name="target_app" class="w-full p-2.5 rounded-lg border border-slate-200 dark:border-slate-700 dark:bg-slate-800 dark:text-white focus:outline-none focus:ring-1 focus:ring-amber-500">
                        <option value="Both Namma Taxi & Driver Apps">Both Apps (All Users & Drivers)</option>
                        <option value="Namma Taxi (User App)">Namma Taxi (Passenger App Only)</option>
                        <option value="Namma Driver (Driver App)">Namma Driver (Partner App Only)</option>
                    </select>
                </div>

                <div>
                    <label class="block font-semibold text-slate-700 dark:text-slate-300 mb-1">Notification Title</label>
                    <input type="text" name="title" required placeholder="Enter notification title" class="w-full p-2.5 rounded-lg border border-slate-200 dark:border-slate-700 dark:bg-slate-800 dark:text-white focus:outline-none focus:ring-1 focus:ring-amber-500">
                </div>

                <div>
                    <label class="block font-semibold text-slate-700 dark:text-slate-300 mb-1">Message Content</label>
                    <textarea name="message" rows="3" required placeholder="Enter broadcast message body" class="w-full p-2.5 rounded-lg border border-slate-200 dark:border-slate-700 dark:bg-slate-800 dark:text-white focus:outline-none focus:ring-1 focus:ring-amber-500"></textarea>
                </div>

                <div class="flex items-center justify-end gap-2 pt-2 border-t border-slate-100 dark:border-slate-800">
                    <button type="button" onclick="document.getElementById('pushNotificationModal').classList.add('hidden')" class="px-3.5 py-1.5 rounded-lg border border-slate-200 dark:border-slate-700 text-slate-600 dark:text-slate-400 font-semibold">
                        Cancel
                    </button>
                    <button type="submit" class="px-4 py-1.5 rounded-lg bg-amber-500 hover:bg-amber-600 text-slate-950 font-bold shadow-dropx">
                        Send Broadcast
                    </button>
                </div>
            </form>
        </div>
    </div>

    <script>
        function toggleSidebar() {
            const sidebar = document.getElementById('sidebar');
            const backdrop = document.getElementById('sidebarBackdrop');
            if (sidebar.classList.contains('-translate-x-full')) {
                sidebar.classList.remove('-translate-x-full');
                backdrop.classList.remove('hidden');
            } else {
                sidebar.classList.add('-translate-x-full');
                backdrop.classList.add('hidden');
            }
        }

        function toggleProfileDropdown() {
            const drop = document.getElementById('profileDropdown');
            drop.classList.toggle('hidden');
        }

        // Close profile dropdown when clicking outside
        window.addEventListener('click', function(e) {
            const container = document.getElementById('profileDropdownContainer');
            const drop = document.getElementById('profileDropdown');
            if (container && !container.contains(e.target)) {
                drop.classList.add('hidden');
            }
        });

        // Dark Mode Toggle & Persistence (REQ 3)
        function toggleDarkMode() {
            document.documentElement.classList.toggle('dark');
            const isDark = document.documentElement.classList.contains('dark');
            localStorage.setItem('namma_theme', isDark ? 'dark' : 'light');
            updateThemeIcon(isDark);
        }

        function updateThemeIcon(isDark) {
            const icon = document.getElementById('themeIcon');
            if (icon) {
                icon.className = isDark ? 'fa-solid fa-sun text-amber-400 text-sm' : 'fa-regular fa-moon text-slate-500 text-sm';
            }
        }

        // Init Dark Mode from localStorage
        if (localStorage.getItem('namma_theme') === 'dark' || (!('namma_theme' in localStorage) && window.matchMedia('(prefers-color-scheme: dark)').matches)) {
            document.documentElement.classList.add('dark');
            updateThemeIcon(true);
        } else {
            document.documentElement.classList.remove('dark');
            updateThemeIcon(false);
        }

        // Live Clock (REQ 3)
        function updateLiveClock() {
            const now = new Date();
            const days = ['Sun', 'Mon', 'Tue', 'Wed', 'Thu', 'Fri', 'Sat'];
            const dayName = days[now.getDay()];
            let hours = now.getHours();
            const minutes = String(now.getMinutes()).padStart(2, '0');
            const ampm = hours >= 12 ? 'PM' : 'AM';
            hours = hours % 12;
            hours = hours ? hours : 12; // 0 becomes 12
            const timeStr = dayName + ', ' + String(hours).padStart(2, '0') + ':' + minutes + ' ' + ampm;
            const el = document.getElementById('liveClock');
            if (el) el.innerText = timeStr;
        }
        setInterval(updateLiveClock, 1000);
        updateLiveClock();
    </script>

    @yield('scripts')
</body>
</html>
