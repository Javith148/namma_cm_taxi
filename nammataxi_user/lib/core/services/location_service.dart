import 'dart:async';
import 'dart:convert';
import 'dart:io';

import 'package:flutter/material.dart';
import 'package:geocoding/geocoding.dart';
import 'package:geolocator/geolocator.dart';
import 'package:google_fonts/google_fonts.dart';

import '../../models/location_item.dart';
import '../constants/app_colors.dart';

class LocationService {
  static bool _hasPromptedThisSession = false;
  static Position? lastPosition;
  static String lastCity = 'Coimbatore';
  static double? get lastLatitude => lastPosition?.latitude;
  static double? get lastLongitude => lastPosition?.longitude;

  static bool get hasPromptedThisSession => _hasPromptedThisSession;
  static void markPrompted() => _hasPromptedThisSession = true;

  static String cleanCityName(String raw) {
    final lower = raw.toLowerCase().trim();
    if (lower.contains('coimbatore') ||
        lower.contains('kovai') ||
        lower.contains('cbe') ||
        lower.contains('peelamedu') ||
        lower.contains('gandhipuram') ||
        lower.contains('rs puram') ||
        lower.contains('r.s. puram') ||
        lower.contains('saravanampatti') ||
        lower.contains('singanallur') ||
        lower.contains('saibaba colony') ||
        lower.contains('ukkadam') ||
        lower.contains('vadavalli') ||
        lower.contains('thudiyalur') ||
        lower.contains('kuniyamuthur') ||
        lower.contains('kovaipudur') ||
        lower.contains('ganapathy') ||
        lower.contains('ondipudur') ||
        lower.contains('podanur') ||
        lower.contains('eachanari') ||
        lower.contains('sundarapuram') ||
        lower.contains('perur') ||
        lower.contains('hope college') ||
        lower.contains('sitra') ||
        lower.contains('brookefields') ||
        lower.contains('prozone') ||
        lower.contains('marudhamalai') ||
        lower.contains('avinashi road') ||
        lower.contains('mettupalayam') ||
        lower.contains('pollachi') ||
        lower.contains('sulur')) {
      return 'Coimbatore';
    }
    if (lower.contains('madurai')) return 'Madurai';
    if (lower.contains('trichy') ||
        lower.contains('tiruchirappalli') ||
        lower.contains('tiruchirapalli')) {
      return 'Trichy';
    }
    if (lower.contains('salem')) return 'Salem';
    if (lower.contains('tirunelveli') || lower.contains('nellai')) {
      return 'Tirunelveli';
    }
    if (lower.contains('vellore')) return 'Vellore';
    if (lower.contains('tiruppur') || lower.contains('tirupur')) {
      return 'Tiruppur';
    }
    if (lower.contains('erode')) return 'Erode';
    if (lower.contains('thanjavur')) return 'Thanjavur';
    if (lower.contains('dindigul')) return 'Dindigul';
    if (lower.contains('kanchipuram') || lower.contains('kancheepuram')) {
      return 'Kanchipuram';
    }
    if (lower.contains('chennai') || lower.contains('madras')) return 'Chennai';
    return raw.trim().isNotEmpty ? raw.trim() : 'Coimbatore';
  }

