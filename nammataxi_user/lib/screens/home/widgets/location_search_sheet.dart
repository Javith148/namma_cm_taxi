import 'dart:async';
import 'package:flutter/material.dart';
import 'package:google_fonts/google_fonts.dart';
import '../../../core/constants/app_colors.dart';
import '../../../core/services/location_service.dart';
import '../../../models/location_item.dart';

class LocationSearchResult {
  final String address;
  final double? latitude;
  final double? longitude;

  const LocationSearchResult({
    required this.address,
    this.latitude,
    this.longitude,
  });
}

class LocationSearchSheet extends StatefulWidget {
  final bool isPickup;
  final String currentCity;
  final double? userLat;
  final double? userLng;
  final double? pickupLat;
  final double? pickupLng;
  final String? pickupAddress;

  const LocationSearchSheet({
    super.key,
    this.isPickup = false,
    this.currentCity = 'Chennai',
    this.userLat,
    this.userLng,
    this.pickupLat,
    this.pickupLng,
    this.pickupAddress,
  });

  @override
  State<LocationSearchSheet> createState() => _LocationSearchSheetState();
}

class _LocationSearchSheetState extends State<LocationSearchSheet> {
  late final TextEditingController _searchController;
  Timer? _debounceTimer;
  bool _isSearching = false;
  String _query = '';
  List<LocationItem> _realtimeResults = [];
  List<LocationItem> _presetLocations = [];

  @override
  void initState() {
    super.initState();
    _searchController = TextEditingController();
    _initPresetLocations();
  }

  void _initPresetLocations() {
    if (widget.isPickup) {
      // Popular hubs in user's detected city (NO Home or Work!)
      _presetLocations = LocationItem.getPopularHubsForCity(
        widget.currentCity,
        userLat: widget.userLat,
        userLng: widget.userLng,
      ).take(5).toList();
    } else {
      // For Drop destination: Popular locations within 10 km radius of pickup!
      final centerLat = widget.pickupLat ?? widget.userLat ?? 13.0500;
      final centerLng = widget.pickupLng ?? widget.userLng ?? 80.2120;
      _presetLocations = LocationItem.getLocationsWithin10Km(
        centerLat: centerLat,
        centerLng: centerLng,
        city: widget.currentCity,
      ).take(5).toList();
    }
  }

  @override
  void dispose() {
    _debounceTimer?.cancel();
    _searchController.dispose();
    super.dispose();
  }

  void _onQueryChanged(String val) {
    if (!mounted) return;
    setState(() {
      _query = val;
    });

    _debounceTimer?.cancel();

    if (val.trim().isEmpty) {
      if (!mounted) return;
      setState(() {
        _isSearching = false;
        _realtimeResults = [];
      });
      return;
    }

    setState(() {
      _isSearching = true;
    });

    _debounceTimer = Timer(const Duration(milliseconds: 300), () async {
      final currentQuery = val.trim();
      if (currentQuery.isEmpty || !mounted) return;

      final results = await LocationService.searchPlacesRealtime(
        currentQuery,
        userLat: widget.userLat,
        userLng: widget.userLng,
        city: widget.currentCity,
      );

      if (mounted && _searchController.text.trim() == currentQuery) {
        setState(() {
          _realtimeResults = results;
          _isSearching = false;
        });
      }
    });
  }

  String _resolveSelectedAddress(LocationItem item) {
    final cleanTitle = item.title.trim();
    final cleanSubtitle = item.subtitle.trim();
    if (cleanSubtitle.isEmpty || cleanSubtitle == cleanTitle) {
      return cleanTitle;
    }
    if (cleanSubtitle.toLowerCase().startsWith(cleanTitle.toLowerCase())) {
      return cleanSubtitle;
    }
    return '$cleanTitle, $cleanSubtitle';
  }

  void _confirmSelection(String address, {double? lat, double? lng}) {
    final clean = address.trim();
    if (clean.isEmpty) return;
    Navigator.of(context).pop(
      LocationSearchResult(
        address: clean,
        latitude: lat,
        longitude: lng,
      ),
    );
  }

