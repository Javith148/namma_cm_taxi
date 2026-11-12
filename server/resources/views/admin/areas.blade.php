@extends('admin.layout')

@section('title', 'Zone - Live Telemetry & District Fleet Radar')

@section('content')
<div class="space-y-5">

    <!-- Top Action & Status Bar -->
    <div class="bg-white dark:bg-slate-900 p-4 rounded-2xl border border-slate-200/80 dark:border-slate-800 shadow-dropx flex flex-col md:flex-row items-start md:items-center justify-between gap-4">
        <div>
            <div class="flex items-center gap-2">
                <span class="w-3 h-3 rounded-full bg-emerald-500 animate-pulse"></span>
                <h1 class="text-xl font-black text-slate-900 dark:text-white tracking-tight">Zone • Live GPS Telemetry Radar</h1>
            </div>
            <p class="text-xs text-slate-500 dark:text-slate-400 mt-0.5">Real-time driver tracking with 5-second API stream, district filtering, and vehicle-type markers</p>
        </div>

        <div class="flex flex-wrap items-center gap-2.5">
            <div class="px-3 py-1.5 rounded-xl bg-slate-100 dark:bg-slate-800 text-xs font-semibold text-slate-700 dark:text-slate-300 flex items-center gap-2 border border-slate-200 dark:border-slate-700">
                <i class="fa-solid fa-satellite-dish text-emerald-500 animate-spin" style="animation-duration: 3s;"></i>
                <span>Auto-refresh: <strong id="refreshCountdown" class="text-emerald-600 dark:text-emerald-400">5s</strong></span>
            </div>

            <button onclick="fetchOnlineDrivers(true)" class="inline-flex items-center gap-1.5 px-3 py-1.5 bg-emerald-600 hover:bg-emerald-700 text-white rounded-xl text-xs font-bold transition shadow-xs">
                <i class="fa-solid fa-rotate text-xs"></i>
                <span>Sync Now</span>
            </button>
        </div>
    </div>

    <!-- Main Grid: Left Side Filter & Online Drivers (4 Cols) | Right Side Leaflet Map (8 Cols) -->
    <div class="grid grid-cols-1 lg:grid-cols-12 gap-5">

        <!-- Left Side: District Tabs & Online Drivers List -->
        <div class="lg:col-span-4 bg-white dark:bg-slate-900 rounded-2xl border border-slate-200/80 dark:border-slate-800 shadow-dropx p-4 space-y-4 flex flex-col h-[700px]">
            
            <!-- 1. District Selector Pills -->
            <div>
                <label class="block text-[11px] font-bold uppercase tracking-wider text-slate-400 mb-2">Select District</label>
                <div class="flex flex-wrap gap-1.5" id="districtPills">
                    @foreach($districts as $dKey => $dVal)
                        <button type="button" 
                            onclick="selectDistrict('{{ $dKey }}')" 
                            id="btn-dist-{{ $dKey }}"
                            class="district-pill px-3 py-1.5 rounded-xl text-xs font-bold transition-all {{ $dKey === 'Coimbatore' ? 'bg-amber-500 text-white shadow-xs' : 'bg-slate-100 dark:bg-slate-800 text-slate-700 dark:text-slate-300 hover:bg-slate-200 dark:hover:bg-slate-700' }}">
                            {{ $dVal['name'] }}
                        </button>
                    @endforeach
                </div>
            </div>

            <!-- 2. Online Drivers Header in Selected District -->
            <div class="pt-2 border-t border-slate-100 dark:border-slate-800 flex items-center justify-between">
                <div>
                    <h2 class="text-xs font-bold uppercase tracking-wider text-slate-900 dark:text-white flex items-center gap-1.5">
                        <i class="fa-solid fa-users text-amber-500"></i>
                        <span>Online Drivers in <span id="selectedDistrictLabel" class="text-amber-500">Coimbatore</span></span>
                    </h2>
                    <p class="text-[10px] text-slate-400">Click a driver to focus on live GPS map</p>
                </div>
                <span id="onlineCountBadge" class="px-2 py-0.5 rounded-full text-xs font-black bg-emerald-100 dark:bg-emerald-950/60 text-emerald-700 dark:text-emerald-400 border border-emerald-300 dark:border-emerald-800">
                    {{ count($onlineDrivers) }} Online
                </span>
            </div>

            <!-- 3. Scrollable Online Drivers List -->
            <div id="driverListContainer" class="flex-1 overflow-y-auto space-y-2 pr-1 divide-y divide-transparent">
                <!-- Dynamically rendered via JS -->
            </div>

            <!-- 4. District Operational Hubs Accordion/Section -->
            <div class="pt-3 border-t border-slate-100 dark:border-slate-800">
                <button type="button" onclick="toggleHubsList()" class="w-full flex items-center justify-between text-xs font-bold text-slate-600 dark:text-slate-400 hover:text-slate-900 dark:hover:text-white transition">
                    <span class="flex items-center gap-1.5">
                        <i class="fa-solid fa-map-pin text-blue-500 text-[11px]"></i>
                        <span>District Hubs (<span id="hubsCountLabel">14</span>)</span>
                    </span>
                    <i id="hubsChevron" class="fa-solid fa-chevron-down text-[10px] transition-transform"></i>
                </button>
                <div id="hubsContainer" class="hidden mt-2 max-h-36 overflow-y-auto space-y-1.5 pr-1 text-xs">
                    <!-- Populated dynamically -->
                </div>
            </div>

        </div>

        <!-- Right Side: Interactive Leaflet Map (8 Cols) -->
        <div class="lg:col-span-8 bg-white dark:bg-slate-900 rounded-2xl border border-slate-200/80 dark:border-slate-800 shadow-dropx p-4 flex flex-col h-[700px]">
            
            <!-- Map Legend Header -->
            <div class="flex flex-wrap items-center justify-between pb-3 border-b border-slate-100 dark:border-slate-800 mb-3 gap-2">
                <div class="flex items-center gap-2">
                    <i class="fa-solid fa-compass text-amber-500 text-sm"></i>
                    <h3 class="font-bold text-xs text-slate-900 dark:text-white">Active District Radar Map</h3>
                </div>

                <!-- Vehicle Type Color Legend (matching Namma Taxi User App) -->
                <div class="flex flex-wrap items-center gap-3 text-[11px]">
                    <span class="flex items-center gap-1.5 text-amber-600 dark:text-amber-400 font-semibold">
                        <span class="w-2.5 h-2.5 rounded-full bg-amber-500"></span> Auto
                    </span>
                    <span class="flex items-center gap-1.5 text-blue-600 dark:text-blue-400 font-semibold">
                        <span class="w-2.5 h-2.5 rounded-full bg-blue-600"></span> Mini Cab
                    </span>
                    <span class="flex items-center gap-1.5 text-yellow-600 dark:text-yellow-400 font-semibold">
                        <span class="w-2.5 h-2.5 rounded-full bg-yellow-400"></span> Sedan
                    </span>
                    <span class="flex items-center gap-1.5 text-purple-600 dark:text-purple-400 font-semibold">
                        <span class="w-2.5 h-2.5 rounded-full bg-purple-600"></span> SUV
                    </span>
                    <span class="flex items-center gap-1.5 text-emerald-600 dark:text-emerald-400 font-semibold">
                        <span class="w-2.5 h-2.5 rounded-full bg-emerald-500"></span> Bike
                    </span>
                </div>
            </div>

            <!-- Leaflet Map Container -->
            <div id="mobilityMap" class="flex-1 rounded-xl overflow-hidden border border-slate-200 dark:border-slate-800 z-10 relative"></div>
            
            <!-- Map Bottom Controls / Status -->
            <div class="mt-3 pt-2.5 border-t border-slate-100 dark:border-slate-800 flex items-center justify-between text-xs text-slate-500 dark:text-slate-400">
                <div class="flex items-center gap-2">
                    <span class="w-2 h-2 rounded-full bg-emerald-500 animate-ping"></span>
                    <span>5-Second Real-Time Telemetry Stream Active</span>
                </div>
                <div id="lastSyncTime" class="text-[11px] font-mono text-slate-400">
                    Last ping: Just now
                </div>
            </div>
        </div>

    </div>