  static String extractCityFromAddress(String address) {
    final lower = address.toLowerCase();
    if (lower.contains('coimbatore') ||
        lower.contains('kovai') ||
        lower.contains('cbe') ||
        lower.contains('peelamedu') ||
        lower.contains('gandhipuram') ||
        lower.contains('rs puram') ||
        lower.contains('r.s. puram') ||
        lower.contains('saravanampatti') ||
        lower.contains('singanallur') ||
        lower.contains('saibaba colony') ||
        lower.contains('ukkadam') ||
        lower.contains('vadavalli') ||
        lower.contains('thudiyalur') ||
        lower.contains('kuniyamuthur') ||
        lower.contains('kovaipudur') ||
        lower.contains('ganapathy') ||
        lower.contains('ondipudur') ||
        lower.contains('podanur') ||
        lower.contains('eachanari') ||
        lower.contains('sundarapuram') ||
        lower.contains('perur') ||
        lower.contains('hope college') ||
        lower.contains('sitra') ||
        lower.contains('brookefields') ||
        lower.contains('prozone') ||
        lower.contains('marudhamalai') ||
        lower.contains('avinashi road') ||
        lower.contains('mettupalayam') ||
        lower.contains('pollachi') ||
        lower.contains('sulur')) {
      return 'Coimbatore';
    }
    if (lower.contains('madurai')) return 'Madurai';
    if (lower.contains('trichy') || lower.contains('tiruchirappalli')) {
      return 'Trichy';
    }
    if (lower.contains('salem')) return 'Salem';
    if (lower.contains('tirunelveli') || lower.contains('nellai')) {
      return 'Tirunelveli';
    }
    if (lower.contains('vellore')) return 'Vellore';
    if (lower.contains('tiruppur') || lower.contains('tirupur')) {
      return 'Tiruppur';
    }
    if (lower.contains('erode')) return 'Erode';
    if (lower.contains('thanjavur')) return 'Thanjavur';
    if (lower.contains('dindigul')) return 'Dindigul';
    if (lower.contains('kanchipuram')) return 'Kanchipuram';
    if (lower.contains('chennai') || lower.contains('madras')) return 'Chennai';
    return 'Coimbatore';
  }

  /// Requests Android system permission, checks device GPS toggle, and fetches real address
  static Future<String?> requestAndGetRealLocation(BuildContext context) async {
    try {
      // 1. Check if device hardware GPS / Location service is turned on
      bool serviceEnabled = await Geolocator.isLocationServiceEnabled();
      if (!serviceEnabled) {
        if (context.mounted) {
          final turnOn = await _showGpsDisabledDialog(context);
          if (turnOn == true) {
            await Geolocator.openLocationSettings();
            // Wait for user to toggle GPS in Android settings
            await Future.delayed(const Duration(milliseconds: 1500));
            serviceEnabled = await Geolocator.isLocationServiceEnabled();
          }
        }
      }

      // 2. Check Android system location permission
      LocationPermission permission = await Geolocator.checkPermission();
      if (permission == LocationPermission.denied) {
        // Triggers the official Android system permission dialog
        permission = await Geolocator.requestPermission();
        if (permission == LocationPermission.denied) {
          debugPrint('Location permission denied by user');
          return null;
        }
      }

      if (permission == LocationPermission.deniedForever) {
        if (context.mounted) {
          _showPermissionDeniedForeverDialog(context);
        }
        return null;
      }

      // 3. Obtain real device GPS position
      Position? position;
      try {
        position = await Geolocator.getCurrentPosition(
          locationSettings: const LocationSettings(
            accuracy: LocationAccuracy.high,
            timeLimit: Duration(seconds: 8),
          ),
        );
      } catch (e) {
        debugPrint(
          'getCurrentPosition error/timeout: $e. Trying last known...',
        );
        try {
          position = await Geolocator.getLastKnownPosition();
        } catch (_) {}
      }

      // 4. Reverse geocode coordinates to a readable street/area address
      if (position != null) {
        lastPosition = position;
        try {
          final geocoding = Geocoding();
          final placemarks = await geocoding
              .placemarkFromCoordinates(position.latitude, position.longitude)
              .timeout(const Duration(seconds: 5));

          if (placemarks.isNotEmpty) {
            final p = placemarks.first;
            final detectedCity =
                p.locality ?? p.subAdministrativeArea ?? p.subLocality ?? '';
            if (detectedCity.isNotEmpty) {
              lastCity = cleanCityName(detectedCity);
            }

            final List<String> addressParts = [];

            final street = (p.street != null && p.street!.isNotEmpty)
                ? p.street!
                : (p.name ?? '');
            final subLocality = p.subLocality ?? '';
            final locality = p.locality ?? '';

            if (street.isNotEmpty && !street.contains('+')) {
              addressParts.add(street);
            }
            if (subLocality.isNotEmpty && !addressParts.contains(subLocality)) {
              addressParts.add(subLocality);
            }
            if (locality.isNotEmpty && !addressParts.contains(locality)) {
              addressParts.add(locality);
            }

            if (addressParts.isNotEmpty) {
              return addressParts.join(', ');
            } else if (p.administrativeArea != null &&
                p.administrativeArea!.isNotEmpty) {
              return '${p.locality ?? 'Chennai'}, ${p.administrativeArea}';
            }
          }
        } catch (e) {
          debugPrint(
            'Reverse geocoding plugin error: $e. Trying web reverse lookup...',
          );
        }

        // Web Nominatim reverse lookup fallback
        final webAddress = await reverseGeocodeNominatim(
          position.latitude,
          position.longitude,
        );
        if (webAddress != null && webAddress.isNotEmpty) {
          lastCity = extractCityFromAddress(webAddress);
          return webAddress;
        }

        // Return coordinates representation if reverse geocoding is unavailable
        return 'Current Location (${position.latitude.toStringAsFixed(3)}, ${position.longitude.toStringAsFixed(3)})';
      }

      // 5. Fallback if GPS could not obtain coordinates
      return await getFallbackAddress();
    } catch (e) {
      debugPrint('requestAndGetRealLocation exception: $e');
      return await getFallbackAddress();
    }
  }