  @override
  Widget build(BuildContext context) {
    final mediaQuery = MediaQuery.of(context);
    final bottomInset = mediaQuery.viewInsets.bottom;
    final screenHeight = mediaQuery.size.height;

    // Filter displayed locations
    List<LocationItem> displayed;
    if (_query.trim().isEmpty) {
      displayed = _presetLocations;
    } else if (_realtimeResults.isNotEmpty) {
      displayed = _realtimeResults;
    } else if (_isSearching) {
      displayed = _presetLocations.where((item) {
        return item.title.toLowerCase().contains(_query.toLowerCase()) ||
            item.subtitle.toLowerCase().contains(_query.toLowerCase());
      }).toList();
    } else {
      displayed = [];
    }

    displayed = displayed.take(5).toList();

    return Padding(
      padding: EdgeInsets.only(bottom: bottomInset),
      child: Container(
        constraints: BoxConstraints(
          maxHeight: screenHeight * 0.85,
        ),
        decoration: const BoxDecoration(
          color: AppColors.white,
          borderRadius: BorderRadius.vertical(top: Radius.circular(28)),
        ),
        child: Column(
          mainAxisSize: MainAxisSize.min,
          crossAxisAlignment: CrossAxisAlignment.start,
          children: [
            // Top Drag Handle & Header Section
            Padding(
              padding: const EdgeInsets.fromLTRB(20, 12, 20, 0),
              child: Column(
                crossAxisAlignment: CrossAxisAlignment.start,
                mainAxisSize: MainAxisSize.min,
                children: [
                  // Pull pill
                  Center(
                    child: Container(
                      width: 44,
                      height: 5,
                      decoration: BoxDecoration(
                        color: AppColors.border,
                        borderRadius: BorderRadius.circular(3),
                      ),
                    ),
                  ),
                  const SizedBox(height: 14),

                  // Header with Icon & Title (Badge removed as requested!)
                  Row(
                    children: [
                      Container(
                        width: 42,
                        height: 42,
                        decoration: BoxDecoration(
                          color: widget.isPickup
                              ? AppColors.success.withValues(alpha: 0.12)
                              : AppColors.primaryRed.withValues(alpha: 0.12),
                          borderRadius: BorderRadius.circular(12),
                        ),
                        child: Icon(
                          widget.isPickup
                              ? Icons.my_location_rounded
                              : Icons.near_me_rounded,
                          color: widget.isPickup
                              ? AppColors.success
                              : AppColors.primaryRed,
                          size: 22,
                        ),
                      ),
                      const SizedBox(width: 12),
                      Expanded(
                        child: Column(
                          crossAxisAlignment: CrossAxisAlignment.start,
                          children: [
                            Text(
                              widget.isPickup
                                  ? 'Pickup Location'
                                  : 'Drop Destination',
                              style: GoogleFonts.poppins(
                                fontSize: 18,
                                fontWeight: FontWeight.w700,
                                color: AppColors.textPrimary,
                              ),
                            ),
                            Text(
                              widget.isPickup
                                  ? 'Select pickup point in ${widget.currentCity}'
                                  : 'Select destination in ${widget.currentCity}',
                              style: GoogleFonts.inter(
                                fontSize: 12,
                                color: AppColors.textSecondary,
                              ),
                            ),
                          ],
                        ),
                      ),
                      Material(
                        color: AppColors.background,
                        shape: const CircleBorder(),
                        child: IconButton(
                          icon: const Icon(Icons.close_rounded, size: 20),
                          color: AppColors.textSecondary,
                          onPressed: () => Navigator.pop(context),
                        ),
                      ),
                    ],
                  ),

                  const SizedBox(height: 14),

                  // Modern Elevated Search Input
                  Container(
                    decoration: BoxDecoration(
                      color: AppColors.background,
                      borderRadius: BorderRadius.circular(16),
                      border: Border.all(
                        color: _query.isNotEmpty
                            ? (widget.isPickup
                                ? AppColors.success
                                : AppColors.primaryYellow)
                            : AppColors.border,
                        width: 1.2,
                      ),
                    ),
                    child: TextField(
                      controller: _searchController,
                      autofocus: true,
                      style: GoogleFonts.inter(
                        fontSize: 14,
                        fontWeight: FontWeight.w600,
                        color: AppColors.textPrimary,
                      ),
                      decoration: InputDecoration(
                        prefixIcon: Icon(
                          Icons.search_rounded,
                          color: widget.isPickup
                              ? AppColors.success
                              : AppColors.primaryRed,
                          size: 22,
                        ),
                        suffixIcon: Row(
                          mainAxisSize: MainAxisSize.min,
                          children: [
                            if (_isSearching)
                              const Padding(
                                padding: EdgeInsets.only(right: 8),
                                child: SizedBox(
                                  width: 16,
                                  height: 16,
                                  child: CircularProgressIndicator(
                                    strokeWidth: 2,
                                    valueColor: AlwaysStoppedAnimation<Color>(
                                      AppColors.primaryRed,
                                    ),
                                  ),
                                ),
                              ),
                            if (_query.isNotEmpty)
                              IconButton(
                                icon: const Icon(
                                  Icons.cancel_rounded,
                                  size: 18,
                                  color: AppColors.textMuted,
                                ),
                                onPressed: () {
                                  _searchController.clear();
                                  _onQueryChanged('');
                                },
                              ),
                          ],
                        ),
                        hintText: widget.isPickup
                            ? 'Search area, street, landmark in ${widget.currentCity}...'
                            : 'Search destination in ${widget.currentCity}...',
                        hintStyle: GoogleFonts.inter(
                          fontSize: 13,
                          color: AppColors.textMuted,
                          fontWeight: FontWeight.normal,
                        ),
                        border: InputBorder.none,
                        contentPadding: const EdgeInsets.symmetric(
                          horizontal: 16,
                          vertical: 14,
                        ),
                      ),
                      onChanged: _onQueryChanged,
                      onSubmitted: (value) {
                        if (value.trim().isNotEmpty) {
                          if (displayed.isNotEmpty) {
                            final first = displayed.first;
                            _confirmSelection(
                              _resolveSelectedAddress(first),
                              lat: first.latitude,
                              lng: first.longitude,
                            );
                          } else {
                            _confirmSelection(value.trim());
                          }
                        }
                      },
                    ),
                  ),

                  const SizedBox(height: 12),

                  // Quick Action Cards
                  Row(
                    children: [
                      // Action 1: Pin on Google Map
                      Expanded(
                        child: InkWell(
                          onTap: () {
                            Navigator.pop(
                              context,
                              const LocationSearchResult(
                                address: '__PIN_ON_MAP__',
                              ),
                            );
                          },
                          borderRadius: BorderRadius.circular(14),
                          child: Container(
                            padding: const EdgeInsets.symmetric(
                              horizontal: 12,
                              vertical: 10,
                            ),
                            decoration: BoxDecoration(
                              color: widget.isPickup
                                  ? AppColors.success.withValues(alpha: 0.08)
                                  : AppColors.yellowLight,
                              borderRadius: BorderRadius.circular(14),
                              border: Border.all(
                                color: widget.isPickup
                                    ? AppColors.success.withValues(alpha: 0.3)
                                    : AppColors.primaryYellow
                                        .withValues(alpha: 0.6),
                                width: 1.2,
                              ),
                            ),
                            child: Row(
                              children: [
                                Container(
                                  padding: const EdgeInsets.all(7),
                                  decoration: BoxDecoration(
                                    color: widget.isPickup
                                        ? AppColors.success
                                        : AppColors.primaryYellow,
                                    borderRadius: BorderRadius.circular(8),
                                  ),
                                  child: Icon(
                                    Icons.map_rounded,
                                    size: 18,
                                    color: widget.isPickup
                                        ? Colors.white
                                        : Colors.black,
                                  ),
                                ),
                                const SizedBox(width: 8),
                                Expanded(
                                  child: Column(
                                    crossAxisAlignment:
                                        CrossAxisAlignment.start,
                                    children: [
                                      Text(
                                        'Pin on Map',
                                        style: GoogleFonts.poppins(
                                          fontSize: 12,
                                          fontWeight: FontWeight.w700,
                                          color: AppColors.textPrimary,
                                        ),
                                      ),
                                      Text(
                                        'Pick live on Google Map',
                                        maxLines: 1,
                                        overflow: TextOverflow.ellipsis,
                                        style: GoogleFonts.inter(
                                          fontSize: 10,
                                          color: AppColors.textSecondary,
                                        ),
                                      ),
                                    ],
                                  ),
                                ),
                              ],
                            ),
                          ),
                        ),
                      ),

                      const SizedBox(width: 10),

                      // Action 2: Use Current Location
                      Expanded(
                        child: InkWell(
                          onTap: () {
                            Navigator.pop(
                              context,
                              const LocationSearchResult(
                                address: '__CURRENT_GPS__',
                              ),
                            );
                          },
                          borderRadius: BorderRadius.circular(14),
                          child: Container(
                            padding: const EdgeInsets.symmetric(
                              horizontal: 12,
                              vertical: 10,
                            ),
                            decoration: BoxDecoration(
                              color: AppColors.background,
                              borderRadius: BorderRadius.circular(14),
                              border: Border.all(
                                color: AppColors.border,
                                width: 1.2,
                              ),
                            ),
                            child: Row(
                              children: [
                                Container(
                                  padding: const EdgeInsets.all(7),
                                  decoration: BoxDecoration(
                                    color: AppColors.primaryRed
                                        .withValues(alpha: 0.12),
                                    borderRadius: BorderRadius.circular(8),
                                  ),
                                  child: const Icon(
                                    Icons.gps_fixed_rounded,
                                    size: 18,
                                    color: AppColors.primaryRed,
                                  ),
                                ),
                                const SizedBox(width: 8),
                                Expanded(
                                  child: Column(
                                    crossAxisAlignment:
                                        CrossAxisAlignment.start,
                                    children: [
                                      Text(
                                        'Current GPS',
                                        style: GoogleFonts.poppins(
                                          fontSize: 12,
                                          fontWeight: FontWeight.w700,
                                          color: AppColors.textPrimary,
                                        ),
                                      ),
                                      Text(
                                        'Auto-detect location',
                                        maxLines: 1,
                                        overflow: TextOverflow.ellipsis,
                                        style: GoogleFonts.inter(
                                          fontSize: 10,
                                          color: AppColors.textSecondary,
                                        ),
                                      ),
                                    ],
                                  ),
                                ),
                              ],
                            ),
                          ),
                        ),
                      ),
                    ],
                  ),

                  const SizedBox(height: 16),

                  // List Section Header
                  Row(
                    mainAxisAlignment: MainAxisAlignment.spaceBetween,
                    children: [
                      Text(
                        _query.isEmpty
                            ? (widget.isPickup
                                ? 'POPULAR HUBS IN ${widget.currentCity.toUpperCase()}'
                                : 'POPULAR DESTINATIONS WITHIN 10 KM')
                            : (_isSearching
                                ? 'SEARCHING IN ${widget.currentCity.toUpperCase()}...'
                                : (_realtimeResults.isNotEmpty
                                    ? 'RESULTS (${displayed.length})'
                                    : 'SEARCH RESULTS')),
                        style: GoogleFonts.inter(
                          fontSize: 11,
                          fontWeight: FontWeight.w800,
                          letterSpacing: 0.8,
                          color: _isSearching
                              ? AppColors.primaryRed
                              : AppColors.textMuted,
                        ),
                      ),
                      if (_query.isEmpty)
                        Text(
                          '${displayed.length} places',
                          style: GoogleFonts.inter(
                            fontSize: 11,
                            color: AppColors.textMuted,
                          ),
                        ),
                    ],
                  ),
                  const SizedBox(height: 6),
                ],
              ),
            ),

            // Results List / Empty State inside Expanded
            Expanded(
              child: displayed.isEmpty && !_isSearching
                  ? Center(
                      child: Padding(
                        padding: const EdgeInsets.all(24),
                        child: Column(
                          mainAxisSize: MainAxisSize.min,
                          children: [
                            Container(
                              padding: const EdgeInsets.all(16),
                              decoration: const BoxDecoration(
                                color: AppColors.background,
                                shape: BoxShape.circle,
                              ),
                              child: const Icon(
                                Icons.location_searching_rounded,
                                size: 36,
                                color: AppColors.textMuted,
                              ),
                            ),
                            const SizedBox(height: 14),
                            Text(
                              widget.isPickup
                                  ? 'Set "$_query" as pickup location?'
                                  : 'Set "$_query" as drop destination?',
                              textAlign: TextAlign.center,
                              style: GoogleFonts.poppins(
                                fontSize: 15,
                                fontWeight: FontWeight.w600,
                                color: AppColors.textPrimary,
                              ),
                            ),
                            const SizedBox(height: 4),
                            Text(
                              'No exact match found in ${widget.currentCity}. Tap below to use this address.',
                              style: GoogleFonts.inter(
                                fontSize: 12,
                                color: AppColors.textSecondary,
                              ),
                            ),
                            const SizedBox(height: 16),
                            ElevatedButton(
                              style: ElevatedButton.styleFrom(
                                backgroundColor: widget.isPickup
                                    ? AppColors.success
                                    : AppColors.primaryYellow,
                                foregroundColor: widget.isPickup
                                    ? Colors.white
                                    : Colors.black,
                                elevation: 2,
                                padding: const EdgeInsets.symmetric(
                                  horizontal: 24,
                                  vertical: 12,
                                ),
                                shape: RoundedRectangleBorder(
                                  borderRadius: BorderRadius.circular(12),
                                ),
                              ),
                              onPressed: () {
                                _confirmSelection(_query.trim());
                              },
                              child: Row(
                                mainAxisSize: MainAxisSize.min,
                                children: [
                                  const Icon(Icons.check_circle_rounded,
                                      size: 18),
                                  const SizedBox(width: 8),
                                  Text(
                                    widget.isPickup
                                        ? 'Confirm Pickup Location'
                                        : 'Confirm Destination',
                                    style: GoogleFonts.poppins(
                                      fontWeight: FontWeight.w700,
                                      fontSize: 13,
                                    ),
                                  ),
                                ],
                              ),
                            ),
                          ],
                        ),
                      ),
                    )
                  : ListView.separated(
                      physics: const BouncingScrollPhysics(),
                      padding: const EdgeInsets.symmetric(horizontal: 16),
                      itemCount: displayed.length,
                      separatorBuilder: (_, __) => const Divider(
                        height: 1,
                        color: AppColors.divider,
                      ),
                      itemBuilder: (context, index) {
                        final item = displayed[index];

                        return InkWell(
                          onTap: () {
                            _confirmSelection(
                              _resolveSelectedAddress(item),
                              lat: item.latitude,
                              lng: item.longitude,
                            );
                          },
                          borderRadius: BorderRadius.circular(12),
                          child: Padding(
                            padding: const EdgeInsets.symmetric(
                              horizontal: 8,
                              vertical: 10,
                            ),
                            child: Row(
                              children: [
                                Padding(
                                  padding: const EdgeInsets.symmetric(
                                    horizontal: 6,
                                    vertical: 6,
                                  ),
                                  child: Icon(
                                    item.icon,
                                    color: Colors.black,
                                    size: 22,
                                  ),
                                ),
                                const SizedBox(width: 14),
                                Expanded(
                                  child: Column(
                                    crossAxisAlignment:
                                        CrossAxisAlignment.start,
                                    children: [
                                      Text(
                                        item.title,
                                        style: GoogleFonts.poppins(
                                          fontSize: 14,
                                          fontWeight: FontWeight.w600,
                                          color: AppColors.textPrimary,
                                        ),
                                      ),
                                      const SizedBox(height: 2),
                                      Text(
                                        item.subtitle,
                                        maxLines: 2,
                                        overflow: TextOverflow.ellipsis,
                                        style: GoogleFonts.inter(
                                          fontSize: 12,
                                          color: AppColors.textSecondary,
                                        ),
                                      ),
                                    ],
                                  ),
                                ),
                                if (item.distance.isNotEmpty)
                                  Container(
                                    padding: const EdgeInsets.symmetric(
                                      horizontal: 8,
                                      vertical: 4,
                                    ),
                                    decoration: BoxDecoration(
                                      color: AppColors.background,
                                      borderRadius: BorderRadius.circular(8),
                                      border: Border.all(
                                        color: AppColors.border,
                                      ),
                                    ),
                                    child: Text(
                                      item.distance,
                                      style: GoogleFonts.inter(
                                        fontSize: 11,
                                        fontWeight: FontWeight.w700,
                                        color: Colors.black87,
                                      ),
                                    ),
                                  ),
                              ],
                            ),
                          ),
                        );
                      },
                    ),
            ),
          ],
        ),
      ),
    );
  }
}
