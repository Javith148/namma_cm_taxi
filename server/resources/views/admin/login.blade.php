<!DOCTYPE html>
<html lang="en">
<head>
    <meta charset="UTF-8">
    <meta name="viewport" content="width=device-width, initial-scale=1.0">
    <title>Admin Login - Namma CM Taxi</title>

    <!-- Tailwind CSS CDN -->
    <script src="https://cdn.tailwindcss.com"></script>
    <script>
        tailwind.config = {
            theme: {
                extend: {
                    colors: {
                        taxi: {
                            yellow: '#FFC107',
                            amber: '#F59E0B',
                            red: '#DC2626',
                            crimson: '#B91C1C',
                        }
                    },
                    fontFamily: {
                        sans: ['Plus Jakarta Sans', 'Inter', 'sans-serif'],
                    }
                }
            }
        }
    </script>
    <link rel="preconnect" href="https://fonts.googleapis.com">
    <link rel="preconnect" href="https://fonts.gstatic.com" crossorigin>
    <link href="https://fonts.googleapis.com/css2?family=Plus+Jakarta+Sans:wght@400;500;600;700;800&family=Inter:wght@400;500;600;700&display=swap" rel="stylesheet">
    <link rel="stylesheet" href="https://cdnjs.cloudflare.com/ajax/libs/font-awesome/6.5.1/css/all.min.css">
    <style>
        body {
            font-family: 'Plus Jakarta Sans', sans-serif;
            background: radial-gradient(circle at top left, #FFFBEB 0%, #F8FAFC 50%, #FEF2F2 100%);
        }
        .soft-input {
            background-color: #F4F5F7;
            transition: all 0.2s ease;
        }
        .soft-input:focus {
            background-color: #FFFFFF;
            box-shadow: 0 0 0 2px rgba(245, 158, 11, 0.35);
        }
        .soft-input.input-invalid {
            background-color: #FEF2F2;
            border-color: #EF4444;
            box-shadow: 0 0 0 2px rgba(239, 68, 68, 0.2);
        }
        .theme-checkbox {
            accent-color: #DC2626;
        }
    </style>
</head>
<body class="min-h-screen flex items-center justify-center p-4 sm:p-6 lg:p-8">

    <!-- Main Split Login Card -->
    <div class="max-w-[980px] w-full bg-white rounded-[28px] shadow-[0_24px_65px_-15px_rgba(15,23,42,0.12)] border border-amber-100/80 p-5 sm:p-7 lg:p-8">
        <div class="grid grid-cols-1 lg:grid-cols-12 gap-8 lg:gap-10 items-center">

            <!-- Left Column: Brand + Login Form -->
            <div class="lg:col-span-5 px-2 sm:px-4 py-2 space-y-6">

                <!-- Brand Wordmark -->
                <div class="flex items-center gap-2.5">
                    <div class="w-9 h-9 rounded-xl bg-gradient-to-br from-amber-400 to-red-600 text-white flex items-center justify-center shadow-md shadow-amber-500/20">
                        <i class="fa-solid fa-taxi text-sm"></i>
                    </div>
                    <div class="flex items-baseline gap-1 tracking-tight">
                        <span class="text-lg font-extrabold text-amber-500">NAMMA</span>
                        <span class="text-lg font-extrabold text-red-600">CM TAXI</span>
                    </div>
                </div>

                <!-- Heading & Accent Bar -->
                <div class="space-y-2">
                    <h1 class="text-[28px] font-extrabold text-slate-900 tracking-tight leading-tight">
                        Admin Login
                    </h1>
                    <div class="flex items-center gap-3">
                        <span class="w-12 h-[3px] rounded-full bg-gradient-to-r from-amber-400 to-red-600 inline-block"></span>
                        <span class="text-xs font-semibold text-slate-400 tracking-wide">Admin Control Portal</span>
                    </div>
                </div>

                <!-- Flash Alerts -->
                @if(session('error'))
                    <div class="p-3.5 rounded-xl bg-red-50 border border-red-200 text-red-700 text-xs font-semibold flex items-center gap-2.5">
                        <i class="fa-solid fa-circle-exclamation text-sm shrink-0"></i>
                        <span>{{ session('error') }}</span>
                    </div>
                @endif

                @if(session('success'))
                    <div class="p-3.5 rounded-xl bg-emerald-50 border border-emerald-200 text-emerald-700 text-xs font-semibold flex items-center gap-2.5">
                        <i class="fa-solid fa-circle-check text-sm shrink-0"></i>
                        <span>{{ session('success') }}</span>
                    </div>
                @endif

                <!-- Login Form (/login) -->
                <form id="adminLoginForm" action="{{ url('/login') }}" method="POST" novalidate autocomplete="off" class="space-y-4">
                    @csrf

                    <!-- Email Field -->
                    <div>
                        <label for="emailInput" class="sr-only">Enter Email</label>
                        <div class="relative">
                            <i class="fa-regular fa-envelope absolute left-4 top-1/2 -translate-y-1/2 text-slate-400 text-xs"></i>
                            <input
                                id="emailInput"
                                type="email"
                                name="email"
                                required
                                autocomplete="off"
                                value="{{ old('email') }}"
                                placeholder="Enter Gmail"
                                class="soft-input w-full pl-10 pr-4 py-3.5 rounded-xl text-xs font-medium text-slate-800 placeholder:text-slate-400 border border-transparent focus:border-amber-400 focus:outline-none @error('email') input-invalid @enderror"
                            >
                        </div>
                        <p id="emailError" class="mt-1.5 text-[11px] font-semibold text-red-600 flex items-center gap-1 @if(!$errors->has('email')) hidden @endif">
                            <i class="fa-solid fa-circle-exclamation text-[10px]"></i>
                            <span>@error('email'){{ $message }}@enderror</span>
                        </p>
                    </div>

                    <!-- Password Field -->
                    <div>
                        <label for="passwordInput" class="sr-only">Enter Password</label>
                        <div class="relative">
                            <i class="fa-solid fa-lock absolute left-4 top-1/2 -translate-y-1/2 text-slate-400 text-xs"></i>
                            <input
                                id="passwordInput"
                                type="password"
                                name="password"
                                required
                                minlength="4"
                                autocomplete="current-password"
                                value=""
                                placeholder="Enter Password"
                                class="soft-input w-full pl-10 pr-10 py-3.5 rounded-xl text-xs font-medium text-slate-800 placeholder:text-slate-400 border border-transparent focus:border-amber-400 focus:outline-none @error('password') input-invalid @enderror"
                            >
                            <button
                                type="button"
                                onclick="togglePassword()"
                                aria-label="Toggle password visibility"
                                class="absolute right-3.5 top-1/2 -translate-y-1/2 text-slate-400 hover:text-red-600 transition-colors text-xs"
                            >
                                <i id="passwordEyeIcon" class="fa-regular fa-eye"></i>
                            </button>
                        </div>
                        <p id="passwordError" class="mt-1.5 text-[11px] font-semibold text-red-600 flex items-center gap-1 @if(!$errors->has('password')) hidden @endif">
                            <i class="fa-solid fa-circle-exclamation text-[10px]"></i>
                            <span>@error('password'){{ $message }}@enderror</span>
                        </p>
                    </div>

                    <!-- Stay in login Checkbox -->
                    <div class="flex items-center justify-between pt-0.5">
                        <label class="inline-flex items-center gap-2.5 text-xs text-slate-600 cursor-pointer select-none">
                            <input type="checkbox" name="stay_logged_in" value="1" {{ old('stay_logged_in') ? 'checked' : '' }} class="theme-checkbox w-4 h-4 rounded border-slate-300">
                            <span class="font-medium">Stay in login</span>
                        </label>
                    </div>

                    <!-- Yellow & Red Gradient CTA Button -->
                    <button
                        type="submit"
                        class="w-full py-3.5 px-5 rounded-xl bg-gradient-to-r from-amber-500 via-orange-600 to-red-600 hover:from-amber-400 hover:via-orange-500 hover:to-red-700 text-white font-extrabold text-xs tracking-wider uppercase shadow-lg shadow-red-600/25 hover:shadow-red-600/35 active:scale-[0.99] transition-all flex items-center justify-center gap-2"
                    >
                        <span>Sign In</span>
                        <i class="fa-solid fa-arrow-right text-[11px]"></i>
                    </button>
                </form>

            </div>

            <!-- Right Column: Warm Cream Backdrop + Yellow/Red Isometric Vector Illustration -->
            <div class="lg:col-span-7">
                <div class="rounded-[24px] overflow-hidden bg-[#FFF4DF] border border-amber-100/80 flex items-center justify-center">
                    <img
                        src="{{ asset('images/admin-login-vector.jpg') }}"
                        alt="Namma Taxi Admin Portal Illustration"
                        class="w-full h-auto max-h-[470px] object-cover block"
                    >
                </div>
            </div>

        </div>
    </div>

    <script>
        // Reset tab session marker whenever user reaches login screen
        sessionStorage.removeItem('namma_admin_tab_active');

        const form = document.getElementById('adminLoginForm');
        const emailInput = document.getElementById('emailInput');
        const passwordInput = document.getElementById('passwordInput');
        const emailError = document.getElementById('emailError');
        const passwordError = document.getElementById('passwordError');

        function togglePassword() {
            const icon = document.getElementById('passwordEyeIcon');
            if (passwordInput.type === 'password') {
                passwordInput.type = 'text';
                icon.classList.remove('fa-eye');
                icon.classList.add('fa-eye-slash');
            } else {
                passwordInput.type = 'password';
                icon.classList.remove('fa-eye-slash');
                icon.classList.add('fa-eye');
            }
        }

        function setFieldError(input, errorBox, message) {
            const textSpan = errorBox.querySelector('span');
            if (message) {
                textSpan.textContent = message;
                errorBox.classList.remove('hidden');
                input.classList.add('input-invalid');
            } else {
                textSpan.textContent = '';
                errorBox.classList.add('hidden');
                input.classList.remove('input-invalid');
            }
        }

        function validateEmail() {
            const val = emailInput.value.trim();
            if (!val) {
                setFieldError(emailInput, emailError, 'Please enter your email address.');
                return false;
            }
            const emailRegex = /^[^\s@]+@[^\s@]+\.[^\s@]{2,}$/;
            if (!emailRegex.test(val)) {
                setFieldError(emailInput, emailError, 'Please enter a valid email address.');
                return false;
            }
            setFieldError(emailInput, emailError, '');
            return true;
        }

        function validatePassword() {
            const val = passwordInput.value;
            if (!val.trim()) {
                setFieldError(passwordInput, passwordError, 'Please enter your password.');
                return false;
            }
            if (val.length < 4) {
                setFieldError(passwordInput, passwordError, 'Password must be at least 4 characters.');
                return false;
            }
            setFieldError(passwordInput, passwordError, '');
            return true;
        }

        emailInput.addEventListener('input', validateEmail);
        passwordInput.addEventListener('input', validatePassword);

        form.addEventListener('submit', function (e) {
            const isEmailValid = validateEmail();
            const isPasswordValid = validatePassword();
            if (!isEmailValid || !isPasswordValid) {
                e.preventDefault();
                if (!isEmailValid) emailInput.focus();
                else passwordInput.focus();
            }
        });
    </script>
</body>
</html>
