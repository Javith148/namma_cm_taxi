import 'dart:async';

import 'package:flutter/material.dart';
import 'package:flutter_map/flutter_map.dart';
import 'package:geocoding/geocoding.dart';
import 'package:geolocator/geolocator.dart';
import 'package:google_fonts/google_fonts.dart';
import 'package:latlong2/latlong.dart' as ll;
import 'package:provider/provider.dart';

import '../../core/constants/app_colors.dart';
import '../../core/services/location_service.dart';
import '../../providers/ride_provider.dart';

class MapPickerResult {
  final String address;
  final double latitude;
  final double longitude;

  const MapPickerResult({
    required this.address,
    required this.latitude,
    required this.longitude,
  });

  @override
  String toString() => address;
}

class MapPickerScreen extends StatefulWidget {
  final String? initialAddress;
  final dynamic initialLatLng;
  final bool isPickup;

  const MapPickerScreen({
    super.key,
    this.initialAddress,
    this.initialLatLng,
    this.isPickup = false,
  });

  @override
  State<MapPickerScreen> createState() => _MapPickerScreenState();
}

class _MapPickerScreenState extends State<MapPickerScreen> {
  final MapController _mapController = MapController();
  late ll.LatLng _cameraTarget;
  bool _isDragging = false;
  bool _isResolvingAddress = false;
  String _pinnedAddress = 'Selecting location on map...';
  String _pinnedArea = 'Drag map to pin exact location';
  Timer? _debounceTimer;

  // Default coordinates (Chennai center: Anna Salai / Vadapalani)
  static const ll.LatLng _defaultLocation = ll.LatLng(13.0500, 80.2120);

  @override
  void initState() {
    super.initState();
    _cameraTarget = _parseLatLng(widget.initialLatLng) ?? _defaultLocation;
    _pinnedAddress = widget.isPickup
        ? 'Selecting pickup point...'
        : 'Selecting drop point...';
    _pinnedArea = widget.isPickup
        ? 'Drag map to pin exact pickup location'
        : 'Drag map to pin exact destination';

    if (widget.initialAddress != null && widget.initialAddress!.isNotEmpty) {
      _pinnedAddress = widget.initialAddress!;
    }

    _resolveCurrentOrInitialPosition();
  }

  @override
  void dispose() {
    _debounceTimer?.cancel();
    super.dispose();
  }

  ll.LatLng? _parseLatLng(dynamic value) {
    if (value == null) return null;
    try {
      final lat = (value.latitude as num).toDouble();
      final lng = (value.longitude as num).toDouble();
      return ll.LatLng(lat, lng);
    } catch (_) {
      return null;
    }
  }

  Future<void> _resolveCurrentOrInitialPosition() async {
    try {
      if (widget.initialLatLng != null) {
        final parsed = _parseLatLng(widget.initialLatLng);
        if (parsed != null) {
          setState(() {
            _cameraTarget = parsed;
          });
          _mapController.move(_cameraTarget, 16.5);
          _reverseGeocodeTarget(_cameraTarget);
          return;
        }
      }
      final pos = await Geolocator.getLastKnownPosition();
      if (pos != null) {
        final userTarget = ll.LatLng(pos.latitude, pos.longitude);
        setState(() {
          _cameraTarget = userTarget;
        });
        _mapController.move(_cameraTarget, 16.5);
      } else if (LocationService.lastLatitude != null && LocationService.lastLongitude != null) {
        final userTarget = ll.LatLng(LocationService.lastLatitude!, LocationService.lastLongitude!);
        setState(() {
          _cameraTarget = userTarget;
        });
        _mapController.move(_cameraTarget, 16.5);
      }
    } catch (_) {}

    _reverseGeocodeTarget(_cameraTarget);
  }

