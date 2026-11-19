@extends('admin.layout')

@section('title', 'App Banners - Namma Admin')

@section('content')
<div class="space-y-6">
    <!-- Top Action Bar -->
    <div class="flex flex-col sm:flex-row sm:items-center justify-between gap-4">
        <div>
            <h1 class="text-2xl font-black text-slate-900 dark:text-white tracking-tight">App Banners & Offers Carousel</h1>
            <p class="text-sm text-slate-500 dark:text-slate-400 mt-0.5">Manage live promo banners displayed under "Offers & Savings" in Namma Taxi User App</p>
        </div>
        <div class="flex items-center gap-2.5">
            <button onclick="document.getElementById('addBannerModal').classList.remove('hidden')" class="btn-namma-gradient inline-flex items-center gap-2 px-4 py-2.5 rounded-xl font-bold text-xs shadow-md transition">
                <i class="fa-solid fa-cloud-arrow-up text-xs"></i>
                <span>Upload New Banner</span>
            </button>
        </div>
    </div>

    @if(session('success'))
        <div class="p-4 bg-emerald-50 dark:bg-emerald-950/40 border border-emerald-200 dark:border-emerald-800 rounded-2xl flex items-center gap-3 text-emerald-800 dark:text-emerald-300 text-xs font-semibold shadow-xs">
            <i class="fa-solid fa-circle-check text-base text-emerald-600"></i>
            <span>{{ session('success') }}</span>
        </div>
    @endif

    @if($errors->any())
        <div class="p-4 bg-red-50 dark:bg-red-950/40 border border-red-200 dark:border-red-800 rounded-2xl text-red-700 dark:text-red-300 text-xs font-semibold shadow-xs">
            <ul class="list-disc list-inside space-y-1">
                @foreach($errors->all() as $err)
                    <li>{{ $err }}</li>
                @endforeach
            </ul>
        </div>
    @endif

    <!-- Stats Cards -->
    <div class="grid grid-cols-1 sm:grid-cols-3 gap-4">
        <div class="bg-white dark:bg-slate-900 border border-slate-200/80 dark:border-slate-800 rounded-2xl p-5 shadow-xs flex items-center gap-4">
            <div class="w-12 h-12 rounded-xl bg-amber-50 dark:bg-amber-950/50 text-amber-600 dark:text-amber-400 flex items-center justify-center text-xl shrink-0">
                <i class="fa-solid fa-images"></i>
            </div>
            <div>
                <p class="text-xs font-semibold text-slate-500 dark:text-slate-400 uppercase tracking-wider">Total Banners</p>
                <h3 class="text-2xl font-black text-slate-900 dark:text-white mt-0.5">{{ $totalBanners }}</h3>
            </div>
        </div>
        <div class="bg-white dark:bg-slate-900 border border-slate-200/80 dark:border-slate-800 rounded-2xl p-5 shadow-xs flex items-center gap-4">
            <div class="w-12 h-12 rounded-xl bg-emerald-50 dark:bg-emerald-950/50 text-emerald-600 dark:text-emerald-400 flex items-center justify-center text-xl shrink-0">
                <i class="fa-solid fa-circle-check"></i>
            </div>
            <div>
                <p class="text-xs font-semibold text-slate-500 dark:text-slate-400 uppercase tracking-wider">Active in App</p>
                <h3 class="text-2xl font-black text-slate-900 dark:text-white mt-0.5">{{ $activeBanners }}</h3>
            </div>
        </div>
        <div class="bg-white dark:bg-slate-900 border border-slate-200/80 dark:border-slate-800 rounded-2xl p-5 shadow-xs flex items-center gap-4">
            <div class="w-12 h-12 rounded-xl bg-blue-50 dark:bg-blue-950/50 text-blue-600 dark:text-blue-400 flex items-center justify-center text-xl shrink-0">
                <i class="fa-solid fa-mobile-screen"></i>
            </div>
            <div>
                <p class="text-xs font-semibold text-slate-500 dark:text-slate-400 uppercase tracking-wider">Target Display</p>
                <h3 class="text-base font-bold text-slate-900 dark:text-white mt-0.5">Offers & Savings Carousel</h3>
            </div>
        </div>
    </div>

    <!-- Banners Grid List -->
    <div class="bg-white dark:bg-slate-900 border border-slate-200/80 dark:border-slate-800 rounded-2xl shadow-xs overflow-hidden">
        <div class="p-5 border-b border-slate-100 dark:border-slate-800 flex items-center justify-between">
            <h3 class="text-base font-black text-slate-900 dark:text-white">Live App Banners</h3>
            <span class="text-xs font-semibold text-slate-400">Total: {{ $banners->total() }}</span>
        </div>

        @if($banners->isEmpty())
            <div class="p-12 text-center">
                <div class="w-16 h-16 mx-auto mb-4 rounded-2xl bg-amber-50 dark:bg-amber-950/40 text-amber-500 flex items-center justify-center text-2xl">
                    <i class="fa-solid fa-panorama"></i>
                </div>
                <h4 class="text-base font-bold text-slate-800 dark:text-white">No Banners Uploaded Yet</h4>
                <p class="text-xs text-slate-500 mt-1 max-w-sm mx-auto">Upload your first promo banner with an image, title, and expiry date to display inside the User App's Offers & Savings carousel.</p>
                <button onclick="document.getElementById('addBannerModal').classList.remove('hidden')" class="btn-namma-gradient mt-4 px-4 py-2 rounded-xl font-bold text-xs">
                    + Upload Banner Now
                </button>
            </div>
        @else
            <div class="grid grid-cols-1 md:grid-cols-2 lg:grid-cols-3 gap-5 p-5">
                @foreach($banners as $banner)
                    <div class="bg-slate-50/80 dark:bg-slate-800/60 border border-slate-200 dark:border-slate-700/80 rounded-2xl overflow-hidden flex flex-col justify-between transition-all hover:shadow-md">
                        <div>
                            <!-- Banner Image Preview -->
                            <div class="relative w-full h-44 bg-slate-200 dark:bg-slate-800 overflow-hidden">
                                <img src="{{ $banner->image_url }}" alt="{{ $banner->name }}" class="w-full h-full object-cover" onerror="this.onerror=null; this.parentElement.innerHTML='<div class=\'w-full h-full flex flex-col items-center justify-center bg-gradient-to-br from-amber-500 to-red-600 text-white font-bold p-4 text-center\'><i class=\'fa-solid fa-image text-2xl mb-1\'></i><span>{{ addslashes($banner->name) }}</span></div>';">
                                <div class="absolute top-2.5 right-2.5 flex items-center gap-1.5">
                                    @if($banner->is_active)
                                        <span class="px-2 py-0.5 rounded-full text-[10px] font-bold bg-emerald-500 text-white shadow-xs">
                                            Active
                                        </span>
                                    @else
                                        <span class="px-2 py-0.5 rounded-full text-[10px] font-bold bg-slate-500 text-white shadow-xs">
                                            Disabled
                                        </span>
                                    @endif
                                </div>
                            </div>

                            <!-- Content Info -->
                            <div class="p-4 space-y-2">
                                <h4 class="text-sm font-black text-slate-900 dark:text-white line-clamp-1">{{ $banner->name }}</h4>
                                @if($banner->description)
                                    <p class="text-xs text-slate-500 dark:text-slate-400 line-clamp-2 leading-relaxed">{{ $banner->description }}</p>
                                @endif

                                @if($banner->link)
                                    <div class="flex items-center gap-1.5 text-[11px] text-blue-600 dark:text-blue-400 font-medium truncate pt-1">
                                        <i class="fa-solid fa-arrow-up-right-from-square text-[10px] shrink-0"></i>
                                        <a href="{{ $banner->link }}" target="_blank" rel="noopener noreferrer" class="hover:underline truncate" title="{{ $banner->link }}">
                                            {{ $banner->link }}
                                        </a>
                                    </div>
                                @endif

                                <div class="pt-2 flex items-center justify-between text-[11px] text-slate-400">
                                    <span>
                                        <i class="fa-regular fa-calendar-xmark text-amber-500 mr-1"></i>
                                        Exp: {{ $banner->expired_date ? \Carbon\Carbon::parse($banner->expired_date)->format('d M, Y') : 'No Expiry' }}
                                    </span>
                                    <span>Added: {{ $banner->created_at->format('d M') }}</span>
                                </div>
                            </div>
                        </div>

                        <!-- Actions -->
                        <div class="p-3 bg-white dark:bg-slate-900/60 border-t border-slate-200/80 dark:border-slate-700 flex items-center justify-between">
                            <form action="{{ url('/admin/banners/' . $banner->id . '/toggle') }}" method="POST">
                                @csrf
                                <button type="submit" class="text-xs font-bold {{ $banner->is_active ? 'text-amber-600 hover:text-amber-700' : 'text-emerald-600 hover:text-emerald-700' }}">
                                    <i class="fa-solid fa-power-off mr-1"></i> {{ $banner->is_active ? 'Deactivate' : 'Activate' }}
                                </button>
                            </form>

                            <form action="{{ url('/admin/banners/' . $banner->id . '/delete') }}" method="POST" onsubmit="return confirm('Are you sure you want to delete this banner?');">
                                @csrf
                                <button type="submit" class="text-xs font-bold text-red-600 hover:text-red-700">
                                    <i class="fa-solid fa-trash-can mr-1"></i> Delete
                                </button>
                            </form>
                        </div>
                    </div>
                @endforeach
            </div>

            <div class="p-4 border-t border-slate-100 dark:border-slate-800">
                {{ $banners->links() }}
            </div>
        @endif
    </div>
