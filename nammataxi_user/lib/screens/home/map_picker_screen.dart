import 'dart:async';
import 'package:flutter/material.dart';
import 'package:geocoding/geocoding.dart';
import 'package:geolocator/geolocator.dart';
import 'package:google_fonts/google_fonts.dart';
import 'package:google_maps_flutter/google_maps_flutter.dart';
import 'package:provider/provider.dart';
import '../../core/constants/app_colors.dart';
import '../../core/services/location_service.dart';
import '../../models/location_item.dart';
import '../../providers/ride_provider.dart';

class MapPickerScreen extends StatefulWidget {
  final String? initialAddress;
  final LatLng? initialLatLng;

  const MapPickerScreen({
    super.key,
    this.initialAddress,
    this.initialLatLng,
  });

  @override
  State<MapPickerScreen> createState() => _MapPickerScreenState();
}

class _MapPickerScreenState extends State<MapPickerScreen>
    with SingleTickerProviderStateMixin {
  GoogleMapController? _mapController;
  late LatLng _cameraTarget;
  bool _isDragging = false;
  bool _isResolvingAddress = false;
  String _pinnedAddress = 'Selecting drop point...';
  String _pinnedArea = 'Drag map to pin exact destination';

  // Default coordinates (Chennai center: Anna Salai / Vadapalani)
  static const LatLng _defaultLocation = LatLng(13.0500, 80.2120);

  @override
  void initState() {
    super.initState();
    _cameraTarget = widget.initialLatLng ?? _defaultLocation;
    if (widget.initialAddress != null && widget.initialAddress!.isNotEmpty) {
      _pinnedAddress = widget.initialAddress!;
    }

    _resolveCurrentOrInitialPosition();
  }

  Future<void> _resolveCurrentOrInitialPosition() async {
    try {
      final pos = await Geolocator.getLastKnownPosition();
      if (pos != null && widget.initialLatLng == null) {
        setState(() {
          _cameraTarget = LatLng(pos.latitude, pos.longitude);
        });
        _mapController?.animateCamera(
          CameraUpdate.newLatLngZoom(_cameraTarget, 16),
        );
      }
    } catch (_) {}

    _reverseGeocodeTarget(_cameraTarget);
  }

  Future<void> _reverseGeocodeTarget(LatLng target) async {
    setState(() {
      _isResolvingAddress = true;
    });

    try {
      final geocoding = Geocoding();
      final placemarks = await geocoding.placemarkFromCoordinates(
        target.latitude,
        target.longitude,
      ).timeout(const Duration(seconds: 4));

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

        final fullAddress = primaryParts.isNotEmpty
            ? primaryParts.join(', ')
            : '${p.locality ?? 'Chennai'}, ${p.administrativeArea ?? 'Tamil Nadu'}';

        if (mounted) {
          setState(() {
            _pinnedAddress = fullAddress;
            _pinnedArea = '${p.subLocality ?? p.locality ?? ''} ${p.postalCode ?? ''}'.trim();
            if (_pinnedArea.isEmpty) _pinnedArea = 'Tamil Nadu, India';
            _isResolvingAddress = false;
          });
          return;
        }
      }
    } catch (_) {}

    // Web Nominatim reverse lookup fallback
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

    // Fallback coordinates display if reverse geocoding is unavailable
    if (mounted) {
      setState(() {
        _pinnedAddress =
            'Pinned Location (${target.latitude.toStringAsFixed(4)}, ${target.longitude.toStringAsFixed(4)})';
        _pinnedArea = 'Custom drop location on map';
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
      final latLng = LatLng(pos.latitude, pos.longitude);
      _mapController?.animateCamera(
        CameraUpdate.newLatLngZoom(latLng, 16.5),
      );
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

  void _showQuickSearchModal() {
    showModalBottomSheet(
      context: context,
      isScrollControlled: true,
      backgroundColor: Colors.transparent,
      builder: (ctx) {
        final searchCtrl = TextEditingController();
        String query = '';
        final items = LocationItem.dummyLocations;

        return StatefulBuilder(
          builder: (modalCtx, setModalState) {
            final filtered = items.where((it) {
              if (query.trim().isEmpty) return true;
              return it.title.toLowerCase().contains(query.toLowerCase()) ||
                  it.subtitle.toLowerCase().contains(query.toLowerCase());
            }).toList();

            return Padding(
              padding: EdgeInsets.only(
                bottom: MediaQuery.of(modalCtx).viewInsets.bottom,
              ),
              child: Material(
                color: AppColors.white,
                borderRadius:
                    const BorderRadius.vertical(top: Radius.circular(24)),
                clipBehavior: Clip.antiAlias,
                child: Container(
                  height: MediaQuery.of(modalCtx).size.height * 0.6,
                  padding: const EdgeInsets.all(20),
                  child: Column(
                    crossAxisAlignment: CrossAxisAlignment.start,
                    children: [
                      Center(
                        child: Container(
                          width: 44,
                          height: 4,
                          decoration: BoxDecoration(
                            color: AppColors.border,
                            borderRadius: BorderRadius.circular(2),
                          ),
                        ),
                      ),
                      const SizedBox(height: 16),
                      Text(
                        'Search on Map',
                        style: GoogleFonts.poppins(
                          fontSize: 18,
                          fontWeight: FontWeight.w700,
                          color: AppColors.textPrimary,
                        ),
                      ),
                      const SizedBox(height: 12),
                      TextField(
                        controller: searchCtrl,
                        autofocus: true,
                        decoration: InputDecoration(
                          prefixIcon: const Icon(
                            Icons.search_rounded,
                            color: AppColors.primaryRed,
                          ),
                          hintText: 'Search landmark to jump on map...',
                          hintStyle: GoogleFonts.inter(fontSize: 13),
                          filled: true,
                          fillColor: AppColors.background,
                          border: OutlineInputBorder(
                            borderRadius: BorderRadius.circular(14),
                            borderSide:
                                const BorderSide(color: AppColors.border),
                          ),
                        ),
                        onChanged: (v) => setModalState(() => query = v),
                      ),
                      const SizedBox(height: 12),
                      Expanded(
                        child: ListView.separated(
                          itemCount: filtered.length,
                          separatorBuilder: (_, __) =>
                              const Divider(height: 1),
                          itemBuilder: (context, index) {
                            final item = filtered[index];
                            return ListTile(
                              leading: const Icon(
                                Icons.place_rounded,
                                color: AppColors.primaryYellow,
                              ),
                              title: Text(
                                item.title,
                                style: GoogleFonts.poppins(
                                  fontSize: 14,
                                  fontWeight: FontWeight.w600,
                                ),
                              ),
                              subtitle: Text(
                                item.subtitle,
                                style: GoogleFonts.inter(fontSize: 12),
                              ),
                              onTap: () {
                                Navigator.pop(ctx);
                                setState(() {
                                  _pinnedAddress = item.subtitle;
                                  _pinnedArea = item.title;
                                });
                                // Animate map slightly to represent the selected place
                                _mapController?.animateCamera(
                                  CameraUpdate.newCameraPosition(
                                    CameraPosition(
                                      target: _cameraTarget,
                                      zoom: 16,
                                    ),
                                  ),
                                );
                              },
                            );
                          },
                        ),
                      ),
                    ],
                  ),
                ),
              ),
            );
          },
        );
      },
    );
  }

  @override
  Widget build(BuildContext context) {
    return Scaffold(
      backgroundColor: AppColors.background,
      body: Stack(
        children: [
          // 1. Interactive Google Map View
          GoogleMap(
            initialCameraPosition: CameraPosition(
              target: _cameraTarget,
              zoom: 15.5,
            ),
            onMapCreated: (controller) {
              _mapController = controller;
            },
            onCameraMoveStarted: () {
              setState(() {
                _isDragging = true;
              });
            },
            onCameraMove: (position) {
              _cameraTarget = position.target;
            },
            onCameraIdle: () {
              setState(() {
                _isDragging = false;
              });
              _reverseGeocodeTarget(_cameraTarget);
            },
            myLocationEnabled: true,
            myLocationButtonEnabled: false,
            zoomControlsEnabled: false,
            compassEnabled: true,
            mapToolbarEnabled: false,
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
                        horizontal: 12,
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
                        'Set drop location here',
                        style: GoogleFonts.inter(
                          fontSize: 11,
                          fontWeight: FontWeight.w700,
                          color: AppColors.white,
                        ),
                      ),
                    ),
                  ),

                  const SizedBox(height: 6),

                  // Pin Icon with dynamic lift animation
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
                              color: Colors.black.withOpacity(_isDragging ? 0.15 : 0.35),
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
                                color: AppColors.primaryRed,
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
                              color: AppColors.primaryRed,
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

          // 3. Top Floating Navigation Bar
          Positioned(
            top: 0,
            left: 0,
            right: 0,
            child: SafeArea(
              child: Padding(
                padding: const EdgeInsets.symmetric(horizontal: 16, vertical: 8),
                child: Row(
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

                    const SizedBox(width: 12),

                    // Search Pill
                    Expanded(
                      child: Material(
                        color: AppColors.white,
                        borderRadius: BorderRadius.circular(24),
                        elevation: 4,
                        shadowColor: Colors.black26,
                        child: InkWell(
                          borderRadius: BorderRadius.circular(24),
                          onTap: _showQuickSearchModal,
                          child: Padding(
                            padding: const EdgeInsets.symmetric(
                              horizontal: 16,
                              vertical: 12,
                            ),
                            child: Row(
                              children: [
                                const Icon(
                                  Icons.search_rounded,
                                  size: 20,
                                  color: AppColors.primaryRed,
                                ),
                                const SizedBox(width: 10),
                                Expanded(
                                  child: Text(
                                    'Search destination...',
                                    style: GoogleFonts.inter(
                                      fontSize: 13,
                                      color: AppColors.textMuted,
                                      fontWeight: FontWeight.w500,
                                    ),
                                  ),
                                ),
                              ],
                            ),
                          ),
                        ),
                      ),
                    ),
                  ],
                ),
              ),
            ),
          ),

          // 4. Floating "Locate Me" GPS Button
          Positioned(
            right: 16,
            bottom: 215,
            child: FloatingActionButton(
              heroTag: 'map_locate_me_fab',
              backgroundColor: AppColors.white,
              foregroundColor: AppColors.secondaryRed,
              elevation: 4,
              shape: RoundedRectangleBorder(
                borderRadius: BorderRadius.circular(16),
              ),
              onPressed: _animateToUserLocation,
              child: const Icon(Icons.my_location_rounded, size: 24),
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
                    // Pull Indicator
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
                            color: AppColors.yellowLight,
                            borderRadius: BorderRadius.circular(12),
                          ),
                          child: const Icon(
                            Icons.place_rounded,
                            color: AppColors.secondaryRed,
                            size: 24,
                          ),
                        ),
                        const SizedBox(width: 14),
                        Expanded(
                          child: Column(
                            crossAxisAlignment: CrossAxisAlignment.start,
                            children: [
                              Text(
                                'Drop Point Selected',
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
                                        valueColor: AlwaysStoppedAnimation<Color>(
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

                    // Confirm Drop Location Button
                    SizedBox(
                      width: double.infinity,
                      height: 52,
                      child: ElevatedButton(
                        style: ElevatedButton.styleFrom(
                          backgroundColor: AppColors.primaryYellow,
                          foregroundColor: Colors.black,
                          elevation: 2,
                          shape: RoundedRectangleBorder(
                            borderRadius: BorderRadius.circular(14),
                          ),
                        ),
                        onPressed: _isResolvingAddress
                            ? null
                            : () {
                                final rideProvider =
                                    Provider.of<RideProvider>(context,
                                        listen: false);
                                rideProvider.setDrop(_pinnedAddress);
                                Navigator.pop(context, _pinnedAddress);
                              },
                        child: Row(
                          mainAxisAlignment: MainAxisAlignment.center,
                          children: [
                            const Icon(Icons.check_circle_rounded, size: 20),
                            const SizedBox(width: 8),
                            Text(
                              'Confirm Drop Location',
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