  Future<void> _reverseGeocodeTarget(ll.LatLng target) async {
    setState(() {
      _isResolvingAddress = true;
    });

    try {
      final webAddress = await LocationService.reverseGeocodeNominatim(
        target.latitude,
        target.longitude,
      );
      if (webAddress != null &&
          webAddress.isNotEmpty &&
          !webAddress.contains('(') &&
          mounted) {
        final parts = webAddress.split(',').map((e) => e.trim()).toList();
        setState(() {
          _pinnedAddress = webAddress;
          _pinnedArea = LocationService.removeWardFromAddress(
            parts.length > 1 ? parts.skip(1).join(', ') : webAddress,
          );
          _isResolvingAddress = false;
        });
        return;
      }
    } catch (_) {}

    try {
      final geocoding = Geocoding();
      final placemarks = await geocoding
          .placemarkFromCoordinates(target.latitude, target.longitude)
          .timeout(const Duration(seconds: 4));

      if (placemarks.isNotEmpty) {
        final p = placemarks.first;
        final List<String> primaryParts = [];
        final street = (p.street != null && p.street!.isNotEmpty)
            ? p.street!
            : (p.name ?? '');
        final subLocality = p.subLocality ?? '';
        final locality = p.locality ?? '';

        if (street.isNotEmpty && !street.contains('+')) {
          primaryParts.add(street);
        }
        if (subLocality.isNotEmpty && !primaryParts.contains(subLocality)) {
          primaryParts.add(subLocality);
        }
        if (locality.isNotEmpty && !primaryParts.contains(locality)) {
          primaryParts.add(locality);
        }

        final fullAddress = LocationService.removeWardFromAddress(
          primaryParts.isNotEmpty
            ? primaryParts.join(', ')
            : '${p.locality ?? 'Chennai'}, ${p.administrativeArea ?? 'Tamil Nadu'}',
        );

        if (mounted) {
          setState(() {
            _pinnedAddress = fullAddress;
            _pinnedArea = LocationService.removeWardFromAddress(
              '${p.subLocality ?? p.locality ?? ''} ${p.postalCode ?? ''}'.trim(),
            );
            if (_pinnedArea.isEmpty) _pinnedArea = 'Tamil Nadu, India';
            _isResolvingAddress = false;
          });
          return;
        }
      }
    } catch (_) {}

    // Fallback using nominatim if native geocoding doesn't return
    try {
      final webAddress = await LocationService.reverseGeocodeNominatim(
        target.latitude,
        target.longitude,
      );
      if (webAddress != null && webAddress.isNotEmpty && mounted) {
        setState(() {
          _pinnedAddress = webAddress;
          _pinnedArea = 'Pinned point on Google Map';
          _isResolvingAddress = false;
        });
        return;
      }
    } catch (_) {}

    if (mounted) {
      setState(() {
        _pinnedAddress =
            'Nearest place near ${target.latitude.toStringAsFixed(4)}, '
            '${target.longitude.toStringAsFixed(4)}';
        _pinnedArea = 'Selected location on map';
        _isResolvingAddress = false;
      });
    }
  }

  Future<void> _animateToUserLocation() async {
    try {
      final pos = await Geolocator.getCurrentPosition(
        locationSettings: const LocationSettings(
          accuracy: LocationAccuracy.high,
          timeLimit: Duration(seconds: 5),
        ),
      );
      final latLng = ll.LatLng(pos.latitude, pos.longitude);
      setState(() {
        _cameraTarget = latLng;
      });
      _mapController.move(latLng, 16.5);
      _reverseGeocodeTarget(latLng);
    } catch (e) {
      if (mounted) {
        ScaffoldMessenger.of(context).showSnackBar(
          const SnackBar(
            content: Text('Could not fetch current GPS location.'),
            duration: Duration(seconds: 2),
          ),
        );
      }
    }
  }

  void _zoomIn() {
    final currentZoom = _mapController.camera.zoom;
    if (currentZoom < 19) {
      _mapController.move(_cameraTarget, currentZoom + 1);
    }
  }

  void _zoomOut() {
    final currentZoom = _mapController.camera.zoom;
    if (currentZoom > 4) {
      _mapController.move(_cameraTarget, currentZoom - 1);
    }
  }