</div>

<!-- Upload New Banner Modal -->
<div id="addBannerModal" class="fixed inset-0 z-50 bg-black/60 backdrop-blur-xs flex items-center justify-center p-3 sm:p-4 hidden">
    <div class="bg-white dark:bg-slate-900 rounded-3xl max-w-lg w-full max-h-[92vh] flex flex-col p-5 shadow-2xl border border-slate-200 dark:border-slate-800 animate-in fade-in zoom-in-95 duration-200">
        <!-- Modal Header -->
        <div class="flex items-center justify-between border-b border-slate-100 dark:border-slate-800 pb-3 shrink-0">
            <div class="flex items-center gap-2.5">
                <div class="w-8 h-8 rounded-lg bg-amber-50 text-amber-600 flex items-center justify-center text-sm">
                    <i class="fa-solid fa-image"></i>
                </div>
                <h3 class="text-sm font-black text-slate-900 dark:text-white">Upload New App Banner</h3>
            </div>
            <button onclick="document.getElementById('addBannerModal').classList.add('hidden')" class="text-slate-400 hover:text-slate-600 p-1">
                <i class="fa-solid fa-xmark text-lg"></i>
            </button>
        </div>

        <form action="{{ url('/admin/banners/store') }}" method="POST" enctype="multipart/form-data" class="flex flex-col flex-1 overflow-hidden mt-3">
            @csrf

            <!-- Scrollable Body with comfortable padding -->
            <div class="overflow-y-auto pr-1.5 space-y-3 flex-1">
                <!-- Banner Name & Expired Date in 2 columns -->
                <div class="grid grid-cols-1 sm:grid-cols-2 gap-3">
                    <div>
                        <label class="block text-[11px] font-bold text-slate-700 dark:text-slate-300 uppercase tracking-wider mb-1">
                            Banner Name / Title *
                        </label>
                        <input type="text" name="name" required placeholder="e.g. Festive 30% Off" class="w-full px-3 py-2 rounded-xl border border-slate-200 dark:border-slate-700 text-xs font-medium focus:ring-2 focus:ring-amber-500 focus:outline-none dark:bg-slate-800 dark:text-white">
                    </div>

                    <div>
                        <label class="block text-[11px] font-bold text-slate-700 dark:text-slate-300 uppercase tracking-wider mb-1">
                            Expiry Date (கடைசி தேதி)
                        </label>
                        <input type="date" name="expired_date" class="w-full px-3 py-2 rounded-xl border border-slate-200 dark:border-slate-700 text-xs font-medium focus:ring-2 focus:ring-amber-500 focus:outline-none dark:bg-slate-800 dark:text-white">
                    </div>
                </div>

                <!-- Target Link / URL -->
                <div>
                    <label class="block text-[11px] font-bold text-slate-700 dark:text-slate-300 uppercase tracking-wider mb-1">
                        Target Link / Website URL (இணைப்பு)
                    </label>
                    <div class="relative">
                        <span class="absolute inset-y-0 left-0 pl-3 flex items-center pointer-events-none text-slate-400 text-xs">
                            <i class="fa-solid fa-link"></i>
                        </span>
                        <input type="text" name="link" placeholder="e.g. https://nammataxi.com/offers" class="w-full pl-9 pr-3 py-2 rounded-xl border border-slate-200 dark:border-slate-700 text-xs font-medium focus:ring-2 focus:ring-amber-500 focus:outline-none dark:bg-slate-800 dark:text-white">
                    </div>
                </div>

                <!-- Description -->
                <div>
                    <label class="block text-[11px] font-bold text-slate-700 dark:text-slate-300 uppercase tracking-wider mb-1">
                        Description (விளக்கம்)
                    </label>
                    <textarea name="description" rows="2" placeholder="e.g. Flat ₹50 cashback on prime taxi rides" class="w-full px-3 py-1.5 rounded-xl border border-slate-200 dark:border-slate-700 text-xs font-medium focus:ring-2 focus:ring-amber-500 focus:outline-none dark:bg-slate-800 dark:text-white"></textarea>
                </div>

                <!-- Upload Image (Compact height) -->
                <div>
                    <label class="block text-[11px] font-bold text-slate-700 dark:text-slate-300 uppercase tracking-wider mb-1">
                        Upload Banner Image * (புகைப்படம்)
                    </label>
                    <div class="flex justify-center px-4 py-3 border-2 border-slate-300 dark:border-slate-700 border-dashed rounded-xl hover:border-amber-500 transition">
                        <div class="space-y-1 text-center">
                            <i class="fa-solid fa-cloud-arrow-up text-xl text-amber-500"></i>
                            <div class="flex text-xs text-slate-600 dark:text-slate-400 justify-center">
                                <label for="banner_image_input" class="relative cursor-pointer bg-white dark:bg-slate-800 rounded-md font-bold text-amber-600 hover:text-amber-500 focus-within:outline-none">
                                    <span>Choose file</span>
                                    <input id="banner_image_input" name="image" type="file" accept="image/*" required class="sr-only" onchange="previewBannerImage(this)">
                                </label>
                                <p class="pl-1">or drag & drop</p>
                            </div>
                            <p class="text-[10px] text-slate-400">PNG, JPG, WEBP up to 8MB (16:9 or 2:1 recommended)</p>
                        </div>
                    </div>
                    <div id="image_preview_box" class="mt-2 hidden">
                        <img id="image_preview" src="" alt="Preview" class="w-full h-24 object-cover rounded-xl border border-slate-200">
                    </div>
                </div>
            </div>

            <!-- Sticky Fixed Bottom Buttons: ALWAYS visible on screen! -->
            <div class="pt-3 mt-2 border-t border-slate-100 dark:border-slate-800 flex items-center justify-end gap-2.5 shrink-0">
                <button type="button" onclick="document.getElementById('addBannerModal').classList.add('hidden')" class="px-4 py-2 rounded-xl border border-slate-200 dark:border-slate-700 text-xs font-bold text-slate-600 dark:text-slate-300 hover:bg-slate-50 dark:hover:bg-slate-800">
                    Cancel
                </button>
                <button type="submit" class="btn-namma-gradient px-5 py-2 rounded-xl font-bold text-xs shadow-md">
                    Upload & Publish Banner
                </button>
            </div>
        </form>
    </div>
</div>

<script>
function previewBannerImage(input) {
    if (input.files && input.files[0]) {
        var reader = new FileReader();
        reader.onload = function(e) {
            document.getElementById('image_preview').src = e.target.result;
            document.getElementById('image_preview_box').classList.remove('hidden');
        }
        reader.readAsDataURL(input.files[0]);
    }
}
</script>
@endsection
