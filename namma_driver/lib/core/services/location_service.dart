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
  static Position? lastPosition;
  static String lastCity = 'Chennai';
  static double? get lastLatitude => lastPosition?.latitude ?? 13.0524;
  static double? get lastLongitude => lastPosition?.longitude ?? 80.2120;

  static bool get hasPromptedThisSession => _hasPromptedThisSession;
  static void markPrompted() => _hasPromptedThisSession = true;

  static String cleanCityName(String raw) {
    final lower = raw.toLowerCase().trim();
    if (lower.contains('madurai')) return 'Madurai';
    if (lower.contains('coimbatore') || lower.contains('kovai')) return 'Coimbatore';
    if (lower.contains('trichy') || lower.contains('tiruchirappalli')) return 'Trichy';
    if (lower.contains('salem')) return 'Salem';
    if (lower.contains('tirunelveli') || lower.contains('nellai')) return 'Tirunelveli';
    if (lower.contains('vellore')) return 'Vellore';
    if (lower.contains('chennai')) return 'Chennai';
    return raw.trim();
  }

  static Future<String?> requestAndGetRealLocation(BuildContext context) async {
    try {
      bool serviceEnabled = await Geolocator.isLocationServiceEnabled();
      if (!serviceEnabled) {
        if (context.mounted) {
          final turnOn = await _showGpsDisabledDialog(context);
          if (turnOn == true) {
            await Geolocator.openLocationSettings();
            await Future.delayed(const Duration(milliseconds: 1500));
            serviceEnabled = await Geolocator.isLocationServiceEnabled();
          }
        }
      }

      LocationPermission permission = await Geolocator.checkPermission();
      if (permission == LocationPermission.denied) {
        permission = await Geolocator.requestPermission();
        if (permission == LocationPermission.denied) {
          return null;
        }
      }

      if (permission == LocationPermission.deniedForever) {
        if (context.mounted) {
          _showPermissionDeniedForeverDialog(context);
        }
        return null;
      }

      Position? position;
      try {
        position = await Geolocator.getCurrentPosition(
          locationSettings: const LocationSettings(
            accuracy: LocationAccuracy.high,
            timeLimit: Duration(seconds: 8),
          ),
        );
      } catch (e) {
        try {
          position = await Geolocator.getLastKnownPosition();
        } catch (_) {}
      }

      if (position != null) {
        lastPosition = position;
        try {
          final geocoding = Geocoding();
          final placemarks = await geocoding.placemarkFromCoordinates(
            position.latitude,
            position.longitude,
          ).timeout(const Duration(seconds: 4));

          if (placemarks.isNotEmpty) {
            final p = placemarks.first;
            final detectedCity = p.locality ?? p.subAdministrativeArea ?? p.subLocality ?? '';
            if (detectedCity.isNotEmpty) {
              lastCity = cleanCityName(detectedCity);
            }

            final List<String> addressParts = [];
            final street = (p.street != null && p.street!.isNotEmpty) ? p.street! : (p.name ?? '');
            final subLocality = p.subLocality ?? '';
            final locality = p.locality ?? '';

            if (street.isNotEmpty && !street.contains('+')) addressParts.add(street);
            if (subLocality.isNotEmpty && !addressParts.contains(subLocality)) addressParts.add(subLocality);
            if (locality.isNotEmpty && !addressParts.contains(locality)) addressParts.add(locality);

            if (addressParts.isNotEmpty) {
              return addressParts.join(', ');
            }
          }
        } catch (_) {}

        final webAddress = await reverseGeocodeNominatim(position.latitude, position.longitude);
        if (webAddress != null && webAddress.isNotEmpty) return webAddress;

        return 'Near Vadapalani, Chennai (${position.latitude.toStringAsFixed(3)}, ${position.longitude.toStringAsFixed(3)})';
      }

      return '100 Feet Road, Vadapalani, Chennai';
    } catch (_) {
      return '100 Feet Road, Vadapalani, Chennai';
    }
  }

  static Future<bool?> _showGpsDisabledDialog(BuildContext context) {
    return showDialog<bool>(
      context: context,
      builder: (ctx) => AlertDialog(
        shape: RoundedRectangleBorder(borderRadius: BorderRadius.circular(20)),
        title: Row(
          children: [
            Container(
              padding: const EdgeInsets.all(8),
              decoration: const BoxDecoration(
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
          'Driver App requires GPS to track your vehicle location, receive nearby passenger ride bookings, and navigate routes.',
          style: GoogleFonts.inter(fontSize: 13, color: AppColors.textSecondary, height: 1.4),
        ),
        actions: [
          TextButton(
            onPressed: () => Navigator.pop(ctx, false),
            child: Text('Cancel', style: GoogleFonts.inter(color: AppColors.textSecondary)),
          ),
          ElevatedButton.icon(
            style: ElevatedButton.styleFrom(
              backgroundColor: AppColors.primaryYellow,
              foregroundColor: Colors.black,
            ),
            onPressed: () => Navigator.pop(ctx, true),
            icon: const Icon(Icons.settings, size: 16),
            label: Text('Open Settings', style: GoogleFonts.poppins(fontWeight: FontWeight.w700)),
          ),
        ],
      ),
    );
  }

  static void _showPermissionDeniedForeverDialog(BuildContext context) {
    ScaffoldMessenger.of(context).showSnackBar(
      SnackBar(
        content: Text(
          'Location permission is permanently denied. Enable it in App Settings.',
          style: GoogleFonts.inter(fontSize: 13, color: Colors.white),
        ),
        backgroundColor: Colors.black87,
        behavior: SnackBarBehavior.floating,
        action: SnackBarAction(
          label: 'Settings',
          textColor: AppColors.primaryYellow,
          onPressed: () => Geolocator.openAppSettings(),
        ),
      ),
    );
  }

  static Future<String?> reverseGeocodeNominatim(double lat, double lng) async {
    try {
      final client = HttpClient();
      client.connectionTimeout = const Duration(seconds: 4);
      final url = Uri.parse('https://nominatim.openstreetmap.org/reverse?lat=$lat&lon=$lng&format=json');
      final request = await client.getUrl(url);
      request.headers.set('User-Agent', 'NammaCMDriver/1.0');
      final response = await request.close().timeout(const Duration(seconds: 4));

      if (response.statusCode == 200) {
        final body = await response.transform(utf8.decoder).join();
        final data = jsonDecode(body) as Map<String, dynamic>;
        final address = data['address'] as Map<String, dynamic>?;

        if (address != null) {
          final road = address['road'] ?? address['suburb'] ?? address['neighbourhood'];
          final city = address['city'] ?? address['town'] ?? address['county'];
          if (road != null && city != null) {
            return '$road, $city';
          }
        }
      }
    } catch (_) {}
    return null;
  }
}
