@extends('admin.layout')

@section('title', 'Zone - Live Google Map Telemetry')
@section('page_title', 'Zone Live Telemetry')

@section('content')
<div class="space-y-5">

    <!-- Top Status & District Dropdown Header Bar -->
    <div class="bg-white dark:bg-zinc-900 p-5 rounded-[24px] border border-amber-100/80 dark:border-zinc-800 shadow-[0_18px_45px_-15px_rgba(15,23,42,0.08)] flex flex-col lg:flex-row items-start lg:items-center justify-between gap-4">
        <div>
            <div class="flex items-center gap-2.5">
                <span class="w-3 h-3 rounded-full bg-emerald-500 animate-pulse"></span>
                <h1 class="text-lg font-extrabold text-slate-900 dark:text-white tracking-tight">Zone • Google Map Fleet Tracker</h1>
            </div>
            <p class="text-xs text-slate-500 dark:text-zinc-400 mt-0.5">Live DB driver locations synced every 5 seconds</p>
        </div>

        <div class="flex flex-wrap items-center gap-2.5 w-full lg:w-auto justify-end">
            <!-- Ooru / District Dropdown Selector -->
            <div class="min-w-[200px] flex-1 sm:flex-initial">
                <select id="districtSelect" onchange="selectDistrict(this.value)" class="w-full py-2.5 px-3.5 text-xs font-bold text-slate-800 dark:text-white cursor-pointer">
                    @foreach($districts as $dKey => $dVal)
                        <option value="{{ $dKey }}" {{ $dKey === 'Coimbatore' ? 'selected' : '' }}>
                            {{ $dVal['name'] }}
                        </option>
                    @endforeach
                </select>
            </div>

            <!-- Google Map Layer Switch (Streets vs Satellite Hybrid) -->
            <div class="flex items-center bg-[#F4F5F7] dark:bg-zinc-800 p-1 rounded-xl text-xs font-bold">
                <button type="button" id="btnMapStreets" onclick="switchGoogleLayer('streets')" class="px-3 py-1.5 rounded-lg bg-gradient-to-r from-amber-500 to-red-600 text-white shadow-sm">
                    Map
                </button>
                <button type="button" id="btnMapSatellite" onclick="switchGoogleLayer('hybrid')" class="px-3 py-1.5 rounded-lg text-slate-600 dark:text-zinc-300 hover:text-red-600">
                    Satellite
                </button>
            </div>

            <div class="px-3 py-2 rounded-xl bg-[#F4F5F7] dark:bg-zinc-800 text-xs font-semibold text-slate-700 dark:text-zinc-300 flex items-center gap-2">
                <i class="fa-solid fa-satellite-dish text-emerald-500 animate-spin" style="animation-duration: 3s;"></i>
                <span>Sync: <strong id="refreshCountdown" class="text-red-600 dark:text-amber-400">5s</strong></span>
            </div>

            <button onclick="fetchOnlineDrivers(true)" class="btn-namma-gradient inline-flex items-center gap-1.5 px-3.5 py-2 rounded-xl text-xs font-bold transition">
                <i class="fa-solid fa-rotate text-xs"></i>
                <span>Sync Now</span>
            </button>
        </div>
    </div>

    <!-- Main Grid: Left Online Drivers List (4 Cols) | Right Google Map (8 Cols) -->
    <div class="grid grid-cols-1 lg:grid-cols-12 gap-5">

        <!-- Left Panel: Search & Real DB Online Drivers List -->
        <div class="lg:col-span-4 bg-white dark:bg-zinc-900 rounded-[24px] border border-amber-100/80 dark:border-zinc-800 p-5 space-y-4 flex flex-col h-[680px]">
            <div class="flex items-center justify-between border-b border-amber-100/70 dark:border-zinc-800 pb-3">
                <div>
                    <h2 class="text-xs font-extrabold uppercase tracking-wider text-slate-900 dark:text-white flex items-center gap-1.5">
                        <i class="fa-solid fa-taxi text-amber-500"></i>
                        <span>Online in <span id="selectedDistrictLabel" class="text-red-600">Coimbatore</span></span>
                    </h2>
                    <p class="text-[10px] text-slate-400 mt-0.5">Click a driver to focus on Google Map</p>
                </div>
                <span id="onlineCountBadge" class="px-2.5 py-1 rounded-full text-[11px] font-extrabold bg-emerald-50 dark:bg-emerald-950/60 text-emerald-700 dark:text-emerald-400 border border-emerald-200 dark:border-emerald-800">
                    0 Online
                </span>
            </div>

            <!-- Live Search Driver inside Zone -->
            <div class="relative">
                <i class="fa-solid fa-magnifying-glass absolute left-3.5 top-1/2 -translate-y-1/2 text-slate-400 text-xs"></i>
                <input type="text" id="zoneDriverSearch" oninput="renderDriverSideList(onlineDriversList)" placeholder="Search online driver, vehicle, area..." class="w-full pl-9 pr-3.5 py-2.5 text-xs font-medium">
            </div>

            <!-- Scrollable Real Online Drivers List -->
            <div id="driverListContainer" class="flex-1 overflow-y-auto space-y-2.5 pr-1">
                <!-- Populated live from /api/drivers/online-locations -->
            </div>
        </div>

        <!-- Right Panel: Google Map & Custom Asset Vehicle Markers -->
        <div class="lg:col-span-8 bg-white dark:bg-zinc-900 rounded-[24px] border border-amber-100/80 dark:border-zinc-800 p-5 flex flex-col h-[680px]">

            <!-- Vehicle Icons Legend (Using assets from nammataxi_user/assets/vehicles) -->
            <div class="flex flex-wrap items-center justify-between pb-3 border-b border-amber-100/70 dark:border-zinc-800 mb-3 gap-2">
                <div class="flex items-center gap-2">
                    <i class="fa-brands fa-google text-red-600 text-sm"></i>
                    <h3 class="font-extrabold text-xs text-slate-900 dark:text-white">Google Maps Live Fleet View</h3>
                </div>

                <div class="flex flex-wrap items-center gap-4 text-[11px] font-bold text-slate-700 dark:text-zinc-300">
                    <span class="flex items-center gap-1.5">
                        <img src="{{ asset('images/vehicles/auto_top.png') }}" alt="Auto" class="w-5 h-5 object-contain">
                        <span>Auto</span>
                    </span>
                    <span class="flex items-center gap-1.5">
                        <img src="{{ asset('images/vehicles/bike_top.png') }}" alt="Bike" class="w-5 h-5 object-contain">
                        <span>Bike</span>
                    </span>
                    <span class="flex items-center gap-1.5">
                        <img src="{{ asset('images/vehicles/cab_top.png') }}" alt="Cab" class="w-5 h-5 object-contain">
                        <span>Mini / Sedan / SUV</span>
                    </span>
                </div>
            </div>

            <!-- Google Map Container -->
            <div id="mobilityMap" class="flex-1 rounded-2xl overflow-hidden border border-amber-100 dark:border-zinc-800 z-10 relative"></div>

            <!-- Bottom Status -->
            <div class="mt-3 pt-2.5 border-t border-amber-100/70 dark:border-zinc-800 flex items-center justify-between text-xs text-slate-500 dark:text-zinc-400">
                <div class="flex items-center gap-2">
                    <span class="w-2 h-2 rounded-full bg-emerald-500 animate-ping"></span>
                    <span>Real-time DB GPS Telemetry (Zero dummy data)</span>
                </div>
                <div id="lastSyncTime" class="text-[11px] font-mono text-slate-400">
                    Waiting for sync...
                </div>
            </div>
        </div>

    </div>

