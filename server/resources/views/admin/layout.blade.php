<!DOCTYPE html>
<html lang="en" class="h-full">
<head>
    <meta charset="UTF-8">
    <meta name="viewport" content="width=device-width, initial-scale=1.0">
    <title>@yield('title', 'Dashboard') - Namma CM Taxi & Driver Admin</title>
    <script>
        (function () {
            var stayLogin = @json((bool) (session('admin_stay_login', false) || request()->cookie('admin_stay_login') === '1'));
            var justLoggedIn = @json((bool) session()->pull('just_logged_in', false));
            if (!stayLogin) {
                if (justLoggedIn) {
                    sessionStorage.setItem('namma_admin_tab_active', '1');
                } else if (!sessionStorage.getItem('namma_admin_tab_active')) {
                    window.location.replace("{{ url('/logout') }}");
                }
            } else {
                sessionStorage.setItem('namma_admin_tab_active', '1');
            }
        })();
    </script>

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
            background: radial-gradient(circle at top left, #FFFBEB 0%, #F8FAFC 50%, #FEF2F2 100%);
            color: #0F172A;
        }
        /* Login-page cohesive card & soft-input aesthetic across all admin views */
        main .bg-white.rounded-2xl,
        main .bg-white.rounded-3xl {
            border-color: rgba(253, 230, 138, 0.75);
            box-shadow: 0 18px 45px -15px rgba(15, 23, 42, 0.08);
            border-radius: 24px;
        }
        main input:not([type="checkbox"]):not([type="radio"]):not([type="file"]):not([type="color"]),
        main select,
        main textarea {
            background-color: #F4F5F7;
            border-color: transparent;
            border-radius: 12px;
            transition: all 0.2s ease;
        }
        main input:not([type="checkbox"]):not([type="radio"]):not([type="file"]):not([type="color"]):focus,
        main select:focus,
        main textarea:focus {
            background-color: #FFFFFF;
            border-color: #F59E0B !important;
            box-shadow: 0 0 0 2px rgba(245, 158, 11, 0.3) !important;
            outline: none;
        }
        .soft-input {
            background-color: #F4F5F7;
            transition: all 0.2s ease;
        }
        .soft-input:focus {
            background-color: #FFFFFF;
            box-shadow: 0 0 0 2px rgba(245, 158, 11, 0.35);
        }
        .nav-pill-active {
            background: linear-gradient(90deg, #F59E0B 0%, #EA580C 55%, #DC2626 100%);
            color: #FFFFFF !important;
            box-shadow: 0 8px 20px -6px rgba(220, 38, 38, 0.4);
        }
        .btn-namma-gradient {
            background: linear-gradient(90deg, #F59E0B 0%, #EA580C 55%, #DC2626 100%);
            color: #FFFFFF !important;
            box-shadow: 0 8px 20px -6px rgba(220, 38, 38, 0.35);
        }
        .btn-namma-gradient:hover {
            filter: brightness(1.03);
            box-shadow: 0 10px 24px -6px rgba(220, 38, 38, 0.45);
        }
        /* True Neutral System Dark Theme (Zero Blue Slate Tint) */
        html.dark,
        html.dark body {
            background: #09090B !important;
            color: #FAFAFA !important;
            color-scheme: dark;
        }
        html.dark #sidebar,
        html.dark header,
        html.dark footer,
        html.dark .bg-white,
        html.dark [class*="dark:bg-slate-900"] {
            background-color: #121215 !important;
            border-color: #27272A !important;
            color: #FAFAFA !important;
        }
        html.dark main .bg-white.rounded-2xl,
        html.dark main .bg-white.rounded-3xl {
            border-color: #27272A !important;
            box-shadow: 0 18px 45px -15px rgba(0, 0, 0, 0.7) !important;
        }
        html.dark [class*="dark:bg-slate-800"],
        html.dark .bg-slate-50,
        html.dark .bg-slate-100,
        html.dark .bg-\[\#F4F5F7\],
        html.dark .bg-\[\#FFF4DF\] {
            background-color: #18181B !important;
            color: #E4E4E7 !important;
        }
        html.dark .bg-\[\#FFF4DF\]\/70 {
            background-color: #18181B !important;
        }
        html.dark thead tr {
            background-color: #18181B !important;
            color: #A1A1AA !important;
        }
        html.dark tbody tr:hover {
            background-color: #1F1F24 !important;
        }
        html.dark main input:not([type="checkbox"]):not([type="radio"]):not([type="file"]):not([type="color"]),
        html.dark main select,
        html.dark main textarea,
        html.dark .soft-input {
            background-color: #1C1C21 !important;
            color: #FAFAFA !important;
            border-color: #27272A !important;
        }
        html.dark main input:not([type="checkbox"]):not([type="radio"]):not([type="file"]):not([type="color"]):focus,
        html.dark main select:focus,
        html.dark main textarea:focus,
        html.dark .soft-input:focus {
            background-color: #232329 !important;
            border-color: #F59E0B !important;
        }
        html.dark .border-slate-200,
        html.dark .border-slate-100,
        html.dark .border-amber-100,
        html.dark .border-amber-100\/80,
        html.dark .border-amber-100\/70,
        html.dark .border-amber-200,
        html.dark [class*="dark:border-slate-800"],
        html.dark [class*="dark:border-slate-700"] {
            border-color: #27272A !important;
        }
        html.dark .divide-slate-100 > :not([hidden]) ~ :not([hidden]),
        html.dark [class*="divide-amber-100"] > :not([hidden]) ~ :not([hidden]),
        html.dark [class*="dark:divide-slate-800"] > :not([hidden]) ~ :not([hidden]) {
            border-color: #27272A !important;
        }
        html.dark .text-slate-900,
        html.dark .text-slate-800,
        html.dark .text-slate-700 {
            color: #FAFAFA !important;
        }
        html.dark .text-slate-600,
        html.dark .text-slate-500,
        html.dark .text-slate-400 {
            color: #A1A1AA !important;
        }
        /* Custom scrollbar */
        ::-webkit-scrollbar { width: 5px; height: 5px; }
        ::-webkit-scrollbar-track { background: transparent; }
        ::-webkit-scrollbar-thumb { background: #FCD34D; border-radius: 9999px; }
        html.dark ::-webkit-scrollbar-thumb { background: #3F3F46; }
        ::-webkit-scrollbar-thumb:hover { background: #F59E0B; }
    </style>
</head>
<body class="min-h-screen flex transition-colors duration-200">

    <!-- Login-Theme Harmonized Sidebar (No Section Headings, Exact Requested Order) -->
    <aside id="sidebar" class="w-64 bg-white/95 dark:bg-zinc-950 backdrop-blur-md border-r border-amber-100/90 dark:border-zinc-800 shadow-[8px_0_30px_-15px_rgba(15,23,42,0.08)] flex flex-col shrink-0 fixed inset-y-0 left-0 z-30 transition-transform duration-300 -translate-x-full lg:translate-x-0">
        <!-- Brand Logo Area -->
        <div class="h-16 px-5 flex items-center justify-between border-b border-amber-100/70 dark:border-zinc-800">
            <a href="{{ url('/admin') }}" class="flex items-center gap-2.5">
                <div class="w-9 h-9 rounded-xl bg-gradient-to-br from-amber-400 to-red-600 flex items-center justify-center text-white shadow-md shadow-amber-500/20">
                    <i class="fa-solid fa-taxi text-sm"></i>
                </div>
                <div>
                    <div class="flex items-baseline gap-1 tracking-tight">
                        <span class="font-extrabold text-[14px] text-amber-500">NAMMA</span>
                        <span class="font-extrabold text-[14px] text-red-600">CM TAXI</span>
                        <span class="text-[9px] font-bold px-1.5 py-0.5 rounded-md bg-amber-50 dark:bg-zinc-900 text-red-600 dark:text-amber-400 uppercase border border-amber-200/80 dark:border-zinc-700 ml-0.5">Admin</span>
                    </div>
                    <p class="text-[10px] text-slate-400 font-medium leading-none mt-0.5">Control Portal</p>
                </div>
            </a>
            <button onclick="toggleSidebar()" class="lg:hidden text-slate-400 hover:text-red-600 p-1">
                <i class="fa-solid fa-xmark text-lg"></i>
            </button>
        </div>

        <!-- Navigation Menu (Exact Sequence Without Group Headings) -->
        <nav class="flex-1 overflow-y-auto px-3.5 py-4 space-y-1.5">
            <!-- 1. Dashboard -->
            <a href="{{ url('/admin') }}" class="flex items-center gap-3 px-3.5 py-2.5 rounded-xl text-xs font-semibold transition-all {{ request()->is('admin') ? 'nav-pill-active font-bold' : 'text-slate-600 dark:text-zinc-400 hover:text-red-700 dark:hover:text-white hover:bg-amber-50/70 dark:hover:bg-zinc-900' }}">
                <i class="fa-solid fa-table-cells-large w-4 text-center text-sm {{ request()->is('admin') ? 'text-white' : 'text-amber-500' }}"></i>
                <span>Dashboard</span>
            </a>

            <!-- 2. Zone -->
            <a href="{{ url('/admin/areas') }}" class="flex items-center gap-3 px-3.5 py-2.5 rounded-xl text-xs font-semibold transition-all {{ request()->is('admin/areas*') ? 'nav-pill-active font-bold' : 'text-slate-600 dark:text-zinc-400 hover:text-red-700 dark:hover:text-white hover:bg-amber-50/70 dark:hover:bg-zinc-900' }}">
                <i class="fa-solid fa-map-location-dot w-4 text-center text-sm {{ request()->is('admin/areas*') ? 'text-white' : 'text-slate-400' }}"></i>
                <span>Zone</span>
            </a>

            <!-- 3. Trips -->
            <a href="{{ url('/admin/rides') }}" class="flex items-center justify-between px-3.5 py-2.5 rounded-xl text-xs font-semibold transition-all {{ request()->is('admin/rides*') ? 'nav-pill-active font-bold' : 'text-slate-600 dark:text-zinc-400 hover:text-red-700 dark:hover:text-white hover:bg-amber-50/70 dark:hover:bg-zinc-900' }}">
                <div class="flex items-center gap-3">
                    <i class="fa-solid fa-route w-4 text-center text-sm {{ request()->is('admin/rides*') ? 'text-white' : 'text-slate-400' }}"></i>
                    <span>Trips</span>
                </div>
                <span class="text-[11px] font-bold px-2 py-0.5 rounded-full {{ request()->is('admin/rides*') ? 'bg-white/25 text-white' : 'bg-[#F4F5F7] dark:bg-zinc-800 text-slate-600 dark:text-zinc-300' }}">
                    {{ \App\Models\NammaRide::count() }}
                </span>
            </a>

            <!-- 4. Payments -->
            <a href="{{ url('/admin/payments') }}" class="flex items-center justify-between px-3.5 py-2.5 rounded-xl text-xs font-semibold transition-all {{ request()->is('admin/payments*') ? 'nav-pill-active font-bold' : 'text-slate-600 dark:text-zinc-400 hover:text-red-700 dark:hover:text-white hover:bg-amber-50/70 dark:hover:bg-zinc-900' }}">
                <div class="flex items-center gap-3">
                    <i class="fa-solid fa-credit-card w-4 text-center text-sm {{ request()->is('admin/payments*') ? 'text-white' : 'text-slate-400' }}"></i>
                    <span>Payments</span>
                </div>
                <span class="text-[10px] font-bold px-2 py-0.5 rounded-full {{ request()->is('admin/payments*') ? 'bg-white/25 text-white' : 'bg-[#F4F5F7] dark:bg-zinc-800 text-slate-600 dark:text-zinc-300' }}">
                    CSV/PDF
                </span>
            </a>

            <!-- 5. Promotions -->
            <a href="{{ url('/admin/promotions') }}" class="flex items-center justify-between px-3.5 py-2.5 rounded-xl text-xs font-semibold transition-all {{ request()->is('admin/promotions*') ? 'nav-pill-active font-bold' : 'text-slate-600 dark:text-zinc-400 hover:text-red-700 dark:hover:text-white hover:bg-amber-50/70 dark:hover:bg-zinc-900' }}">
                <div class="flex items-center gap-3">
                    <i class="fa-solid fa-ticket-simple w-4 text-center text-sm {{ request()->is('admin/promotions*') ? 'text-white' : 'text-slate-400' }}"></i>
                    <span>Promotions</span>
                </div>
                <span class="text-[11px] font-bold px-2 py-0.5 rounded-full {{ request()->is('admin/promotions*') ? 'bg-white/25 text-white' : 'bg-[#F4F5F7] dark:bg-zinc-800 text-slate-600 dark:text-zinc-300' }}">
                    {{ \App\Models\NammaPromotion::count() }}
                </span>
            </a>

            <!-- 6. Notifications -->
            <a href="{{ url('/admin/notifications') }}" class="flex items-center gap-3 px-3.5 py-2.5 rounded-xl text-xs font-semibold transition-all {{ request()->is('admin/notifications*') ? 'nav-pill-active font-bold' : 'text-slate-600 dark:text-zinc-400 hover:text-red-700 dark:hover:text-white hover:bg-amber-50/70 dark:hover:bg-zinc-900' }}">
                <i class="fa-solid fa-bullhorn w-4 text-center text-sm {{ request()->is('admin/notifications*') ? 'text-white' : 'text-slate-400' }}"></i>
                <span>Notifications</span>
            </a>

            <!-- 7. Users -->
            <a href="{{ url('/admin/users') }}" class="flex items-center justify-between px-3.5 py-2.5 rounded-xl text-xs font-semibold transition-all {{ request()->is('admin/users*') ? 'nav-pill-active font-bold' : 'text-slate-600 dark:text-zinc-400 hover:text-red-700 dark:hover:text-white hover:bg-amber-50/70 dark:hover:bg-zinc-900' }}">
                <div class="flex items-center gap-3">
                    <i class="fa-solid fa-user-group w-4 text-center text-sm {{ request()->is('admin/users*') ? 'text-white' : 'text-slate-400' }}"></i>
                    <span>Users</span>
                </div>
                <span class="text-[11px] font-bold px-2 py-0.5 rounded-full {{ request()->is('admin/users*') ? 'bg-white/25 text-white' : 'bg-[#F4F5F7] dark:bg-zinc-800 text-slate-600 dark:text-zinc-300' }}">
                    {{ \App\Models\NammaUserRegister::count() }}
                </span>
            </a>

            <!-- 8. All Drivers -->
            @php $pendingCount = \App\Models\NammaDriverRegister::where('account_status', 'pending')->count(); @endphp
            <a href="{{ url('/admin/drivers') }}" class="flex items-center justify-between px-3.5 py-2.5 rounded-xl text-xs font-semibold transition-all {{ request()->is('admin/drivers*') ? 'nav-pill-active font-bold' : 'text-slate-600 dark:text-zinc-400 hover:text-red-700 dark:hover:text-white hover:bg-amber-50/70 dark:hover:bg-zinc-900' }}">
                <div class="flex items-center gap-3">
                    <i class="fa-solid fa-users w-4 text-center text-sm {{ request()->is('admin/drivers*') ? 'text-white' : 'text-slate-400' }}"></i>
                    <span>All Drivers</span>
                </div>
                <div class="flex items-center gap-1">
                    @if($pendingCount > 0)
                        <span class="text-[10px] font-bold px-1.5 py-0.5 rounded-full {{ request()->is('admin/drivers*') ? 'bg-white/25 text-white' : 'bg-red-100 text-red-700 border border-red-200' }}" title="Pending Approval">
                            {{ $pendingCount }}
                        </span>
                    @endif
                    <span class="text-[11px] font-bold px-2 py-0.5 rounded-full {{ request()->is('admin/drivers*') ? 'bg-white/25 text-white' : 'bg-[#F4F5F7] dark:bg-zinc-800 text-slate-600 dark:text-zinc-300' }}">
                        {{ \App\Models\NammaDriverRegister::count() }}
                    </span>
                </div>
            </a>

            <!-- 9. Pricing & Fares -->
            <a href="{{ url('/admin/fares') }}" class="flex items-center gap-3 px-3.5 py-2.5 rounded-xl text-xs font-semibold transition-all {{ request()->is('admin/fares*') ? 'nav-pill-active font-bold' : 'text-slate-600 dark:text-zinc-400 hover:text-red-700 dark:hover:text-white hover:bg-amber-50/70 dark:hover:bg-zinc-900' }}">
                <i class="fa-solid fa-tags w-4 text-center text-sm {{ request()->is('admin/fares*') ? 'text-white' : 'text-slate-400' }}"></i>
                <span>Pricing & Fares</span>
            </a>

            <!-- 10. Settings & Admin -->
            <a href="{{ url('/admin/settings/taxi') }}" class="flex items-center gap-3 px-3.5 py-2.5 rounded-xl text-xs font-semibold transition-all {{ request()->is('admin/settings/taxi*') ? 'nav-pill-active font-bold' : 'text-slate-600 dark:text-zinc-400 hover:text-red-700 dark:hover:text-white hover:bg-amber-50/70 dark:hover:bg-zinc-900' }}">
                <i class="fa-solid fa-sliders w-4 text-center text-sm {{ request()->is('admin/settings/taxi*') ? 'text-white' : 'text-slate-400' }}"></i>
                <span>Namma CM Taxi Settings</span>
            </a>

            <a href="{{ url('/admin/settings/driver') }}" class="flex items-center gap-3 px-3.5 py-2.5 rounded-xl text-xs font-semibold transition-all {{ request()->is('admin/settings/driver*') ? 'nav-pill-active font-bold' : 'text-slate-600 dark:text-zinc-400 hover:text-red-700 dark:hover:text-white hover:bg-amber-50/70 dark:hover:bg-zinc-900' }}">
                <i class="fa-solid fa-gears w-4 text-center text-sm {{ request()->is('admin/settings/driver*') ? 'text-white' : 'text-slate-400' }}"></i>
                <span>Namma Driver Settings</span>
            </a>

            <a href="{{ url('/admin/admins') }}" class="flex items-center gap-3 px-3.5 py-2.5 rounded-xl text-xs font-semibold transition-all {{ request()->is('admin/admins*') ? 'nav-pill-active font-bold' : 'text-slate-600 dark:text-zinc-400 hover:text-red-700 dark:hover:text-white hover:bg-amber-50/70 dark:hover:bg-zinc-900' }}">
                <i class="fa-solid fa-user-shield w-4 text-center text-sm {{ request()->is('admin/admins*') ? 'text-white' : 'text-slate-400' }}"></i>
                <span>Admin Management</span>
            </a>
        </nav>
    </aside>

    <!-- Backdrop for Mobile -->
    <div id="sidebarBackdrop" onclick="toggleSidebar()" class="fixed inset-0 bg-slate-900/30 backdrop-blur-sm z-20 hidden lg:hidden"></div>

    <!-- Main Content Area -->
    <div class="flex-1 flex flex-col min-w-0 lg:pl-64">

        <!-- Top Header Navigation -->
        <header class="h-16 bg-white/85 dark:bg-slate-900/90 backdrop-blur-md border-b border-amber-100/80 dark:border-slate-800 px-4 sm:px-6 sticky top-0 z-20 flex items-center justify-between">
            <!-- Left: Toggle & Page Title with Accent Bar -->
            <div class="flex items-center gap-3">
                <button onclick="toggleSidebar()" class="lg:hidden p-2 rounded-xl text-slate-500 hover:bg-amber-50 hover:text-red-600 dark:hover:bg-slate-800">
                    <i class="fa-solid fa-bars text-sm"></i>
                </button>
                <div>
                    <h1 class="text-base sm:text-lg font-extrabold text-slate-900 dark:text-white tracking-tight leading-tight">
                        @yield('page_title', 'Dashboard')
                    </h1>
                    <span class="w-8 h-[3px] rounded-full bg-gradient-to-r from-amber-400 to-red-600 block mt-0.5"></span>
                </div>
            </div>

            <!-- Right: Live Time, Dark Mode, Push Notification, Profile -->
            <div class="flex items-center gap-2.5 sm:gap-3">
                <!-- Current Time & Day -->
                <div class="hidden sm:flex items-center gap-2 px-3 py-1.5 rounded-xl bg-[#F4F5F7] dark:bg-slate-800 border border-amber-100/80 dark:border-slate-700 text-xs text-slate-700 dark:text-slate-300 font-semibold">
                    <i class="fa-regular fa-clock text-red-600"></i>
                    <span id="liveClock">Loading time...</span>
                </div>

                <!-- Dark Theme Toggle -->
                <button onclick="toggleDarkMode()" class="p-2 rounded-xl bg-[#F4F5F7] dark:bg-slate-800 text-slate-500 hover:text-red-600 dark:text-slate-400 dark:hover:text-white hover:bg-amber-50 dark:hover:bg-slate-700 transition-colors" title="Toggle Dark / Light Mode">
                    <i id="themeIcon" class="fa-regular fa-moon text-sm"></i>
                </button>

                <!-- Push Notification Modal Trigger -->
                <button onclick="document.getElementById('pushNotificationModal').classList.remove('hidden')" class="p-2 rounded-xl bg-[#F4F5F7] dark:bg-slate-800 text-slate-500 hover:text-red-600 dark:text-slate-400 dark:hover:text-amber-400 hover:bg-amber-50 dark:hover:bg-slate-700 transition-colors relative" title="Broadcast Push Notification">
                    <i class="fa-solid fa-bullhorn text-sm"></i>
                    <span class="absolute top-1.5 right-1.5 w-2 h-2 rounded-full bg-red-600 ring-2 ring-white dark:ring-slate-900"></span>
                </button>

                <div class="h-5 w-px bg-amber-200/70 dark:bg-slate-700"></div>

                <!-- User Profile Dropdown -->
                <div class="relative" id="profileDropdownContainer">
                    <button onclick="toggleProfileDropdown()" class="flex items-center gap-2 p-1 pr-2 rounded-xl hover:bg-amber-50/80 dark:hover:bg-slate-800 transition-colors">
                        <div class="w-8 h-8 rounded-xl bg-gradient-to-br from-amber-400 to-red-600 text-white font-extrabold text-xs flex items-center justify-center shadow-sm shadow-red-600/20">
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
                        <i class="fa-solid fa-chevron-down text-[10px] text-slate-400 hidden md:block ml-0.5"></i>
                    </button>

                    <!-- Dropdown Menu -->
                    <div id="profileDropdown" class="hidden absolute right-0 mt-2 w-52 bg-white dark:bg-slate-900 rounded-2xl shadow-[0_20px_50px_-15px_rgba(15,23,42,0.16)] border border-amber-100 dark:border-slate-800 py-1.5 text-xs z-50">
                        <div class="px-3.5 py-2.5 border-b border-amber-100/70 dark:border-slate-800">
                            <p class="font-bold text-slate-900 dark:text-white">{{ $currentAdmin->name ?? 'Admin' }}</p>
                            <p class="text-[10px] text-slate-400 truncate">{{ $currentAdmin->email ?? '' }}</p>
                        </div>
                        <a href="{{ url('/admin/admins') }}" class="flex items-center gap-2.5 px-3.5 py-2 text-slate-700 dark:text-slate-300 hover:bg-amber-50/70 dark:hover:bg-slate-800">
                            <i class="fa-solid fa-user-shield text-amber-500"></i> Admin Team
                        </a>
                        <a href="{{ url('/admin/settings/taxi') }}" class="flex items-center gap-2.5 px-3.5 py-2 text-slate-700 dark:text-slate-300 hover:bg-amber-50/70 dark:hover:bg-slate-800">
                            <i class="fa-solid fa-sliders text-amber-500"></i> Settings
                        </a>
                        <div class="border-t border-amber-100/70 dark:border-slate-800 my-1"></div>
                        <a href="{{ url('/logout') }}" onclick="sessionStorage.removeItem('namma_admin_tab_active')" class="flex items-center gap-2.5 px-3.5 py-2 text-red-600 hover:bg-red-50 dark:hover:bg-red-950/30 font-semibold">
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
        <footer class="bg-white/80 dark:bg-slate-900 border-t border-amber-100/80 dark:border-slate-800 px-6 py-4 text-xs text-slate-500 dark:text-slate-400 flex flex-col sm:flex-row items-center justify-between gap-2">
            <p>© 2026 <strong class="text-slate-800 dark:text-slate-200">Namma CM Taxi Operations</strong>. Coimbatore, Tamil Nadu.</p>
            <div class="flex items-center gap-3 text-[11px]">
                <span class="text-emerald-600 font-semibold"><i class="fa-solid fa-circle text-[7px] mr-1"></i>Session Protected</span>
                <span>•</span>
                <span>Driver App v1.0</span>
                <span>•</span>
                <span>User App v1.0</span>
            </div>
        </footer>
    </div>

    <!-- PUSH NOTIFICATION MODAL -->
    <div id="pushNotificationModal" class="fixed inset-0 bg-slate-900/40 backdrop-blur-sm z-50 hidden flex items-center justify-center p-4">
        <div class="bg-white dark:bg-slate-900 rounded-[24px] max-w-md w-full shadow-[0_24px_65px_-15px_rgba(15,23,42,0.2)] border border-amber-100 dark:border-slate-800 p-6 space-y-4">
            <div class="flex items-center justify-between border-b border-amber-100/70 dark:border-slate-800 pb-3">
                <div class="flex items-center gap-2.5">
                    <div class="w-9 h-9 rounded-xl bg-gradient-to-br from-amber-400 to-red-600 text-white font-bold flex items-center justify-center shadow-sm shadow-red-600/20">
                        <i class="fa-solid fa-paper-plane text-xs"></i>
                    </div>
                    <div>
                        <h3 class="font-extrabold text-sm text-slate-900 dark:text-white">Broadcast Push Notification</h3>
                        <p class="text-[11px] text-slate-400">Send instant alerts to mobile apps</p>
                    </div>
                </div>
                <button onclick="document.getElementById('pushNotificationModal').classList.add('hidden')" class="w-7 h-7 rounded-xl text-slate-400 hover:text-red-600 hover:bg-red-50 flex items-center justify-center transition-colors">
                    <i class="fa-solid fa-xmark text-xs"></i>
                </button>
            </div>

            <form action="{{ url('/admin/notifications/push') }}" method="POST" class="space-y-3.5 text-xs">
                @csrf
                <div>
                    <label class="block font-semibold text-slate-700 dark:text-slate-300 mb-1.5">Target Application</label>
                    <select name="target_app" class="soft-input w-full p-3 rounded-xl border border-transparent dark:border-slate-700 dark:bg-slate-800 dark:text-white focus:outline-none">
                        <option value="Both Namma Taxi & Driver Apps">Both Apps (All Users & Drivers)</option>
                        <option value="Namma Taxi (User App)">Namma Taxi (Passenger App Only)</option>
                        <option value="Namma Driver (Driver App)">Namma Driver (Partner App Only)</option>
                    </select>
                </div>

                <div>
                    <label class="block font-semibold text-slate-700 dark:text-slate-300 mb-1.5">Notification Title</label>
                    <input type="text" name="title" required placeholder="Enter notification title" class="soft-input w-full p-3 rounded-xl border border-transparent dark:border-slate-700 dark:bg-slate-800 dark:text-white focus:outline-none">
                </div>

                <div>
                    <label class="block font-semibold text-slate-700 dark:text-slate-300 mb-1.5">Message Content</label>
                    <textarea name="message" rows="3" required placeholder="Enter broadcast message body" class="soft-input w-full p-3 rounded-xl border border-transparent dark:border-slate-700 dark:bg-slate-800 dark:text-white focus:outline-none"></textarea>
                </div>

                <div class="flex items-center justify-end gap-2 pt-3 border-t border-amber-100/70 dark:border-slate-800">
                    <button type="button" onclick="document.getElementById('pushNotificationModal').classList.add('hidden')" class="px-4 py-2 rounded-xl border border-slate-200 dark:border-slate-700 text-slate-600 dark:text-slate-400 font-semibold hover:bg-slate-50">
                        Cancel
                    </button>
                    <button type="submit" class="btn-namma-gradient px-5 py-2 rounded-xl font-bold transition-all">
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

        // Dark Mode Toggle & System Theme Sync (Pure Neutral Dark)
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

        // Init Dark Mode from localStorage or OS system theme
        function applyInitialTheme() {
            const saved = localStorage.getItem('namma_theme');
            const prefersDark = window.matchMedia('(prefers-color-scheme: dark)').matches;
            const useDark = saved === 'dark' || (!saved && prefersDark);
            document.documentElement.classList.toggle('dark', useDark);
            updateThemeIcon(useDark);
        }
        applyInitialTheme();
        window.matchMedia('(prefers-color-scheme: dark)').addEventListener('change', (e) => {
            if (!localStorage.getItem('namma_theme')) {
                document.documentElement.classList.toggle('dark', e.matches);
                updateThemeIcon(e.matches);
            }
        });

        // Global instant client-side table filter for every search input inside <main>
        document.addEventListener('DOMContentLoaded', () => {
            const searchInputs = document.querySelectorAll('main input[name="search"]');
            searchInputs.forEach(input => {
                input.addEventListener('input', () => {
                    const term = input.value.trim().toLowerCase();
                    const tables = document.querySelectorAll('main table');
                    tables.forEach(table => {
                        const rows = table.querySelectorAll('tbody tr');
                        rows.forEach(row => {
                            if (row.querySelector('td[colspan]')) return;
                            const text = row.innerText.toLowerCase();
                            row.style.display = (!term || text.includes(term)) ? '' : 'none';
                        });
                    });
                });
            });
        });

        // Live Clock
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