  @override
  Widget build(BuildContext context) {
    return Scaffold(
      backgroundColor: AppColors.background,
      body: Stack(
        children: [
          // 1. Google Maps Raster Tiles via flutter_map (No API Key Authorization Failure!)
          FlutterMap(
            mapController: _mapController,
            options: MapOptions(
              initialCenter: _cameraTarget,
              initialZoom: 16.0,
              minZoom: 4.0,
              maxZoom: 19.5,
              onPositionChanged: (camera, hasGesture) {
                if (hasGesture) {
                  _cameraTarget = camera.center;
                  if (!_isDragging) {
                    setState(() {
                      _isDragging = true;
                    });
                  }
                  _debounceTimer?.cancel();
                  _debounceTimer = Timer(const Duration(milliseconds: 500), () {
                    if (mounted) {
                      setState(() {
                        _isDragging = false;
                      });
                      _reverseGeocodeTarget(_cameraTarget);
                    }
                  });
                }
              },
            ),
            children: [
              TileLayer(
                urlTemplate:
                    'https://mt{s}.google.com/vt/lyrs=m&x={x}&y={y}&z={z}',
                subdomains: const ['0', '1', '2', '3'],
                fallbackUrl: 'https://{s}.basemaps.cartocdn.com/rastertiles/voyager/{z}/{x}/{y}.png',
                userAgentPackageName: 'com.example.nammataxi_user',
                maxZoom: 20,
                keepBuffer: 4,
                panBuffer: 2,
                tileDisplay: const TileDisplay.fadeIn(
                  duration: Duration(milliseconds: 100),
                ),
                errorTileCallback: (tile, error, stackTrace) {},
              ),
            ],
          ),

          // 2. Fixed Center Pin with Elevation & Tooltip
          Center(
            child: Padding(
              padding: const EdgeInsets.only(bottom: 38),
              child: Column(
                mainAxisSize: MainAxisSize.min,
                children: [
                  // Floating Tooltip above Pin
                  AnimatedOpacity(
                    duration: const Duration(milliseconds: 200),
                    opacity: _isDragging ? 0.0 : 1.0,
                    child: Container(
                      padding: const EdgeInsets.symmetric(
                        horizontal: 14,
                        vertical: 6,
                      ),
                      decoration: BoxDecoration(
                        color: Colors.black87,
                        borderRadius: BorderRadius.circular(20),
                        boxShadow: const [
                          BoxShadow(
                            color: Colors.black26,
                            blurRadius: 8,
                            offset: Offset(0, 3),
                          ),
                        ],
                      ),
                      child: Text(
                        widget.isPickup
                            ? 'Set pickup location here'
                            : 'Set drop location here',
                        style: GoogleFonts.inter(
                          fontSize: 11,
                          fontWeight: FontWeight.w700,
                          color: AppColors.white,
                        ),
                      ),
                    ),
                  ),

                  const SizedBox(height: 6),

                  // Pin Icon with dynamic lift animation when dragging
                  AnimatedContainer(
                    duration: const Duration(milliseconds: 150),
                    transform: Matrix4.translationValues(
                      0,
                      _isDragging ? -14 : 0,
                      0,
                    ),
                    child: Stack(
                      alignment: Alignment.center,
                      children: [
                        // Shadow under pin
                        Transform.translate(
                          offset: const Offset(0, 22),
                          child: AnimatedContainer(
                            duration: const Duration(milliseconds: 150),
                            width: _isDragging ? 18 : 12,
                            height: 6,
                            decoration: BoxDecoration(
                              color: Colors.black.withOpacity(
                                _isDragging ? 0.15 : 0.35,
                              ),
                              borderRadius: BorderRadius.circular(10),
                            ),
                          ),
                        ),

                        // Pin Graphic
                        Column(
                          mainAxisSize: MainAxisSize.min,
                          children: [
                            Container(
                              width: 44,
                              height: 44,
                              decoration: BoxDecoration(
                                color: widget.isPickup
                                    ? AppColors.success
                                    : AppColors.primaryRed,
                                shape: BoxShape.circle,
                                border: Border.all(
                                  color: AppColors.white,
                                  width: 3,
                                ),
                                boxShadow: const [
                                  BoxShadow(
                                    color: Colors.black38,
                                    blurRadius: 8,
                                    offset: Offset(0, 4),
                                  ),
                                ],
                              ),
                              child: const Center(
                                child: Icon(
                                  Icons.location_on_rounded,
                                  color: AppColors.primaryYellow,
                                  size: 26,
                                ),
                              ),
                            ),
                            Container(
                              width: 3,
                              height: 12,
                              color: widget.isPickup
                                  ? AppColors.success
                                  : AppColors.primaryRed,
                            ),
                          ],
                        ),
                      ],
                    ),
                  ),
                ],
              ),
            ),
          ),

          // 3. Top Floating Navigation Bar (Clean: Search bar removed as requested!)
          Positioned(
            top: 0,
            left: 0,
            right: 0,
            child: SafeArea(
              child: Padding(
                padding: const EdgeInsets.symmetric(
                  horizontal: 16,
                  vertical: 10,
                ),
                child: Row(
                  mainAxisAlignment: MainAxisAlignment.spaceBetween,
                  children: [
                    // Back button
                    Material(
                      color: AppColors.white,
                      shape: const CircleBorder(),
                      elevation: 4,
                      shadowColor: Colors.black26,
                      child: InkWell(
                        customBorder: const CircleBorder(),
                        onTap: () => Navigator.pop(context),
                        child: const Padding(
                          padding: EdgeInsets.all(12),
                          child: Icon(
                            Icons.arrow_back_rounded,
                            color: AppColors.textPrimary,
                            size: 22,
                          ),
                        ),
                      ),
                    ),

                    // Clean Status Pill (Indicates Mode: Pickup / Drop)
                    Container(
                      padding: const EdgeInsets.symmetric(
                        horizontal: 16,
                        vertical: 10,
                      ),
                      decoration: BoxDecoration(
                        color: AppColors.white,
                        borderRadius: BorderRadius.circular(24),
                        boxShadow: [
                          BoxShadow(
                            color: Colors.black.withOpacity(0.1),
                            blurRadius: 10,
                            offset: const Offset(0, 3),
                          ),
                        ],
                      ),
                      child: Row(
                        mainAxisSize: MainAxisSize.min,
                        children: [
                          Container(
                            width: 10,
                            height: 10,
                            decoration: BoxDecoration(
                              shape: BoxShape.circle,
                              color: widget.isPickup
                                  ? AppColors.success
                                  : AppColors.primaryRed,
                            ),
                          ),
                          const SizedBox(width: 8),
                          Text(
                            widget.isPickup
                                ? 'Pin Pickup Location'
                                : 'Pin Drop Destination',
                            style: GoogleFonts.poppins(
                              fontSize: 13,
                              fontWeight: FontWeight.w700,
                              color: AppColors.textPrimary,
                            ),
                          ),
                        ],
                      ),
                    ),

                    const SizedBox(width: 44), // Balances the back button
                  ],
                ),
              ),
            ),
          ),

          // 4. Floating Map Controls (Locate Me + Zoom +/-)
          Positioned(
            right: 16,
            bottom: 230,
            child: Column(
              mainAxisSize: MainAxisSize.min,
              children: [
                // Zoom In
                Material(
                  color: AppColors.white,
                  shape: const CircleBorder(),
                  elevation: 3,
                  shadowColor: Colors.black26,
                  child: InkWell(
                    customBorder: const CircleBorder(),
                    onTap: _zoomIn,
                    child: const Padding(
                      padding: EdgeInsets.all(10),
                      child: Icon(
                        Icons.add_rounded,
                        size: 22,
                        color: AppColors.textPrimary,
                      ),
                    ),
                  ),
                ),
                const SizedBox(height: 8),
                // Zoom Out
                Material(
                  color: AppColors.white,
                  shape: const CircleBorder(),
                  elevation: 3,
                  shadowColor: Colors.black26,
                  child: InkWell(
                    customBorder: const CircleBorder(),
                    onTap: _zoomOut,
                    child: const Padding(
                      padding: EdgeInsets.all(10),
                      child: Icon(
                        Icons.remove_rounded,
                        size: 22,
                        color: AppColors.textPrimary,
                      ),
                    ),
                  ),
                ),
                const SizedBox(height: 12),
                // GPS Locate Me Button
                FloatingActionButton(
                  heroTag: 'map_locate_me_fab',
                  backgroundColor: AppColors.white,
                  foregroundColor: AppColors.primaryRed,
                  elevation: 4,
                  shape: RoundedRectangleBorder(
                    borderRadius: BorderRadius.circular(16),
                  ),
                  onPressed: _animateToUserLocation,
                  child: const Icon(Icons.my_location_rounded, size: 24),
                ),
              ],
            ),
          ),

          // 5. Bottom Location Confirmation Card
          Positioned(
            left: 0,
            right: 0,
            bottom: 0,
            child: Container(
              padding: const EdgeInsets.fromLTRB(20, 16, 20, 24),
              decoration: const BoxDecoration(
                color: AppColors.white,
                borderRadius: BorderRadius.vertical(top: Radius.circular(28)),
                boxShadow: [
                  BoxShadow(
                    color: Colors.black12,
                    blurRadius: 20,
                    offset: Offset(0, -4),
                  ),
                ],
              ),
              child: SafeArea(
                top: false,
                child: Column(
                  mainAxisSize: MainAxisSize.min,
                  crossAxisAlignment: CrossAxisAlignment.start,
                  children: [
                    // Pull Handle Indicator
                    Center(
                      child: Container(
                        width: 40,
                        height: 4,
                        decoration: BoxDecoration(
                          color: AppColors.border,
                          borderRadius: BorderRadius.circular(2),
                        ),
                      ),
                    ),

                    const SizedBox(height: 14),

                    // Destination Address Info
                    Row(
                      crossAxisAlignment: CrossAxisAlignment.start,
                      children: [
                        Container(
                          padding: const EdgeInsets.all(10),
                          decoration: BoxDecoration(
                            color: widget.isPickup
                                ? AppColors.success.withOpacity(0.12)
                                : AppColors.yellowLight,
                            borderRadius: BorderRadius.circular(12),
                          ),
                          child: Icon(
                            Icons.place_rounded,
                            color: widget.isPickup
                                ? AppColors.success
                                : AppColors.secondaryRed,
                            size: 24,
                          ),
                        ),
                        const SizedBox(width: 14),
                        Expanded(
                          child: Column(
                            crossAxisAlignment: CrossAxisAlignment.start,
                            children: [
                              Text(
                                widget.isPickup
                                    ? 'Pickup Point Selected'
                                    : 'Drop Point Selected',
                                style: GoogleFonts.inter(
                                  fontSize: 11,
                                  fontWeight: FontWeight.w700,
                                  color: AppColors.textMuted,
                                ),
                              ),
                              const SizedBox(height: 2),
                              if (_isResolvingAddress) ...[
                                Row(
                                  children: [
                                    const SizedBox(
                                      width: 12,
                                      height: 12,
                                      child: CircularProgressIndicator(
                                        strokeWidth: 2,
                                        valueColor:
                                            AlwaysStoppedAnimation<Color>(
                                              AppColors.primaryRed,
                                            ),
                                      ),
                                    ),
                                    const SizedBox(width: 8),
                                    Text(
                                      'Getting address from map pin...',
                                      style: GoogleFonts.inter(
                                        fontSize: 13,
                                        color: AppColors.textSecondary,
                                      ),
                                    ),
                                  ],
                                ),
                              ] else ...[
                                Text(
                                  _pinnedAddress,
                                  maxLines: 2,
                                  overflow: TextOverflow.ellipsis,
                                  style: GoogleFonts.poppins(
                                    fontSize: 15,
                                    fontWeight: FontWeight.w700,
                                    color: AppColors.textPrimary,
                                  ),
                                ),
                                const SizedBox(height: 2),
                                Text(
                                  _pinnedArea,
                                  maxLines: 1,
                                  overflow: TextOverflow.ellipsis,
                                  style: GoogleFonts.inter(
                                    fontSize: 12,
                                    color: AppColors.textSecondary,
                                  ),
                                ),
                              ],
                            ],
                          ),
                        ),
                      ],
                    ),

                    const SizedBox(height: 18),

                    // Confirm Location Button
                    SizedBox(
                      width: double.infinity,
                      height: 52,
                      child: ElevatedButton(
                        style: ElevatedButton.styleFrom(
                          backgroundColor: widget.isPickup
                              ? AppColors.primaryYellow
                              : AppColors.primaryYellow,
                          foregroundColor: Colors.black,
                          elevation: 2,
                          shape: RoundedRectangleBorder(
                            borderRadius: BorderRadius.circular(14),
                          ),
                        ),
                        onPressed: _isResolvingAddress
                            ? null
                            : () {
                                final rideProvider = Provider.of<RideProvider>(
                                  context,
                                  listen: false,
                                );
                                if (widget.isPickup) {
                                  rideProvider.setPickup(
                                    _pinnedAddress,
                                    lat: _cameraTarget.latitude,
                                    lng: _cameraTarget.longitude,
                                  );
                                } else {
                                  rideProvider.setDrop(
                                    _pinnedAddress,
                                    lat: _cameraTarget.latitude,
                                    lng: _cameraTarget.longitude,
                                  );
                                }
                                Navigator.pop(
                                  context,
                                  MapPickerResult(
                                    address: _pinnedAddress,
                                    latitude: _cameraTarget.latitude,
                                    longitude: _cameraTarget.longitude,
                                  ),
                                );
                              },
                        child: Row(
                          mainAxisAlignment: MainAxisAlignment.center,
                          children: [
                            const Icon(Icons.check_circle_rounded, size: 20),
                            const SizedBox(width: 8),
                            Text(
                              widget.isPickup
                                  ? 'Confirm Pickup Location'
                                  : 'Confirm Drop Location',
                              style: GoogleFonts.poppins(
                                fontSize: 16,
                                fontWeight: FontWeight.w700,
                              ),
                            ),
                          ],
                        ),
                      ),
                    ),
                  ],
                ),
              ),
            ),
          ),
        ],
      ),
    );
  }
}