  /// Dialog shown when phone device GPS is turned OFF
  static Future<bool?> _showGpsDisabledDialog(BuildContext context) {
    return showDialog<bool>(
      context: context,
      builder: (ctx) => AlertDialog(
        shape: RoundedRectangleBorder(borderRadius: BorderRadius.circular(20)),
        title: Row(
          children: [
            Container(
              padding: const EdgeInsets.all(8),
              decoration: BoxDecoration(
                color: AppColors.yellowLight,
                shape: BoxShape.circle,
              ),
              child: const Icon(
                Icons.location_off_rounded,
                color: AppColors.secondaryRed,
                size: 24,
              ),
            ),
            const SizedBox(width: 12),
            Expanded(
              child: Text(
                'Turn on GPS',
                style: GoogleFonts.poppins(
                  fontWeight: FontWeight.w700,
                  fontSize: 18,
                  color: AppColors.textPrimary,
                ),
              ),
            ),
          ],
        ),
        content: Text(
          'Your phone GPS / Location is turned OFF. Please turn it ON in your phone settings so Namma CM Taxi can find your exact pickup point.',
          style: GoogleFonts.inter(
            fontSize: 13,
            color: AppColors.textSecondary,
            height: 1.4,
          ),
        ),
        actionsPadding: const EdgeInsets.fromLTRB(16, 0, 16, 16),
        actions: [
          TextButton(
            onPressed: () => Navigator.pop(ctx, false),
            child: Text(
              'Cancel',
              style: GoogleFonts.inter(
                fontWeight: FontWeight.w600,
                color: AppColors.textSecondary,
              ),
            ),
          ),
          ElevatedButton.icon(
            style: ElevatedButton.styleFrom(
              backgroundColor: AppColors.primaryYellow,
              foregroundColor: Colors.black,
              elevation: 0,
              padding: const EdgeInsets.symmetric(horizontal: 16, vertical: 10),
              shape: RoundedRectangleBorder(
                borderRadius: BorderRadius.circular(10),
              ),
            ),
            onPressed: () => Navigator.pop(ctx, true),
            icon: const Icon(Icons.settings, size: 16),
            label: Text(
              'Open Settings',
              style: GoogleFonts.poppins(
                fontWeight: FontWeight.w700,
                fontSize: 13,
              ),
            ),
          ),
        ],
      ),
    );
  }

  /// Dialog shown when Android permission is permanently denied
  static void _showPermissionDeniedForeverDialog(BuildContext context) {
    ScaffoldMessenger.of(context).showSnackBar(
      SnackBar(
        content: Text(
          'Location permission is permanently denied. Enable it in App Settings.',
          style: GoogleFonts.inter(fontSize: 13, color: Colors.white),
        ),
        backgroundColor: Colors.black87,
        behavior: SnackBarBehavior.floating,
        shape: RoundedRectangleBorder(borderRadius: BorderRadius.circular(10)),
        action: SnackBarAction(
          label: 'Settings',
          textColor: AppColors.primaryYellow,
          onPressed: () => Geolocator.openAppSettings(),
        ),
      ),
    );
  }