</div>
@endsection

@section('scripts')
<style>
.vehicle-asset-marker {
    position: relative;
    width: 44px;
    height: 44px;
    display: flex;
    align-items: center;
    justify-content: center;
    cursor: pointer;
    transition: transform 0.2s ease-out;
}
.vehicle-asset-marker:hover {
    transform: scale(1.18);
    z-index: 1000 !important;
}
.vehicle-pulse-ring {
    position: absolute;
    inset: 2px;
    border-radius: 50%;
    animation: markerPulse 2s infinite ease-out;
    opacity: 0.45;
    pointer-events: none;
}
@keyframes markerPulse {
    0% { transform: scale(0.8); opacity: 0.75; }
    75% { transform: scale(1.45); opacity: 0; }
    100% { transform: scale(1.45); opacity: 0; }
}
.vehicle-asset-img {
    width: 34px;
    height: 34px;
    object-fit: contain;
    position: relative;
    z-index: 2;
    filter: drop-shadow(0 3px 5px rgba(0, 0, 0, 0.35));
}
</style>

<script>
    const districtsData = @json($districts);
    const vehicleAssetUrls = {
        auto: "{{ asset('images/vehicles/auto_top.png') }}",
        bike: "{{ asset('images/vehicles/bike_top.png') }}",
        cab:  "{{ asset('images/vehicles/cab_top.png') }}",
    };

    let currentDistrict = 'Coimbatore';
    let map = null;
    let googleStreetsLayer = null;
    let googleHybridLayer = null;
    let driverMarkers = {};
    let onlineDriversList = [];
    let countdownSec = 5;
    let countdownInterval = null;

    function getVehicleVisual(slug, category) {
        const s = (slug || category || '').toLowerCase();
        if (s.includes('auto')) {
            return { name: 'Auto', iconUrl: vehicleAssetUrls.auto, ringColor: '#F59E0B' };
        }
        if (s.includes('bike') || s.includes('moto') || s.includes('scooter')) {
            return { name: 'Bike', iconUrl: vehicleAssetUrls.bike, ringColor: '#10B981' };
        }
        if (s.includes('suv')) {
            return { name: 'SUV', iconUrl: vehicleAssetUrls.cab, ringColor: '#DC2626' };
        }
        if (s.includes('sedan')) {
            return { name: 'Sedan', iconUrl: vehicleAssetUrls.cab, ringColor: '#F59E0B' };
        }
        return { name: category || 'Mini Cab', iconUrl: vehicleAssetUrls.cab, ringColor: '#EA580C' };
    }

    document.addEventListener('DOMContentLoaded', () => {
        initGoogleMap();
        selectDistrict('Coimbatore', false);
        startAutoSyncTimer();
    });

    function initGoogleMap() {
        const center = districtsData['Coimbatore'];
        map = L.map('mobilityMap', {
            zoomControl: true,
            attributionControl: false
        }).setView([center.lat, center.lng], center.zoom);

        // Genuine Google Maps Streets Layer
        googleStreetsLayer = L.tileLayer('https://mt{s}.google.com/vt/lyrs=m&x={x}&y={y}&z={z}', {
            subdomains: ['0', '1', '2', '3'],
            maxZoom: 20
        }).addTo(map);

        // Google Satellite Hybrid Layer
        googleHybridLayer = L.tileLayer('https://mt{s}.google.com/vt/lyrs=y&x={x}&y={y}&z={z}', {
            subdomains: ['0', '1', '2', '3'],
            maxZoom: 20
        });
    }

    function switchGoogleLayer(mode) {
        const btnStreets = document.getElementById('btnMapStreets');
        const btnSat = document.getElementById('btnMapSatellite');

        if (mode === 'hybrid') {
            if (map.hasLayer(googleStreetsLayer)) map.removeLayer(googleStreetsLayer);
            if (!map.hasLayer(googleHybridLayer)) map.addLayer(googleHybridLayer);
            btnSat.className = 'px-3 py-1.5 rounded-lg bg-gradient-to-r from-amber-500 to-red-600 text-white shadow-sm';
            btnStreets.className = 'px-3 py-1.5 rounded-lg text-slate-600 dark:text-zinc-300 hover:text-red-600';
        } else {
            if (map.hasLayer(googleHybridLayer)) map.removeLayer(googleHybridLayer);
            if (!map.hasLayer(googleStreetsLayer)) map.addLayer(googleStreetsLayer);
            btnStreets.className = 'px-3 py-1.5 rounded-lg bg-gradient-to-r from-amber-500 to-red-600 text-white shadow-sm';
            btnSat.className = 'px-3 py-1.5 rounded-lg text-slate-600 dark:text-zinc-300 hover:text-red-600';
        }
    }

    function selectDistrict(distKey, fly = true) {
        if (!districtsData[distKey]) return;
        currentDistrict = distKey;

        const selectEl = document.getElementById('districtSelect');
        if (selectEl && selectEl.value !== distKey) {
            selectEl.value = distKey;
        }

        document.getElementById('selectedDistrictLabel').innerText = districtsData[distKey].name;

        const dInfo = districtsData[distKey];
        if (map && fly) {
            map.flyTo([dInfo.lat, dInfo.lng], dInfo.zoom, { duration: 1.0 });
        }

        fetchOnlineDrivers(true);
    }

    async function fetchOnlineDrivers(manual = false) {
        countdownSec = 5;
        try {
            const res = await fetch(`/api/drivers/online-locations?district=${encodeURIComponent(currentDistrict)}&t=${Date.now()}`);
            if (!res.ok) throw new Error(`HTTP ${res.status}`);
            const json = await res.json();

            if (json.status && Array.isArray(json.online_drivers)) {
                onlineDriversList = json.online_drivers;
                updateMapMarkers(onlineDriversList);
                renderDriverSideList(onlineDriversList);
                document.getElementById('onlineCountBadge').innerText = `${onlineDriversList.length} Online`;
                document.getElementById('lastSyncTime').innerText = `Last ping: ${new Date().toLocaleTimeString()}`;
            }
        } catch (err) {
            console.error('Zone telemetry notice:', err);
        }
    }

    function updateMapMarkers(drivers) {
        const currentIds = new Set();

        drivers.forEach(d => {
            const lat = parseFloat(d.current_lat);
            const lng = parseFloat(d.current_lng);
            if (isNaN(lat) || isNaN(lng)) return;

            currentIds.add(d.id);
            const vis = getVehicleVisual(d.vehicle_type, d.vehicle_category);
            const heading = parseFloat(d.heading || 0);

            const markerHtml = `
                <div class="vehicle-asset-marker" id="marker-wrap-${d.id}">
                    <div class="vehicle-pulse-ring" style="background-color: ${vis.ringColor};"></div>
                    <img src="${vis.iconUrl}" alt="${vis.name}" class="vehicle-asset-img" style="transform: rotate(${heading}deg);">
                </div>
            `;

            const icon = L.divIcon({
                className: 'driver-live-marker',
                html: markerHtml,
                iconSize: [44, 44],
                iconAnchor: [22, 22]
            });

            const popupContent = `
                <div style="font-family: Plus Jakarta Sans, sans-serif; font-size: 12px; min-width: 195px; padding: 4px;">
                    <div style="display: flex; align-items: center; justify-content: space-between; border-bottom: 1px solid #FDE68A; padding-bottom: 6px; margin-bottom: 6px;">
                        <span style="font-weight: 800; font-size: 13px; color: #0F172A;">${d.name}</span>
                        <span style="font-size: 10px; font-weight: bold; padding: 2px 7px; border-radius: 999px; background-color: #ECFDF5; color: #059669;">ONLINE</span>
                    </div>
                    <div style="font-size: 11px; color: #334155; line-height: 1.6;">
                        <div><strong>${vis.name}</strong> • ${d.vehicle_number || '-'}</div>
                        <div>Phone: <strong>${d.phone || '-'}</strong></div>
                        <div>Location: <strong>${d.area || '-'}</strong>${d.district ? ', ' + d.district : ''}</div>
                        <div>Speed: <strong>${d.speed || 0} km/h</strong></div>
                        <div style="color: #94A3B8; font-size: 10px; margin-top: 4px;">ID: ${d.driver_id}</div>
                    </div>
                </div>
            `;

            if (driverMarkers[d.id]) {
                driverMarkers[d.id].setLatLng([lat, lng]);
                driverMarkers[d.id].setIcon(icon);
                driverMarkers[d.id].setPopupContent(popupContent);
            } else {
                const marker = L.marker([lat, lng], { icon }).addTo(map);
                marker.bindPopup(popupContent);
                driverMarkers[d.id] = marker;
            }
        });

        for (const [id, marker] of Object.entries(driverMarkers)) {
            if (!currentIds.has(parseInt(id))) {
                map.removeLayer(marker);
                delete driverMarkers[id];
            }
        }
    }

    function renderDriverSideList(drivers) {
        const container = document.getElementById('driverListContainer');
        const q = (document.getElementById('zoneDriverSearch')?.value || '').trim().toLowerCase();
        container.innerHTML = '';

        const filtered = q ? drivers.filter(d =>
            (d.name || '').toLowerCase().includes(q) ||
            (d.driver_id || '').toLowerCase().includes(q) ||
            (d.vehicle_number || '').toLowerCase().includes(q) ||
            (d.vehicle_category || '').toLowerCase().includes(q) ||
            (d.area || '').toLowerCase().includes(q)
        ) : drivers;

        if (filtered.length === 0) {
            container.innerHTML = `
                <div class="h-full flex flex-col items-center justify-center text-center p-6 text-slate-400">
                    <div class="w-12 h-12 rounded-2xl bg-[#F4F5F7] dark:bg-zinc-800 flex items-center justify-center text-xl mb-2 text-amber-500">
                        <i class="fa-solid fa-taxi"></i>
                    </div>
                    <h4 class="font-bold text-xs text-slate-700 dark:text-zinc-300">No Online Drivers</h4>
                    <p class="text-[11px] text-slate-400 mt-1">No live GPS drivers currently online in ${districtsData[currentDistrict]?.name || currentDistrict}.</p>
                </div>
            `;
            return;
        }

        filtered.forEach(d => {
            const vis = getVehicleVisual(d.vehicle_type, d.vehicle_category);
            const card = document.createElement('div');
            card.className = 'p-3.5 rounded-2xl border border-amber-100/80 dark:border-zinc-800 bg-[#FFFDF8] dark:bg-zinc-800/50 hover:bg-amber-50/70 dark:hover:bg-zinc-800 hover:border-amber-300 cursor-pointer transition-all space-y-2';
            card.onclick = () => focusDriverOnMap(d.id, d.current_lat, d.current_lng);

            card.innerHTML = `
                <div class="flex items-center justify-between gap-2">
                    <div class="flex items-center gap-2.5">
                        <div class="w-9 h-9 rounded-xl bg-white dark:bg-zinc-900 border border-amber-100 dark:border-zinc-700 flex items-center justify-center p-1 shadow-xs">
                            <img src="${vis.iconUrl}" alt="${vis.name}" class="w-6 h-6 object-contain">
                        </div>
                        <div>
                            <div class="flex items-center gap-1.5">
                                <h4 class="font-extrabold text-slate-900 dark:text-white text-xs">${d.name}</h4>
                                <span class="w-1.5 h-1.5 rounded-full bg-emerald-500 animate-pulse"></span>
                            </div>
                            <span class="text-[10px] text-slate-400 font-mono">${d.driver_id}</span>
                        </div>
                    </div>
                    <span class="px-2 py-0.5 rounded-full text-[10px] font-bold bg-amber-50 dark:bg-zinc-900 text-red-600 dark:text-amber-400 border border-amber-200 dark:border-zinc-700">
                        ${vis.name}
                    </span>
                </div>

                <div class="flex items-center justify-between text-[11px] text-slate-600 dark:text-zinc-400 pt-1.5 border-t border-amber-100/60 dark:border-zinc-700/60">
                    <span class="flex items-center gap-1">
                        <i class="fa-solid fa-location-dot text-[10px] text-red-600"></i>
                        <strong>${d.area || d.district || '-'}</strong>
                    </span>
                    <span class="font-mono text-[10px]">${d.vehicle_number || '-'}</span>
                    <span class="text-[10px] text-emerald-600 dark:text-emerald-400 font-bold">
                        ${d.speed || 0} km/h
                    </span>
                </div>
            `;
            container.appendChild(card);
        });
    }

    function focusDriverOnMap(id, lat, lng) {
        if (!lat || !lng) return;
        map.flyTo([lat, lng], 16, { duration: 1.0 });
        if (driverMarkers[id]) {
            driverMarkers[id].openPopup();
        }
    }

    function startAutoSyncTimer() {
        if (countdownInterval) clearInterval(countdownInterval);
        countdownInterval = setInterval(() => {
            countdownSec--;
            if (countdownSec <= 0) {
                countdownSec = 5;
                fetchOnlineDrivers();
            }
            const el = document.getElementById('refreshCountdown');
            if (el) el.innerText = `${countdownSec}s`;
        }, 1000);
    }
</script>
@endsection