</div>
@endsection

@section('scripts')
<style>
/* Custom Vehicle Marker Styling (DropX & Namma Taxi Style) */
.vehicle-marker-wrapper {
    position: relative;
    cursor: pointer;
    transition: transform 0.2s ease-out;
}
.vehicle-marker-wrapper:hover {
    transform: scale(1.15);
    z-index: 1000 !important;
}

/* Pulsing radar circle around online vehicle */
.vehicle-pulse-ring {
    position: absolute;
    top: -5px;
    left: -5px;
    width: 42px;
    height: 42px;
    border-radius: 50%;
    animation: markerPulse 2s infinite ease-out;
    opacity: 0.6;
    pointer-events: none;
}

@keyframes markerPulse {
    0% { transform: scale(0.85); opacity: 0.9; }
    70% { transform: scale(1.4); opacity: 0; }
    100% { transform: scale(1.4); opacity: 0; }
}

.vehicle-pin {
    width: 32px;
    height: 32px;
    border-radius: 50%;
    display: flex;
    align-items: center;
    justify-content: center;
    border: 2.5px solid #FFFFFF;
    box-shadow: 0 4px 10px rgba(0, 0, 0, 0.35);
    font-size: 14px;
    color: #FFFFFF;
}

/* Specific Vehicle Pin Colors */
.pin-auto {
    background: linear-gradient(135deg, #F59E0B 0%, #D97706 100%);
    border-color: #FEF3C7;
}
.pin-bike {
    background: linear-gradient(135deg, #10B981 0%, #059669 100%);
    border-color: #D1FAE5;
}
.pin-mini {
    background: linear-gradient(135deg, #2563EB 0%, #1D4ED8 100%);
    border-color: #DBEAFE;
}
.pin-sedan {
    background: linear-gradient(135deg, #FBBF24 0%, #B45309 100%);
    color: #0F172A;
    border-color: #FEF3C7;
}
.pin-suv {
    background: linear-gradient(135deg, #8B5CF6 0%, #6D28D9 100%);
    border-color: #EDE9FE;
}

/* Vehicle Direction Tip Indicator */
.vehicle-heading-indicator {
    position: absolute;
    top: -6px;
    left: 12px;
    width: 0;
    height: 0;
    border-left: 4px solid transparent;
    border-right: 4px solid transparent;
    border-bottom: 7px solid #10B981;
}

/* Hub Marker */
.hub-pin {
    width: 26px;
    height: 26px;
    border-radius: 50%;
    background: #0284C7;
    color: white;
    display: flex;
    align-items: center;
    justify-content: center;
    border: 2px solid white;
    box-shadow: 0 2px 6px rgba(0,0,0,0.25);
    font-size: 11px;
}
</style>

<script>
    const districtsData = @json($districts);
    let currentDistrict = 'Coimbatore';
    let map = null;
    let driverMarkers = {};
    let hubMarkers = [];
    let onlineDriversList = [];
    let countdownSec = 5;
    let countdownInterval = null;

    // Vehicle Type Configuration (Icons & Badges)
    const vehicleConfig = {
        'auto': {
            name: 'Auto Rickshaw',
            pinClass: 'pin-auto',
            ringColor: '#F59E0B',
            faIcon: 'fa-solid fa-taxi',
            badgeBg: 'bg-amber-50 dark:bg-amber-950/40 text-amber-700 dark:text-amber-400 border-amber-200 dark:border-amber-800'
        },
        'bike': {
            name: 'Bike (2-Wheeler)',
            pinClass: 'pin-bike',
            ringColor: '#10B981',
            faIcon: 'fa-solid fa-motorcycle',
            badgeBg: 'bg-emerald-50 dark:bg-emerald-950/40 text-emerald-700 dark:text-emerald-400 border-emerald-200 dark:border-emerald-800'
        },
        'mini': {
            name: 'Mini Cab',
            pinClass: 'pin-mini',
            ringColor: '#2563EB',
            faIcon: 'fa-solid fa-car',
            badgeBg: 'bg-blue-50 dark:bg-blue-950/40 text-blue-700 dark:text-blue-400 border-blue-200 dark:border-blue-800'
        },
        'sedan': {
            name: 'Prime Sedan',
            pinClass: 'pin-sedan',
            ringColor: '#FBBF24',
            faIcon: 'fa-solid fa-car-side',
            badgeBg: 'bg-yellow-50 dark:bg-yellow-950/40 text-yellow-800 dark:text-yellow-400 border-yellow-200 dark:border-yellow-800'
        },
        'suv': {
            name: 'Prime SUV',
            pinClass: 'pin-suv',
            ringColor: '#8B5CF6',
            faIcon: 'fa-solid fa-van-shuttle',
            badgeBg: 'bg-purple-50 dark:bg-purple-950/40 text-purple-700 dark:text-purple-400 border-purple-200 dark:border-purple-800'
        }
    };

    // Initialize Map on Page Load
    document.addEventListener('DOMContentLoaded', () => {
        initLeafletMap();
        selectDistrict('Coimbatore', false);
        fetchOnlineDrivers();
        startAutoSyncTimer();
    });

    function initLeafletMap() {
        const center = districtsData['Coimbatore'];
        map = L.map('mobilityMap', {
            zoomControl: true,
            attributionControl: false
        }).setView([center.lat, center.lng], center.zoom);

        // Clean OpenStreetMap tiles
        L.tileLayer('https://{s}.tile.openstreetmap.org/{z}/{x}/{y}.png', {
            maxZoom: 19
        }).addTo(map);
    }

    // When admin clicks a District pill
    function selectDistrict(distKey, fly = true) {
        if (!districtsData[distKey]) return;
        currentDistrict = distKey;

        // 1. Update UI Buttons
        document.querySelectorAll('.district-pill').forEach(btn => {
            btn.className = 'district-pill px-3 py-1.5 rounded-xl text-xs font-bold transition-all bg-slate-100 dark:bg-slate-800 text-slate-700 dark:text-slate-300 hover:bg-slate-200 dark:hover:bg-slate-700';
        });
        const activeBtn = document.getElementById(`btn-dist-${distKey}`);
        if (activeBtn) {
            activeBtn.className = 'district-pill px-3 py-1.5 rounded-xl text-xs font-bold transition-all bg-amber-500 text-white shadow-xs';
        }

        // 2. Update Label
        document.getElementById('selectedDistrictLabel').innerText = distKey;

        // 3. Move Map Center
        const dInfo = districtsData[distKey];
        if (map && fly) {
            map.flyTo([dInfo.lat, dInfo.lng], dInfo.zoom, { duration: 1.2 });
        }

        // 4. Render District Hubs
        renderDistrictHubs(dInfo.hubs || []);

        // 5. Fetch online drivers in this district
        fetchOnlineDrivers(true);
    }

    // Render District Hubs in the collapsible list
    function renderDistrictHubs(hubs) {
        // Clear previous hub markers
        hubMarkers.forEach(m => map.removeLayer(m));
        hubMarkers = [];

        document.getElementById('hubsCountLabel').innerText = hubs.length;
        const container = document.getElementById('hubsContainer');
        container.innerHTML = '';

        hubs.forEach(h => {
            // Add Hub Marker on Map
            const hubIcon = L.divIcon({
                className: 'hub-marker',
                html: `<div class="hub-pin" title="${h.name}"><i class="fa-solid fa-building"></i></div>`,
                iconSize: [26, 26],
                iconAnchor: [13, 13]
            });
            const marker = L.marker([h.lat, h.lng], { icon: hubIcon }).addTo(map);
            marker.bindPopup(`
                <div style="font-family: inherit; font-size: 12px; padding: 4px;">
                    <div style="font-weight: bold; color: #0284C7; font-size: 13px;">${h.name} Hub</div>
                    <div style="color: #64748B; font-size: 11px;">Zone: ${h.zone}</div>
                    <div style="margin-top: 4px; font-weight: 600; color: #10B981;">● Active Operational Area</div>
                </div>
            `);
            hubMarkers.push(marker);

            // Add item to collapsible list
            const item = document.createElement('div');
            item.className = 'p-2 rounded-lg bg-slate-50 dark:bg-slate-800/60 hover:bg-blue-50 dark:hover:bg-blue-950/30 border border-slate-100 dark:border-slate-800 flex items-center justify-between cursor-pointer transition';
            item.onclick = () => {
                map.flyTo([h.lat, h.lng], 15, { duration: 1 });
                marker.openPopup();
            };
            item.innerHTML = `
                <div class="flex items-center gap-2">
                    <i class="fa-solid fa-location-dot text-blue-500 text-xs"></i>
                    <div>
                        <span class="font-bold text-slate-800 dark:text-slate-200 text-xs">${h.name}</span>
                        <span class="text-[10px] text-slate-400 block">${h.zone}</span>
                    </div>
                </div>
                <i class="fa-solid fa-arrow-up-right-from-square text-[10px] text-slate-400"></i>
            `;
            container.appendChild(item);
        });
    }

    // Toggle Collapsible Hubs Container
    function toggleHubsList() {
        const c = document.getElementById('hubsContainer');
        const chevron = document.getElementById('hubsChevron');
        if (c.classList.contains('hidden')) {
            c.classList.remove('hidden');
            chevron.classList.add('rotate-180');
        } else {
            c.classList.add('hidden');
            chevron.classList.remove('rotate-180');
        }
    }

    // Fetch Online Drivers via API: GET /api/drivers/online-locations?district=...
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
            console.error('Zone Telemetry sync notice:', err);
        }
    }

    // Render Driver Markers with Custom Vehicle Icons
    function updateMapMarkers(drivers) {
        const currentIds = new Set();

        drivers.forEach(d => {
            currentIds.add(d.id);
            const typeConfig = vehicleConfig[d.vehicle_type] || vehicleConfig['mini'];
            const lat = parseFloat(d.current_lat);
            const lng = parseFloat(d.current_lng);

            if (isNaN(lat) || isNaN(lng)) return;

            // HTML for custom vehicle marker
            const markerHtml = `
                <div class="vehicle-marker-wrapper" id="marker-wrap-${d.id}">
                    <div class="vehicle-pulse-ring" style="background-color: ${typeConfig.ringColor};"></div>
                    <div class="vehicle-pin ${typeConfig.pinClass}" title="${d.name} (${typeConfig.name})">
                        <i class="${typeConfig.faIcon}"></i>
                    </div>
                    ${d.heading ? `<div class="vehicle-heading-indicator" style="transform: rotate(${d.heading}deg);"></div>` : ''}
                </div>
            `;

            const icon = L.divIcon({
                className: 'driver-live-marker',
                html: markerHtml,
                iconSize: [32, 32],
                iconAnchor: [16, 16]
            });

            const popupContent = `
                <div style="font-family: inherit; font-size: 12px; min-width: 190px; padding: 4px;">
                    <div style="display: flex; align-items: center; justify-content: space-between; border-bottom: 1px solid #E2E8F0; padding-bottom: 5px; margin-bottom: 5px;">
                        <span style="font-weight: 800; font-size: 13px; color: #0F172A;">${d.name}</span>
                        <span style="font-size: 10px; font-weight: bold; padding: 2px 6px; border-radius: 6px; background-color: #ECFDF5; color: #059669;">ONLINE</span>
                    </div>
                    <div style="font-size: 11px; color: #475569; line-height: 1.5;">
                        <div>🚕 <strong>${typeConfig.name}</strong> • ${d.vehicle_number}</div>
                        <div>📞 <strong>${d.phone}</strong></div>
                        <div>📍 <strong>${d.area}</strong>, ${d.district}</div>
                        <div>⚡ Speed: <strong>${d.speed || 0} km/h</strong></div>
                        <div style="color: #94A3B8; font-size: 10px; margin-top: 4px;">ID: ${d.driver_id}</div>
                    </div>
                </div>
            `;

            if (driverMarkers[d.id]) {
                // Smoothly update position if already on map
                driverMarkers[d.id].setLatLng([lat, lng]);
                driverMarkers[d.id].setIcon(icon);
                driverMarkers[d.id].setPopupContent(popupContent);
            } else {
                // Create new marker
                const marker = L.marker([lat, lng], { icon }).addTo(map);
                marker.bindPopup(popupContent);
                driverMarkers[d.id] = marker;
            }
        });

        // Remove markers of drivers who went offline
        for (const [id, marker] of Object.entries(driverMarkers)) {
            if (!currentIds.has(parseInt(id))) {
                map.removeLayer(marker);
                delete driverMarkers[id];
            }
        }
    }

    // Render the List of Online Drivers in the Side Panel
    function renderDriverSideList(drivers) {
        const container = document.getElementById('driverListContainer');
        container.innerHTML = '';

        if (drivers.length === 0) {
            container.innerHTML = `
                <div class="h-full flex flex-col items-center justify-center text-center p-6 text-slate-400">
                    <div class="w-12 h-12 rounded-2xl bg-slate-100 dark:bg-slate-800 flex items-center justify-center text-xl mb-2 text-slate-400">
                        <i class="fa-solid fa-car-tunnel"></i>
                    </div>
                    <h4 class="font-bold text-xs text-slate-700 dark:text-slate-300">No Drivers Online</h4>
                    <p class="text-[11px] text-slate-400 mt-1">There are currently no active driver partners online in ${currentDistrict}.</p>
                </div>
            `;
            return;
        }

        drivers.forEach(d => {
            const typeConfig = vehicleConfig[d.vehicle_type] || vehicleConfig['mini'];
            const card = document.createElement('div');
            card.className = 'p-3 rounded-xl border border-slate-100 dark:border-slate-800 bg-slate-50/70 dark:bg-slate-800/50 hover:bg-amber-500/10 dark:hover:bg-amber-500/10 hover:border-amber-300 dark:hover:border-amber-700 cursor-pointer transition-all space-y-2';
            card.onclick = () => focusDriverOnMap(d.id, d.current_lat, d.current_lng);

            card.innerHTML = `
                <div class="flex items-center justify-between">
                    <div class="flex items-center gap-2.5">
                        <div class="w-8 h-8 rounded-lg flex items-center justify-center ${typeConfig.pinClass} text-xs shadow-xs">
                            <i class="${typeConfig.faIcon}"></i>
                        </div>
                        <div>
                            <div class="flex items-center gap-1.5">
                                <h4 class="font-black text-slate-900 dark:text-white text-xs">${d.name}</h4>
                                <span class="w-1.5 h-1.5 rounded-full bg-emerald-500 animate-pulse"></span>
                            </div>
                            <span class="text-[10px] text-slate-400 font-mono">${d.driver_id}</span>
                        </div>
                    </div>
                    <span class="px-2 py-0.5 rounded-md text-[10px] font-bold border ${typeConfig.badgeBg}">
                        ${typeConfig.name}
                    </span>
                </div>

                <div class="flex items-center justify-between text-[11px] text-slate-600 dark:text-slate-400 pt-1.5 border-t border-slate-200/50 dark:border-slate-700/50">
                    <span class="flex items-center gap-1">
                        <i class="fa-solid fa-location-arrow text-[10px] text-amber-500"></i>
                        <strong>${d.area || 'City Area'}</strong>
                    </span>
                    <span class="flex items-center gap-1">
                        <i class="fa-solid fa-gauge text-[10px] text-emerald-500"></i>
                        <span>${d.speed || 0} km/h</span>
                    </span>
                    <span class="text-[10px] text-emerald-600 dark:text-emerald-400 font-semibold flex items-center gap-1">
                        <i class="fa-solid fa-satellite text-[10px]"></i> Live
                    </span>
                </div>
            `;
            container.appendChild(card);
        });
    }

    // Focus and pan to driver on map when clicked in side panel
    function focusDriverOnMap(id, lat, lng) {
        if (!lat || !lng) return;
        map.flyTo([lat, lng], 16, { duration: 1.2 });
        if (driverMarkers[id]) {
            driverMarkers[id].openPopup();
        }
    }

    // 5-Second Periodic Sync Timer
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