  /// IP or default Tamil Nadu landmark fallback
  static Future<String> getFallbackAddress() async {
    try {
      final client = HttpClient();
      client.connectionTimeout = const Duration(seconds: 3);

      final request = await client.getUrl(Uri.parse('http://ip-api.com/json'));
      final response = await request.close().timeout(
        const Duration(seconds: 3),
      );

      if (response.statusCode == 200) {
        final body = await response.transform(utf8.decoder).join();
        final data = jsonDecode(body) as Map<String, dynamic>;

        final city = data['city'] as String?;
        final region = data['regionName'] as String?;

        if (city != null && city.isNotEmpty) {
          if (city.toLowerCase().contains('chennai')) {
            return 'Anna Salai, T. Nagar, Chennai';
          }
          return '$city, ${region ?? 'Tamil Nadu'}';
        }
      }
    } catch (_) {}

    return '100 Feet Road, Vadapalani, Chennai';
  }

  /// OpenStreetMap reverse geocode fallback
  static String removeWardFromAddress(String address) {
    final segments = address.split(',').map((segment) => segment.trim());
    final cleanSegments = segments.where((segment) {
      final lower = segment.toLowerCase();
      return segment.isNotEmpty &&
          !lower.contains(' ward ') &&
          !lower.startsWith('ward ') &&
          !lower.startsWith('ward-') &&
          !RegExp(r'^\d+\s*(st|nd|rd|th)?\s*ward\b').hasMatch(lower);
    });
    return cleanSegments.join(', ');
  }

  static Future<String?> reverseGeocodeNominatim(double lat, double lng) async {
    try {
      final client = HttpClient();
      client.connectionTimeout = const Duration(seconds: 4);
      final url = Uri.parse(
        'https://nominatim.openstreetmap.org/reverse?lat=$lat&lon=$lng&format=jsonv2'
        '&addressdetails=1&zoom=18&namedetails=1',
      );
      final request = await client.getUrl(url);
      request.headers.set('User-Agent', 'NammaCMTaxi/1.0');
      final response = await request.close().timeout(
        const Duration(seconds: 4),
      );

      if (response.statusCode == 200) {
        final body = await response.transform(utf8.decoder).join();
        final data = jsonDecode(body) as Map<String, dynamic>;
        final address = data['address'] as Map<String, dynamic>?;

        if (address != null) {
          final name = data['name'] as String?;
          final road =
              address['road'] ??
              address['pedestrian'] ??
              address['neighbourhood'] ??
              address['suburb'] ??
              address['residential'];
          final city =
              address['city'] ??
              address['town'] ??
              address['county'] ??
              address['state_district'];
          final suburb =
              address['suburb'] ??
              address['neighbourhood'] ??
              address['quarter'];

          final localityParts = <String>[];
          if (name != null && name.isNotEmpty) localityParts.add(name);
          if (road != null && !localityParts.contains(road.toString())) {
            localityParts.add(road.toString());
          }
          if (suburb != null && !localityParts.contains(suburb.toString())) {
            localityParts.add(suburb.toString());
          }
          if (city != null && !localityParts.contains(city.toString())) {
            localityParts.add(city.toString());
          }
          if (localityParts.isNotEmpty) {
            return removeWardFromAddress(localityParts.join(', '));
          } else if (road != null && city != null) {
            return removeWardFromAddress('$road, $city');
          } else if (data['display_name'] != null) {
            final parts = (data['display_name'] as String).split(',');
            if (parts.length >= 2) {
              return removeWardFromAddress(
                '${parts[0].trim()}, ${parts[1].trim()}',
              );
            }
          }
        }
      }
    } catch (_) {}
    return null;
  }

  /// Alias for backward compatibility
  static Future<String> getCurrentAddress() => getFallbackAddress();

