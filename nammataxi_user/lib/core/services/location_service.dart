import 'dart:async';
import 'dart:convert';
import 'dart:io';
import 'package:flutter/material.dart';
import 'package:geocoding/geocoding.dart';
import 'package:geolocator/geolocator.dart';
import 'package:google_fonts/google_fonts.dart';
import '../constants/app_colors.dart';

class LocationService {
  static bool _hasPromptedThisSession = false;

  static bool get hasPromptedThisSession => _hasPromptedThisSession;
  static void markPrompted() => _hasPromptedThisSession = true;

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
        debugPrint('getCurrentPosition error/timeout: $e. Trying last known...');
        try {
          position = await Geolocator.getLastKnownPosition();
        } catch (_) {}
      }

      // 4. Reverse geocode coordinates to a readable street/area address
      if (position != null) {
        try {
          final geocoding = Geocoding();
          final placemarks = await geocoding.placemarkFromCoordinates(
            position.latitude,
            position.longitude,
          ).timeout(const Duration(seconds: 5));

          if (placemarks.isNotEmpty) {
            final p = placemarks.first;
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
          debugPrint('Reverse geocoding plugin error: $e. Trying web reverse lookup...');
        }

        // Web Nominatim reverse lookup fallback
        final webAddress = await reverseGeocodeNominatim(
          position.latitude,
          position.longitude,
        );
        if (webAddress != null && webAddress.isNotEmpty) {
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
      final response =
          await request.close().timeout(const Duration(seconds: 3));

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
  static Future<String?> reverseGeocodeNominatim(double lat, double lng) async {
    try {
      final client = HttpClient();
      client.connectionTimeout = const Duration(seconds: 4);
      final url = Uri.parse(
        'https://nominatim.openstreetmap.org/reverse?lat=$lat&lon=$lng&format=json',
      );
      final request = await client.getUrl(url);
      request.headers.set('User-Agent', 'NammaCMTaxi/1.0');
      final response =
          await request.close().timeout(const Duration(seconds: 4));

      if (response.statusCode == 200) {
        final body = await response.transform(utf8.decoder).join();
        final data = jsonDecode(body) as Map<String, dynamic>;
        final address = data['address'] as Map<String, dynamic>?;

        if (address != null) {
          final road = address['road'] ?? address['suburb'] ?? address['neighbourhood'];
          final city = address['city'] ?? address['town'] ?? address['county'] ?? address['state_district'];
          if (road != null && city != null) {
            return '$road, $city';
          } else if (data['display_name'] != null) {
            final parts = (data['display_name'] as String).split(',');
            if (parts.length >= 2) {
              return '${parts[0].trim()}, ${parts[1].trim()}';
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
      isDismissible: false,
      enableDrag: false,
      backgroundColor: Colors.transparent,
      builder: (ctx) {
        return Container(
          padding: const EdgeInsets.fromLTRB(24, 24, 24, 32),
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

              const SizedBox(height: 20),

              // Animated Location Pin Icon
              Container(
                width: 72,
                height: 72,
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
                    size: 38,
                    color: AppColors.secondaryRed,
                  ),
                ),
              ),

              const SizedBox(height: 16),

              Text(
                'Allow Location Access?',
                textAlign: TextAlign.center,
                style: GoogleFonts.poppins(
                  fontSize: 20,
                  fontWeight: FontWeight.w800,
                  color: AppColors.textPrimary,
                ),
              ),

              const SizedBox(height: 8),

              Text(
                'To automatically detect your pickup spot, show nearby autos & taxis, and calculate accurate trip fares, Namma CM Taxi needs your device location.',
                textAlign: TextAlign.center,
                style: GoogleFonts.inter(
                  fontSize: 13,
                  color: AppColors.textSecondary,
                  height: 1.4,
                ),
              ),

              const SizedBox(height: 24),

              // Primary: While Using the App
              SizedBox(
                width: double.infinity,
                height: 50,
                child: ElevatedButton.icon(
                  onPressed: () => Navigator.of(ctx).pop(true),
                  icon: const Icon(Icons.my_location_rounded, size: 18),
                  label: Text(
                    'While using the app',
                    style: GoogleFonts.poppins(
                      fontSize: 15,
                      fontWeight: FontWeight.w700,
                    ),
                  ),
                  style: ElevatedButton.styleFrom(
                    backgroundColor: AppColors.primaryYellow,
                    foregroundColor: Colors.black,
                    elevation: 2,
                    shape: RoundedRectangleBorder(
                      borderRadius: BorderRadius.circular(14),
                    ),
                  ),
                ),
              ),

              const SizedBox(height: 10),

              // Secondary: Only this time
              SizedBox(
                width: double.infinity,
                height: 48,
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
                      fontSize: 14,
                      fontWeight: FontWeight.w600,
                    ),
                  ),
                ),
              ),

              const SizedBox(height: 8),

              // Don't Allow
              TextButton(
                onPressed: () => Navigator.of(ctx).pop(false),
                child: Text(
                  "Don't allow",
                  style: GoogleFonts.inter(
                    fontSize: 13,
                    fontWeight: FontWeight.w600,
                    color: AppColors.textSecondary,
                  ),
                ),
              ),
            ],
          ),
        );
      },
    );

    return result ?? false;
  }
}