  /// Displays the interactive location permission bottom sheet
  static Future<bool> showPermissionSheet(BuildContext context) async {
    markPrompted();

    final result = await showModalBottomSheet<bool>(
      context: context,
      isScrollControlled: true,
      isDismissible: false,
      enableDrag: false,
      backgroundColor: Colors.transparent,
      builder: (ctx) {
        final screenHeight = MediaQuery.of(ctx).size.height;
        return Container(
          constraints: BoxConstraints(
            maxHeight: screenHeight * 0.85,
          ),
          padding: const EdgeInsets.fromLTRB(24, 16, 24, 16),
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
            bottom: true,
            child: SingleChildScrollView(
              physics: const BouncingScrollPhysics(),
              child: Column(
                mainAxisSize: MainAxisSize.min,
                children: [
                  // Pull Handle
                  Container(
                    width: 44,
                    height: 4,
                    decoration: BoxDecoration(
                      color: AppColors.border,
                      borderRadius: BorderRadius.circular(2),
                    ),
                  ),

                  const SizedBox(height: 14),

                  // Animated Location Pin Icon
                  Container(
                    width: 64,
                    height: 64,
                    decoration: BoxDecoration(
                      shape: BoxShape.circle,
                      color: AppColors.yellowLight,
                      border: Border.all(
                        color: AppColors.primaryYellow,
                        width: 2.5,
                      ),
                    ),
                    child: const Center(
                      child: Icon(
                        Icons.location_on_rounded,
                        size: 34,
                        color: AppColors.secondaryRed,
                      ),
                    ),
                  ),

                  const SizedBox(height: 12),

                  Text(
                    'Allow Location Access?',
                    textAlign: TextAlign.center,
                    style: GoogleFonts.poppins(
                      fontSize: 19,
                      fontWeight: FontWeight.w800,
                      color: AppColors.textPrimary,
                    ),
                  ),

                  const SizedBox(height: 6),

                  Text(
                    'To automatically detect your pickup spot, show nearby autos & taxis, and calculate accurate trip fares, Namma CM Taxi needs your device location.',
                    textAlign: TextAlign.center,
                    style: GoogleFonts.inter(
                      fontSize: 12.5,
                      color: AppColors.textSecondary,
                      height: 1.35,
                    ),
                  ),

                  const SizedBox(height: 16),

                  // Primary: While Using the App
                  SizedBox(
                    width: double.infinity,
                    height: 46,
                    child: ElevatedButton.icon(
                      onPressed: () => Navigator.of(ctx).pop(true),
                      icon: const Icon(Icons.my_location_rounded, size: 18),
                      label: Text(
                        'While using the app',
                        style: GoogleFonts.poppins(
                          fontSize: 14.5,
                          fontWeight: FontWeight.w700,
                        ),
                      ),
                      style: ElevatedButton.styleFrom(
                        backgroundColor: AppColors.primaryYellow,
                        foregroundColor: Colors.black,
                        elevation: 1.5,
                        shape: RoundedRectangleBorder(
                          borderRadius: BorderRadius.circular(14),
                        ),
                      ),
                    ),
                  ),

                  const SizedBox(height: 8),

                  // Secondary: Only this time
                  SizedBox(
                    width: double.infinity,
                    height: 44,
                    child: OutlinedButton(
                      onPressed: () => Navigator.of(ctx).pop(true),
                      style: OutlinedButton.styleFrom(
                        foregroundColor: AppColors.textPrimary,
                        side: const BorderSide(color: AppColors.border, width: 1.5),
                        shape: RoundedRectangleBorder(
                          borderRadius: BorderRadius.circular(14),
                        ),
                      ),
                      child: Text(
                        'Only this time',
                        style: GoogleFonts.poppins(
                          fontSize: 13.5,
                          fontWeight: FontWeight.w600,
                        ),
                      ),
                    ),
                  ),

                  const SizedBox(height: 4),

                  // Don't Allow
                  TextButton(
                    onPressed: () => Navigator.of(ctx).pop(false),
                    style: TextButton.styleFrom(
                      padding: const EdgeInsets.symmetric(vertical: 4),
                      minimumSize: const Size(80, 32),
                    ),
                    child: Text(
                      "Don't allow",
                      style: GoogleFonts.inter(
                        fontSize: 12.5,
                        fontWeight: FontWeight.w600,
                        color: AppColors.textSecondary,
                      ),
                    ),
                  ),
                ],
              ),
            ),
          ),
        );
      },
    );

    return result ?? false;
  }

  /// Validates whether a location is strictly within Tamil Nadu or Puducherry
  static bool _isInsideTamilNadu({
    required double? lat,
    required double? lon,
    required String? state,
    required String? country,
    required String? city,
    required String? district,
  }) {
    // 1. If country is specified, it must be India
    if (country != null && country.isNotEmpty) {
      final c = country.toLowerCase().trim();
      if (c != 'india' && c != 'in') return false;
    }

    // 2. If state is specified, it MUST be Tamil Nadu or Puducherry
    if (state != null && state.isNotEmpty) {
      final s = state.toLowerCase().trim();
      if (s.contains('tamil nadu') ||
          s.contains('puducherry') ||
          s.contains('pondicherry') ||
          s == 'tn') {
        return true;
      }
      // If state is any other state (e.g. Karnataka, Kerala, AP, Maharashtra), reject immediately!
      return false;
    }

    // 3. Verify coordinates are strictly inside Tamil Nadu's geographical bounding box
    // (Lat: 8.05°N to 13.55°N, Lng: 76.15°E to 80.35°E)
    if (lat != null && lon != null) {
      final inBounds =
          (lat >= 8.00 && lat <= 13.60 && lon >= 76.15 && lon <= 80.40);
      if (!inBounds) return false;
    }

    // 4. Check city or district against known Tamil Nadu regions
    const knownTnRegions = [
      'chennai',
      'madurai',
      'coimbatore',
      'trichy',
      'tiruchirappalli',
      'salem',
      'tiruppur',
      'erode',
      'tirunelveli',
      'vellore',
      'thoothukudi',
      'tuticorin',
      'dindigul',
      'thanjavur',
      'ranipet',
      'sivakasi',
      'karur',
      'ooty',
      'nilgiris',
      'hosur',
      'nagercoil',
      'kanyakumari',
      'kanchipuram',
      'kancheepuram',
      'kumbakonam',
      'cuddalore',
      'tiruvannamalai',
      'pollachi',
      'pudukkottai',
      'nagapattinam',
      'viluppuram',
      'villupuram',
      'tiruvarur',
      'tiruvallur',
      'thiruvallur',
      'dharmapuri',
      'krishnagiri',
      'namakkal',
      'perambalur',
      'ariyalur',
      'ramanathapuram',
      'sivaganga',
      'theni',
      'virudhunagar',
      'tenkasi',
      'tirupathur',
      'chengalpattu',
      'mayiladuthurai',
      'kallakurichi',
      'tambaram',
      'avadi',
      'puducherry',
      'pondicherry',
    ];

    final textToCheck = '${city ?? ''} ${district ?? ''}'.toLowerCase();
    for (final region in knownTnRegions) {
      if (textToCheck.contains(region)) return true;
    }

    // Default to true only if coordinates fall within Tamil Nadu bounds
    if (lat != null && lon != null) {
      return (lat >= 8.00 && lat <= 13.60 && lon >= 76.15 && lon <= 80.40);
    }

    return false;
  }

  /// Real-time search for places strictly within Tamil Nadu using Photon API & Nominatim
  static Future<List<LocationItem>> searchPlacesRealtime(
    String query, {
    double? userLat,
    double? userLng,
    String? city,
  }) async {
    final cleanQuery = query.trim();
    if (cleanQuery.isEmpty) return [];
    final cityText = city?.trim();
    final isTamilNaduSearch =
        cityText != null && cityText.toLowerCase() == 'tamil nadu';

    final List<LocationItem> results = [];
    final Set<String> seenTitles = {};
    try {
      final client = HttpClient();
      client.connectionTimeout = const Duration(seconds: 4);

      final lowerQuery = cleanQuery.toLowerCase();
      final cityInQuery = cityText != null &&
          cityText.isNotEmpty &&
          lowerQuery.contains(cityText.toLowerCase());
      final tnInQuery = lowerQuery.contains('tamil nadu');
      final localizedQuery = cleanQuery;
      final queryParam = tnInQuery
          ? localizedQuery
          : '$localizedQuery, Tamil Nadu';

      final searchBias = isTamilNaduSearch
          ? ''
          : (userLat != null && userLng != null
                ? '&lat=$userLat&lon=$userLng'
                : '');
      final urlStr =
          'https://photon.komoot.io/api/?q=${Uri.encodeComponent(queryParam)}&limit=25$searchBias';

      final request = await client.getUrl(Uri.parse(urlStr));
      request.headers.set('User-Agent', 'NammaCMTaxiApp/1.0');
      final response = await request.close().timeout(
        const Duration(seconds: 4),
      );

      if (response.statusCode == 200) {
        final body = await response.transform(utf8.decoder).join();
        final data = jsonDecode(body) as Map<String, dynamic>;
        final features = data['features'] as List<dynamic>?;

        if (features != null && features.isNotEmpty) {
          int index = 0;
          for (final f in features) {
            final props = f['properties'] as Map<String, dynamic>? ?? {};
            final geom = f['geometry'] as Map<String, dynamic>? ?? {};
            final coords = geom['coordinates'] as List<dynamic>?;

            final name = props['name'] as String? ?? '';
            if (name.isEmpty) continue;

            double? lat;
            double? lng;
            if (coords != null && coords.length >= 2) {
              lng = (coords[0] as num).toDouble();
              lat = (coords[1] as num).toDouble();
            }

            final street = props['street'] as String?;
            final district = props['district'] as String?;
            final city = props['city'] as String? ?? props['county'] as String?;
            final state = props['state'] as String?;
            final country = props['country'] as String?;
            final resultContext =
                '${street ?? ''} ${district ?? ''} ${city ?? ''} $state';
            // STRICT FILTER: ONLY include if verified to be inside Tamil Nadu!
            if (!_isInsideTamilNadu(
              lat: lat,
              lon: lng,
              state: state,
              country: country,
              city: city,
              district: district,
            )) {
              continue;
            }

            // Deduplicate same place
            final key = '$name-$city'.toLowerCase();
            if (seenTitles.contains(key)) continue;
            seenTitles.add(key);

            // Build clean Tamil Nadu subtitle
            final List<String> subtitleParts = [];
            if (street != null && street.isNotEmpty && street != name) {
              subtitleParts.add(street);
            }
            if (district != null &&
                district.isNotEmpty &&
                district != name &&
                district != street) {
              subtitleParts.add(district);
            }
            if (city != null &&
                city.isNotEmpty &&
                city != name &&
                !subtitleParts.contains(city)) {
              subtitleParts.add(city);
            }
            if (!subtitleParts.any(
              (p) => p.toLowerCase().contains('tamil nadu'),
            )) {
              subtitleParts.add('Tamil Nadu');
            }

            final subtitle = subtitleParts.join(', ');

            // Determine appropriate Icon
            final osmValue = (props['osm_value'] as String? ?? '')
                .toLowerCase();
            final osmKey = (props['osm_key'] as String? ?? '').toLowerCase();
            IconData icon = Icons.place_rounded;
            if (osmValue.contains('station') || osmKey.contains('railway')) {
              icon = Icons.train_rounded;
            } else if (osmValue.contains('airport') ||
                osmValue.contains('aerodrome')) {
              icon = Icons.flight_takeoff_rounded;
            } else if (osmValue.contains('subway') ||
                osmValue.contains('metro')) {
              icon = Icons.directions_subway_rounded;
            } else if (osmValue.contains('bus')) {
              icon = Icons.directions_bus_rounded;
            } else if (osmValue.contains('mall') ||
                osmValue.contains('supermarket')) {
              icon = Icons.shopping_bag_rounded;
            } else if (osmValue.contains('hospital') ||
                osmValue.contains('clinic')) {
              icon = Icons.local_hospital_rounded;
            } else if (osmValue.contains('school') ||
                osmValue.contains('college') ||
                osmValue.contains('university')) {
              icon = Icons.school_rounded;
            }

            // Estimate distance from user if available
            String distanceStr = '';
            if (userLat != null &&
                userLng != null &&
                lat != null &&
                lng != null) {
              final dMeters = Geolocator.distanceBetween(
                userLat,
                userLng,
                lat,
                lng,
              );
              if (dMeters < 1000) {
                distanceStr = '${dMeters.toStringAsFixed(0)} m';
              } else {
                distanceStr = '${(dMeters / 1000).toStringAsFixed(1)} km';
              }
            }

            results.add(
              LocationItem(
                id: 'photon_${props['osm_id'] ?? index++}',
                title: name,
                subtitle: subtitle,
                distance: distanceStr,
                icon: icon,
                latitude: lat,
                longitude: lng,
              ),
            );
          }
        }
      }
    } catch (e) {
      debugPrint('searchPlacesRealtime Photon error: $e');
    }

    // Fallback: If Photon had no results or network failure, use OpenStreetMap Nominatim bounded to Tamil Nadu
    if (results.isEmpty) {
      try {
        final client = HttpClient();
        client.connectionTimeout = const Duration(seconds: 4);
        final lowerQuery = cleanQuery.toLowerCase();
        final cityInQuery = cityText != null &&
            cityText.isNotEmpty &&
            lowerQuery.contains(cityText.toLowerCase());
        final baseQuery = cleanQuery;
        final nominatimQuery = lowerQuery.contains('tamil nadu')
            ? baseQuery
            : '$baseQuery, Tamil Nadu';

        // Search all India but rank/limit the request by the user's Tamil Nadu query.
        final url = Uri.parse(
          'https://nominatim.openstreetmap.org/search?q=${Uri.encodeComponent(nominatimQuery)}&format=json&addressdetails=1&limit=15&countrycodes=in',
        );
        final request = await client.getUrl(url);
        request.headers.set('User-Agent', 'NammaCMTaxiApp/1.0');
        final response = await request.close().timeout(
          const Duration(seconds: 4),
        );

        if (response.statusCode == 200) {
          final body = await response.transform(utf8.decoder).join();
          final list = jsonDecode(body) as List<dynamic>?;
          if (list != null) {
            for (final item in list) {
              final m = item as Map<String, dynamic>;
              final displayName = m['display_name'] as String? ?? '';
              final address = m['address'] as Map<String, dynamic>? ?? {};

              final lat = double.tryParse(m['lat']?.toString() ?? '');
              final lon = double.tryParse(m['lon']?.toString() ?? '');

              final state = address['state'] as String?;
              final country = address['country'] as String?;
              final city =
                  address['city'] as String? ??
                  address['town'] as String? ??
                  address['county'] as String?;
              final district = address['state_district'] as String?;
              final resultContext =
                  '$displayName ${city ?? ''} ${district ?? ''}';
              if (!_isInsideTamilNadu(
                lat: lat,
                lon: lon,
                state: state,
                country: country,
                city: city,
                district: district,
              )) {
                continue;
              }

              final parts = displayName.split(',');
              final title = parts.isNotEmpty ? parts[0].trim() : cleanQuery;

              final key = title.toLowerCase();
              if (seenTitles.contains(key)) continue;
              seenTitles.add(key);

              final List<String> subParts = [];
              if (parts.length > 1) {
                for (int i = 1; i < parts.length && subParts.length < 3; i++) {
                  final p = parts[i].trim();
                  if (p.isNotEmpty && p != title && !subParts.contains(p)) {
                    subParts.add(p);
                  }
                }
              }
              if (!subParts.any(
                (p) => p.toLowerCase().contains('tamil nadu'),
              )) {
                subParts.add('Tamil Nadu');
              }
              final subtitle = subParts.join(', ');

              String distanceStr = '';
              if (userLat != null &&
                  userLng != null &&
                  lat != null &&
                  lon != null) {
                final dMeters = Geolocator.distanceBetween(
                  userLat,
                  userLng,
                  lat,
                  lon,
                );
                distanceStr = '${(dMeters / 1000).toStringAsFixed(1)} km';
              }

              results.add(
                LocationItem(
                  id: 'nom_${m['place_id']}',
                  title: title,
                  subtitle: subtitle,
                  distance: distanceStr,
                  icon: Icons.place_rounded,
                  latitude: lat,
                  longitude: lon,
                ),
              );
            }
          }
        }
      } catch (e) {
        debugPrint('searchPlacesRealtime Nominatim error: $e');
      }
    }

    return results;
  }
}
