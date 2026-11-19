import 'dart:async';
import 'dart:math' as math;

import 'package:flutter/material.dart';
import 'package:google_fonts/google_fonts.dart';
import 'package:latlong2/latlong.dart' as ll;
import 'package:provider/provider.dart';
import 'package:shared_preferences/shared_preferences.dart';
import 'package:url_launcher/url_launcher.dart';

import '../../core/constants/api_constants.dart';
import '../../core/constants/app_colors.dart';
import '../../core/localization/app_translations.dart';
import '../../core/localization/language_selector_sheet.dart';
import '../../core/services/api_service.dart';
import '../../core/services/location_service.dart';
import '../../core/services/notification_service.dart';
import '../../core/services/storage_service.dart';
import '../../models/location_item.dart';
import '../../models/promo_banner.dart';
import '../../models/rental_car_option.dart';
import '../../models/ride_history_item.dart';
import '../../models/saved_location.dart';
import '../../providers/auth_provider.dart';
import '../../providers/language_provider.dart';
import '../../providers/ride_provider.dart';
import '../rental/rental_booking_details_screen.dart';
import 'map_picker_screen.dart';
import 'ride_tracking_screen.dart';
import 'widgets/location_search_sheet.dart';

class HomeScreen extends StatefulWidget {
  const HomeScreen({super.key});

  @override
  State<HomeScreen> createState() => _HomeScreenState();
}

class _HomeScreenState extends State<HomeScreen> {
  late PageController _promoPageController;
  Timer? _promoAutoScrollTimer;
  int _currentPromoPage = 0;

  final StorageService _storageService = StorageService();
  String? _homeAddress;
  double? _homeLat;
  double? _homeLng;
  String? _workAddress;
  double? _workLat;
  double? _workLng;

  List<Map<String, dynamic>> _adminBanners = [];

  @override
  void initState() {
    super.initState();
    _loadSavedHomeAndWork();
    _fetchAdminBanners();
    _currentPromoPage = 1000;
    _promoPageController = PageController(
      viewportFraction: 0.90,
      initialPage: 1000,
    );
    _startPromoAutoScroll();

    WidgetsBinding.instance.addPostFrameCallback((_) {
      _checkAndPromptLocation();
    });
  }

  void _startPromoAutoScroll() {
    _promoAutoScrollTimer?.cancel();
    _promoAutoScrollTimer = Timer.periodic(const Duration(seconds: 4), (timer) {
      if (!mounted) return;
      if (_promoPageController.hasClients) {
        final nextPage = _currentPromoPage + 1;
        _promoPageController.animateToPage(
          nextPage,
          duration: const Duration(milliseconds: 650),
          curve: Curves.easeInOutCubic,
        );
      }
    });
  }

  @override
  void dispose() {
    _promoAutoScrollTimer?.cancel();
    _promoPageController.dispose();
    super.dispose();
  }

  Future<void> _checkAndPromptLocation() async {
    if (!LocationService.hasPromptedThisSession) {
      await Future.delayed(const Duration(milliseconds: 350));
      if (!mounted) return;

      final allowed = await LocationService.showPermissionSheet(context);
      if (!mounted) return;

      final rideProvider = Provider.of<RideProvider>(context, listen: false);

      if (allowed) {
        await _detectAndApplyLocation(rideProvider);
      } else {
        rideProvider.setLocationPermission(false);
      }
    }
  }

  Future<void> _detectAndApplyLocation(RideProvider rideProvider) async {
    rideProvider.setDetectingLocation(true);

    final address = await LocationService.requestAndGetRealLocation(context);
    if (!mounted) return;

    if (address != null && address.isNotEmpty) {
      rideProvider.setLocationPermission(true);
      final lat = LocationService.lastLatitude;
      final lng = LocationService.lastLongitude;
      final city = LocationService.lastCity;
      if (lat != null && lng != null) {
        final detectedCity = LocationItem.getCityNameFromCoordinates(
          lat,
          lng,
          fallbackCity: city.isNotEmpty ? city : 'Coimbatore',
        );
        rideProvider.setCurrentCoordinates(lat, lng, city: detectedCity);
        rideProvider.setPickup(address, lat: lat, lng: lng);
        rideProvider.setCurrentCity(detectedCity);
      } else {
        final detectedCity = LocationService.cleanCityName(
          city.isNotEmpty ? city : LocationService.extractCityFromAddress(address),
        );
        rideProvider.setCurrentCity(detectedCity);
        rideProvider.setPickup(address);
      }
    }
    rideProvider.setDetectingLocation(false);
  }

  String _getTamilVehicleName(String vehicleId) {
    final id = vehicleId.toLowerCase();
    if (id.contains('auto')) return 'ஆட்டோ';
    if (id.contains('daily') || id.contains('mini')) return 'மினி கேப்';
    if (id.contains('rental')) return 'கார் வாடகை';
    if (id.contains('outstation') || id.contains('suv')) return 'வெளியூர் SUV';
    if (id.contains('sedan') || id.contains('prime')) return 'பிரைம் செடான்';
    return AppTranslations.translateVehicleName(vehicleId, true);
  }

  Future<void> _loadSavedHomeAndWork() async {
    try {
      final prefs = await SharedPreferences.getInstance();
      final homeAddr = prefs.getString('user_saved_home_address');
      final homeLat = prefs.getDouble('user_saved_home_lat');
      final homeLng = prefs.getDouble('user_saved_home_lng');
      final workAddr = prefs.getString('user_saved_work_address');
      final workLat = prefs.getDouble('user_saved_work_lat');
      final workLng = prefs.getDouble('user_saved_work_lng');

      if (mounted) {
        setState(() {
          _homeAddress = homeAddr;
          _homeLat = homeLat;
          _homeLng = homeLng;
          _workAddress = workAddr;
          _workLat = workLat;
          _workLng = workLng;
        });
      }

      // Sync saved locations from MySQL database (Point 7)
      try {
        final auth = Provider.of<AuthProvider>(context, listen: false);
        final phone = auth.displayPhone;
        if (phone.isNotEmpty) {
          final serverLocs = await ApiService.getSavedLocations(phone);
          for (final loc in serverLocs) {
            final type = loc['type']?.toString().toLowerCase();
            final addr = loc['address']?.toString();
            final lat = loc['latitude'] != null ? double.tryParse(loc['latitude'].toString()) : null;
            final lng = loc['longitude'] != null ? double.tryParse(loc['longitude'].toString()) : null;

            if (type == 'home' && addr != null && addr.isNotEmpty) {
              _homeAddress = addr;
              _homeLat = lat;
              _homeLng = lng;
              await prefs.setString('user_saved_home_address', addr);
              if (lat != null) await prefs.setDouble('user_saved_home_lat', lat);
              if (lng != null) await prefs.setDouble('user_saved_home_lng', lng);
            } else if (type == 'work' && addr != null && addr.isNotEmpty) {
              _workAddress = addr;
              _workLat = lat;
              _workLng = lng;
              await prefs.setString('user_saved_work_address', addr);
              if (lat != null) await prefs.setDouble('user_saved_work_lat', lat);
              if (lng != null) await prefs.setDouble('user_saved_work_lng', lng);
            }
          }
          if (mounted) setState(() {});
        }
      } catch (dbErr) {
        debugPrint('Note syncing saved locations from DB: $dbErr');
      }
    } catch (e) {
      debugPrint('Error loading saved home/work: $e');
    }
  }

  Future<void> _fetchAdminBanners() async {
    try {
      final banners = await ApiService.getActiveBanners();
      if (mounted && banners.isNotEmpty) {
        setState(() {
          _adminBanners = banners;
        });
      }
    } catch (e) {
      debugPrint('Error fetching admin banners: $e');
    }
  }

  String _resolveBannerImageUrl(String raw) {
    if (raw.isEmpty) return '';
    final serverBase = ApiConstants.serverUrl.replaceAll(RegExp(r'/+$'), '');

    if (raw.startsWith('http://') || raw.startsWith('https://')) {
      final uri = Uri.tryParse(raw);
      if (uri != null) {
        final host = uri.host.toLowerCase();
        if (host == 'localhost' || host == '127.0.0.1' || host.contains('ngrok')) {
          final cleanPath = uri.path.replaceAll(RegExp(r'^/+'), '');
          return '$serverBase/$cleanPath';
        }
      }
      return raw;
    }

    final path = raw.replaceAll(RegExp(r'^/+'), '');
    return '$serverBase/$path';
  }

  Future<void> _openBannerLink(String? rawUrl) async {
    if (rawUrl == null || rawUrl.trim().isEmpty) return;
    final trimmed = rawUrl.trim();
    try {
      Uri? uri;
      if (trimmed.startsWith('http://') || trimmed.startsWith('https://')) {
        uri = Uri.tryParse(trimmed);
      } else {
        uri = Uri.tryParse('https://$trimmed');
      }

      if (uri != null) {
        final canLaunch = await canLaunchUrl(uri);
        if (canLaunch) {
          await launchUrl(
            uri,
            mode: LaunchMode.externalApplication,
          );
        } else {
          debugPrint('Cannot launch banner URL: $uri');
        }
      }
    } catch (e) {
      debugPrint('Error launching banner URL: $e');
    }
  }

  void _showShortcutSnackBar(
    BuildContext context, {
    required IconData icon,
    required String title,
    VoidCallback? onEdit,
  }) {
    final lang = Provider.of<LanguageProvider>(context, listen: false);
    ScaffoldMessenger.of(context).hideCurrentSnackBar();
    ScaffoldMessenger.of(context).showSnackBar(
      SnackBar(
        content: Row(
          children: [
            Icon(icon, color: Colors.white, size: 20),
            const SizedBox(width: 10),
            Expanded(
              child: Text(
                title,
                maxLines: 2,
                overflow: TextOverflow.ellipsis,
                style: GoogleFonts.inter(
                  fontSize: 12.5,
                  fontWeight: FontWeight.w600,
                  color: Colors.white,
                ),
              ),
            ),
          ],
        ),
        backgroundColor: const Color(0xFF0F172A),
        behavior: SnackBarBehavior.floating,
        shape: RoundedRectangleBorder(borderRadius: BorderRadius.circular(14)),
        duration: const Duration(seconds: 4),
        action: onEdit != null
            ? SnackBarAction(
                label: lang.isTamil ? 'மாற்று' : 'Edit',
                textColor: const Color(0xFF60A5FA),
                onPressed: onEdit,
              )
            : null,
      ),
    );
  }

  void _showSetAddressSheet(
    BuildContext context, {
    required bool isHome,
    required RideProvider rideProvider,
  }) {
    final lang = Provider.of<LanguageProvider>(context, listen: false);
    final initialText = isHome ? (_homeAddress ?? '') : (_workAddress ?? '');
    final controller = TextEditingController(text: initialText);
    double? detectedLat = isHome ? _homeLat : _workLat;
    double? detectedLng = isHome ? _homeLng : _workLng;
    bool isLocating = false;

    showModalBottomSheet(
      context: context,
      isScrollControlled: true,
      backgroundColor: Colors.transparent,
      builder: (sheetCtx) => StatefulBuilder(
        builder: (ctx, setSheetState) {
          final bottomInset = MediaQuery.of(ctx).viewInsets.bottom;
          return Container(
            padding: EdgeInsets.only(
              top: 16,
              left: 20,
              right: 20,
              bottom: bottomInset + 24,
            ),
            decoration: const BoxDecoration(
              color: Colors.white,
              borderRadius: BorderRadius.vertical(top: Radius.circular(28)),
            ),
            child: SingleChildScrollView(
              child: Column(
                mainAxisSize: MainAxisSize.min,
                crossAxisAlignment: CrossAxisAlignment.start,
                children: [
                  Center(
                    child: Container(
                      width: 44,
                      height: 5,
                      margin: const EdgeInsets.only(bottom: 16),
                      decoration: BoxDecoration(
                        color: const Color(0xFFCBD5E1),
                        borderRadius: BorderRadius.circular(3),
                      ),
                    ),
                  ),

                  // Header with Icon
                  Row(
                    children: [
                      Container(
                        padding: const EdgeInsets.all(10),
                        decoration: BoxDecoration(
                          color: isHome
                              ? const Color(0xFFEFF6FF)
                              : const Color(0xFFECFDF5),
                          borderRadius: BorderRadius.circular(14),
                        ),
                        child: Icon(
                          isHome ? Icons.home_rounded : Icons.work_rounded,
                          color: isHome
                              ? const Color(0xFF2563EB)
                              : const Color(0xFF059669),
                          size: 24,
                        ),
                      ),
                      const SizedBox(width: 12),
                      Expanded(
                        child: Column(
                          crossAxisAlignment: CrossAxisAlignment.start,
                          children: [
                            Text(
                              isHome
                                  ? (lang.isTamil
                                      ? 'வீட்டு முகவரியை அமைக்கவும்'
                                      : 'Set Home Address')
                                  : (lang.isTamil
                                      ? 'அலுவலக முகவரியை அமைக்கவும்'
                                      : 'Set Work Address'),
                              style: GoogleFonts.poppins(
                                fontSize: 17,
                                fontWeight: FontWeight.w800,
                                color: const Color(0xFF0F172A),
                              ),
                            ),
                            Text(
                              lang.isTamil
                                  ? 'ஒருமுறை அமைத்தால் எப்போதும் 1-தட்டலில் புக் செய்யலாம்'
                                  : 'Set once and book in 1-tap anytime',
                              style: GoogleFonts.inter(
                                fontSize: 12,
                                fontWeight: FontWeight.w500,
                                color: const Color(0xFF64748B),
                              ),
                            ),
                          ],
                        ),
                      ),
                      IconButton(
                        icon: const Icon(Icons.close_rounded, color: Color(0xFF64748B)),
                        onPressed: () => Navigator.pop(sheetCtx),
                      ),
                    ],
                  ),

                  const SizedBox(height: 18),

                  // 3 Easy Picker Options: Search Address | Pin on Map | Current Location (Points 4 & 5)
                  Row(
                    children: [
                      // Option 1: Search Address
                      Expanded(
                        child: InkWell(
                          onTap: () async {
                            final result = await showModalBottomSheet<LocationSearchResult>(
                              context: ctx,
                              isScrollControlled: true,
                              backgroundColor: Colors.transparent,
                              builder: (_) => LocationSearchSheet(
                                isPickup: false,
                                currentCity: rideProvider.currentCity,
                                userLat: rideProvider.currentLat,
                                userLng: rideProvider.currentLng,
                              ),
                            );
                            if (result != null && result.address.isNotEmpty) {
                              if (result.address == '__PIN_ON_MAP__') {
                                final mapResult = await Navigator.push<dynamic>(
                                  context,
                                  MaterialPageRoute(
                                    builder: (_) => MapPickerScreen(
                                      isPickup: false,
                                      initialAddress: controller.text.isNotEmpty ? controller.text : null,
                                      initialLatLng: (detectedLat != null && detectedLng != null)
                                          ? ll.LatLng(detectedLat!, detectedLng!)
                                          : (rideProvider.currentLat != null && rideProvider.currentLng != null
                                              ? ll.LatLng(rideProvider.currentLat!, rideProvider.currentLng!)
                                              : null),
                                    ),
                                  ),
                                );
                                if (mapResult != null) {
                                  if (mapResult is MapPickerResult) {
                                    controller.text = mapResult.address;
                                    detectedLat = mapResult.latitude;
                                    detectedLng = mapResult.longitude;
                                  } else {
                                    controller.text = mapResult.toString();
                                    detectedLat = rideProvider.dropLat;
                                    detectedLng = rideProvider.dropLng;
                                  }
                                  setSheetState(() {});
                                }
                              } else if (result.address == '__CURRENT_GPS__') {
                                final curr = await LocationService.requestAndGetRealLocation(context);
                                if (curr != null && curr.isNotEmpty) {
                                  controller.text = curr;
                                  detectedLat = LocationService.lastLatitude;
                                  detectedLng = LocationService.lastLongitude;
                                  setSheetState(() {});
                                }
                              } else {
                                controller.text = result.address;
                                detectedLat = result.latitude;
                                detectedLng = result.longitude;
                                setSheetState(() {});
                              }
                            }
                          },
                          borderRadius: BorderRadius.circular(14),
                          child: Container(
                            padding: const EdgeInsets.symmetric(vertical: 11, horizontal: 8),
                            decoration: BoxDecoration(
                              color: const Color(0xFFEFF6FF),
                              borderRadius: BorderRadius.circular(14),
                              border: Border.all(color: const Color(0xFFBFDBFE)),
                            ),
                            child: Row(
                              mainAxisAlignment: MainAxisAlignment.center,
                              children: [
                                const Icon(Icons.search_rounded, size: 18, color: Color(0xFF2563EB)),
                                const SizedBox(width: 6),
                                Flexible(
                                  child: Text(
                                    lang.isTamil ? 'முகவரி தேடல்' : 'Search Address',
                                    maxLines: 1,
                                    overflow: TextOverflow.ellipsis,
                                    style: GoogleFonts.inter(
                                      fontSize: 12,
                                      fontWeight: FontWeight.w700,
                                      color: const Color(0xFF1D4ED8),
                                    ),
                                  ),
                                ),
                              ],
                            ),
                          ),
                        ),
                      ),

                      const SizedBox(width: 8),

                      // Option 2: Pin on Map
                      Expanded(
                        child: InkWell(
                          onTap: () async {
                            final mapResult = await Navigator.push<dynamic>(
                              context,
                              MaterialPageRoute(
                                builder: (_) => MapPickerScreen(
                                  isPickup: false,
                                  initialAddress: controller.text.isNotEmpty ? controller.text : null,
                                  initialLatLng: (detectedLat != null && detectedLng != null)
                                      ? ll.LatLng(detectedLat!, detectedLng!)
                                      : (rideProvider.currentLat != null && rideProvider.currentLng != null
                                          ? ll.LatLng(rideProvider.currentLat!, rideProvider.currentLng!)
                                          : null),
                                ),
                              ),
                            );
                            if (mapResult != null) {
                              if (mapResult is MapPickerResult) {
                                controller.text = mapResult.address;
                                detectedLat = mapResult.latitude;
                                detectedLng = mapResult.longitude;
                              } else {
                                controller.text = mapResult.toString();
                                detectedLat = rideProvider.dropLat;
                                detectedLng = rideProvider.dropLng;
                              }
                              setSheetState(() {});
                            }
                          },
                          borderRadius: BorderRadius.circular(14),
                          child: Container(
                            padding: const EdgeInsets.symmetric(vertical: 11, horizontal: 8),
                            decoration: BoxDecoration(
                              color: const Color(0xFFFFFBEB),
                              borderRadius: BorderRadius.circular(14),
                              border: Border.all(color: const Color(0xFFFDE68A)),
                            ),
                            child: Row(
                              mainAxisAlignment: MainAxisAlignment.center,
                              children: [
                                const Icon(Icons.pin_drop_rounded, size: 18, color: Color(0xFFD97706)),
                                const SizedBox(width: 6),
                                Flexible(
                                  child: Text(
                                    lang.isTamil ? 'வரைபடம்' : 'Pin on Map',
                                    maxLines: 1,
                                    overflow: TextOverflow.ellipsis,
                                    style: GoogleFonts.inter(
                                      fontSize: 12,
                                      fontWeight: FontWeight.w700,
                                      color: const Color(0xFFB45309),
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

                  const SizedBox(height: 8),

                  // Option 3: 1-Tap "Use Current Location" Button
                  InkWell(
                    onTap: isLocating
                        ? null
                        : () async {
                            setSheetState(() => isLocating = true);
                            try {
                              String? currAddr = rideProvider.pickupLocation;
                              double? cLat = rideProvider.pickupLat ?? rideProvider.currentLat;
                              double? cLng = rideProvider.pickupLng ?? rideProvider.currentLng;

                              if (currAddr.isEmpty || cLat == null || cLng == null) {
                                currAddr = await LocationService.requestAndGetRealLocation(context);
                                cLat = LocationService.lastLatitude;
                                cLng = LocationService.lastLongitude;
                              }

                              if (currAddr != null && currAddr.isNotEmpty) {
                                controller.text = currAddr;
                                detectedLat = cLat;
                                detectedLng = cLng;
                              }
                            } catch (_) {}
                            if (ctx.mounted) {
                              setSheetState(() => isLocating = false);
                            }
                          },
                    borderRadius: BorderRadius.circular(14),
                    child: Container(
                      padding: const EdgeInsets.symmetric(horizontal: 14, vertical: 11),
                      decoration: BoxDecoration(
                        color: const Color(0xFFF8FAFC),
                        borderRadius: BorderRadius.circular(14),
                        border: Border.all(color: const Color(0xFFE2E8F0)),
                      ),
                      child: Row(
                        children: [
                          if (isLocating)
                            const SizedBox(
                              width: 16,
                              height: 16,
                              child: CircularProgressIndicator(strokeWidth: 2),
                            )
                          else
                            const Icon(
                              Icons.my_location_rounded,
                              size: 16,
                              color: Color(0xFFDC2626),
                            ),
                          const SizedBox(width: 8),
                          Expanded(
                            child: Text(
                              isLocating
                                  ? (lang.isTamil ? 'இடம் கண்டறியப்படுகிறது...' : 'Detecting your location...')
                                  : (lang.isTamil ? 'தற்போதைய இருப்பிடத்தைப் பயன்படுத்து' : 'Use Current Location'),
                              style: GoogleFonts.inter(
                                fontSize: 12.5,
                                fontWeight: FontWeight.w700,
                                color: const Color(0xFF0F172A),
                              ),
                            ),
                          ),
                          const Icon(Icons.arrow_forward_ios_rounded, size: 12, color: Color(0xFF94A3B8)),
                        ],
                      ),
                    ),
                  ),

                  const SizedBox(height: 14),

                  // Text field for custom typing/editing
                  Text(
                    lang.isTamil ? 'முகவரி விவரங்கள்' : 'Address details',
                    style: GoogleFonts.poppins(
                      fontSize: 12.5,
                      fontWeight: FontWeight.w700,
                      color: const Color(0xFF334155),
                    ),
                  ),
                  const SizedBox(height: 6),
                  TextField(
                    controller: controller,
                    maxLines: 2,
                    style: GoogleFonts.inter(fontSize: 13.5, fontWeight: FontWeight.w600),
                    decoration: InputDecoration(
                      hintText: isHome
                          ? (lang.isTamil ? 'எ.கா. எண் 12, காந்தி நகர், கோயம்புத்தூர்' : 'e.g. Door No, Street, Area, City')
                          : (lang.isTamil ? 'எ.கா. டைடல் பார்க், பீளமேடு, கோயம்புத்தூர்' : 'e.g. Office Name, IT Park, Area, City'),
                      hintStyle: GoogleFonts.inter(fontSize: 12.5, color: const Color(0xFF94A3B8)),
                      filled: true,
                      fillColor: const Color(0xFFF8FAFC),
                      contentPadding: const EdgeInsets.symmetric(horizontal: 14, vertical: 12),
                      border: OutlineInputBorder(
                        borderRadius: BorderRadius.circular(14),
                        borderSide: const BorderSide(color: Color(0xFFCBD5E1)),
                      ),
                      enabledBorder: OutlineInputBorder(
                        borderRadius: BorderRadius.circular(14),
                        borderSide: const BorderSide(color: Color(0xFFCBD5E1)),
                      ),
                      focusedBorder: OutlineInputBorder(
                        borderRadius: BorderRadius.circular(14),
                        borderSide: const BorderSide(color: Color(0xFF2563EB), width: 1.8),
                      ),
                    ),
                  ),

                  const SizedBox(height: 20),

                  // Save & Book Button
                  SizedBox(
                    width: double.infinity,
                    height: 50,
                    child: ElevatedButton(
                      onPressed: () async {
                        final enteredAddress = controller.text.trim();
                        if (enteredAddress.isEmpty) {
                          ScaffoldMessenger.of(context).showSnackBar(
                            SnackBar(
                              content: Text(lang.isTamil ? 'முகவரியை உள்ளிடவும்' : 'Please enter an address'),
                              behavior: SnackBarBehavior.floating,
                            ),
                          );
                          return;
                        }

                        // Auto geocode coordinates if user typed address manually
                        if (detectedLat == null || detectedLng == null) {
                          try {
                            final places = await LocationService.searchPlacesRealtime(
                              enteredAddress,
                              city: rideProvider.currentCity,
                            );
                            if (places.isNotEmpty) {
                              detectedLat = places.first.latitude;
                              detectedLng = places.first.longitude;
                            }
                          } catch (_) {}
                        }

                        final prefs = await SharedPreferences.getInstance();
                        final prefix = isHome ? 'user_saved_home' : 'user_saved_work';
                        await prefs.setString('${prefix}_address', enteredAddress);
                        if (detectedLat != null && detectedLng != null) {
                          await prefs.setDouble('${prefix}_lat', detectedLat!);
                          await prefs.setDouble('${prefix}_lng', detectedLng!);
                        }

                        // Also persist to StorageService
                        await _storageService.saveLocation(
                          SavedLocation(
                            id: isHome ? 'loc_home' : 'loc_work',
                            title: isHome ? 'Home' : 'Work',
                            address: enteredAddress,
                            tag: isHome ? 'home' : 'work',
                            latitude: detectedLat,
                            longitude: detectedLng,
                          ),
                        );

                        // Point 7: Store Home and Work location in MySQL Database
                        try {
                          final auth = Provider.of<AuthProvider>(context, listen: false);
                          final phone = auth.displayPhone;
                          if (phone.isNotEmpty) {
                            ApiService.saveUserLocation(
                              phone: phone,
                              type: isHome ? 'home' : 'work',
                              address: enteredAddress,
                              latitude: detectedLat,
                              longitude: detectedLng,
                            );
                          }
                        } catch (e) {
                          debugPrint('Error saving location to DB: $e');
                        }

                        if (mounted) {
                          setState(() {
                            if (isHome) {
                              _homeAddress = enteredAddress;
                              _homeLat = detectedLat;
                              _homeLng = detectedLng;
                            } else {
                              _workAddress = enteredAddress;
                              _workLat = detectedLat;
                              _workLng = detectedLng;
                            }
                          });

                          // Point 6: Immediately set as drop location
                          rideProvider.setDrop(
                            enteredAddress,
                            lat: detectedLat,
                            lng: detectedLng,
                          );
                        }

                        if (sheetCtx.mounted) {
                          Navigator.pop(sheetCtx);
                        }

                        if (context.mounted) {
                          _showShortcutSnackBar(
                            context,
                            icon: isHome ? Icons.home_rounded : Icons.work_rounded,
                            title: isHome
                                ? (lang.isTamil
                                    ? 'வீட்டு முகவரி சேமிக்கப்பட்டு இலக்காக அமைக்கப்பட்டது!'
                                    : 'Home address saved & set as destination!')
                                : (lang.isTamil
                                    ? 'அலுவலக முகவரி சேமிக்கப்பட்டு இலக்காக அமைக்கப்பட்டது!'
                                    : 'Work address saved & set as destination!'),
                            onEdit: () => _showSetAddressSheet(
                              context,
                              isHome: isHome,
                              rideProvider: rideProvider,
                            ),
                          );
                        }
                      },
                      style: ElevatedButton.styleFrom(
                        backgroundColor: isHome ? const Color(0xFF2563EB) : const Color(0xFF059669),
                        shape: RoundedRectangleBorder(borderRadius: BorderRadius.circular(14)),
                        elevation: 0,
                      ),
                      child: Text(
                        lang.isTamil ? 'சேமித்து இலக்காக அமை' : 'Save & Set Destination',
                        style: GoogleFonts.poppins(
                          fontSize: 15,
                          fontWeight: FontWeight.w700,
                          color: Colors.white,
                        ),
                      ),
                    ),
                  ),
                ],
              ),
            ),
          );
        },
      ),
    );
  }

  @override
  Widget build(BuildContext context) {
    final rideProvider = Provider.of<RideProvider>(context);
    final lang = Provider.of<LanguageProvider>(context);

    return Scaffold(
      backgroundColor: const Color(0xFFF8FAFC),
      body: SafeArea(
        child: Column(
          children: [
            // Top App Bar / Header
            _buildHeader(context, rideProvider),

            // Scrollable Content
            Expanded(
              child: Stack(
                children: [
                  SingleChildScrollView(
                    physics: const BouncingScrollPhysics(),
                    padding: const EdgeInsets.only(bottom: 96),
                    child: Column(
                      crossAxisAlignment: CrossAxisAlignment.start,
                      children: [
                        // 1. Hero Search & Route Card (High Readability for 18-50)
                        _buildRouteCard(context, rideProvider),

                        const SizedBox(height: 14),

                        // 2. Quick Destination Shortcuts (Home, Work, Station, Airport)
                        _buildQuickShortcuts(context, rideProvider),

                        const SizedBox(height: 20),

                        // 3. Highlighted Choose Your Ride Section (Item 2)
                        _buildVehicleList(rideProvider),

                        const SizedBox(height: 18),

                        // 5. Special Promotions & Offers Carousel
                        _buildPromoBanners(context),

                        const SizedBox(height: 22),

                        // 6. Popular Hubs / Recent Places in City
                        _buildSavedPlaces(context, rideProvider),

                        const SizedBox(height: 12),
                      ],
                    ),
                  ),

                  // 7. Floating Transparent Bottom Booking Bar
                  Positioned(
                    left: 0,
                    right: 0,
                    bottom: 12,
                    child: _buildBottomBookingBar(context, rideProvider),
                  ),
                ],
              ),
            ),
          ],
        ),
      ),
    );
  }

  // ---------------------------------------------------------------------------
  // HEADER: Modern, Clean, Friendly for All Ages (18-50)
  // ---------------------------------------------------------------------------
  Widget _buildHeader(BuildContext context, RideProvider rideProvider) {
    final lang = Provider.of<LanguageProvider>(context);
    String userName = 'User';
    try {
      final auth = Provider.of<AuthProvider>(context);
      if (auth.currentUser?.name.isNotEmpty == true) {
        userName = auth.currentUser!.name.split(' ').first;
      } else if (auth.displayName.isNotEmpty) {
        userName = auth.displayName.split(' ').first;
      }
    } catch (_) {}

    final currentCity = rideProvider.currentCity.isNotEmpty
        ? rideProvider.currentCity
        : 'Coimbatore';

    return Container(
      padding: const EdgeInsets.fromLTRB(16, 12, 16, 16),
      decoration: BoxDecoration(
        gradient: const LinearGradient(
          colors: [
            Color(0xFF991B1B), // TVK Deep Maroon Red
            Color(0xFFD32F2F), // Vibrant Red
            Color(0xFFFFA000), // Taxi Warm Gold
          ],
          begin: Alignment.topLeft,
          end: Alignment.bottomRight,
        ),
        boxShadow: [
          BoxShadow(
            color: const Color(0xFF991B1B).withValues(alpha: 0.25),
            blurRadius: 14,
            offset: const Offset(0, 4),
          ),
        ],
      ),
      child: Column(
        children: [
          Row(
            mainAxisAlignment: MainAxisAlignment.spaceBetween,
            children: [
              // User Greeting & City Indicator
              Expanded(
                child: Row(
                  children: [
                
                    Expanded(
                      child: Column(
                        crossAxisAlignment: CrossAxisAlignment.start,
                        children: [
                          Row(
                            children: [
                              Flexible(
                                child: Text(
                                  '${lang.tr('vanakkam')}, $userName',
                                  maxLines: 1,
                                  overflow: TextOverflow.ellipsis,
                                  style: GoogleFonts.poppins(
                                    fontSize: 17,
                                    fontWeight: FontWeight.w800,
                                    color: Colors.white,
                                    letterSpacing: 0.2,
                                  ),
                                ),
                              ),
                              const SizedBox(width: 6),
                              const WavingHandEmoji(),
                            ],
                          ),
                          // Live City Chip (Tapping refreshes GPS)
                          InkWell(
                            onTap: () => _detectAndApplyLocation(rideProvider),
                            borderRadius: BorderRadius.circular(12),
                            child: Row(
                              mainAxisSize: MainAxisSize.min,
                              children: [
                                const Icon(
                                  Icons.location_on_rounded,
                                  size: 13,
                                  color: Color(0xFFFFD54F),
                                ),
                                const SizedBox(width: 2),
                                Text(
                                  lang.trLocation(currentCity),
                                  style: GoogleFonts.inter(
                                    fontSize: 12,
                                    fontWeight: FontWeight.w700,
                                    color: Colors.white.withValues(alpha: 0.95),
                                  ),
                                ),
                                const SizedBox(width: 3),
                                const Icon(
                                  Icons.refresh_rounded,
                                  size: 11,
                                  color: Colors.white70,
                                ),
                              ],
                            ),
                          ),
                        ],
                      ),
                    ),
                  ],
                ),
              ),

              const SizedBox(width: 8),

              // Action Buttons: Language Switcher & Safety SOS
              Row(
                children: [
                  // 1-Tap Language Toggle (Essential for Tamil elders 40-50!)
                  Material(
                    color: Colors.white,
                    borderRadius: BorderRadius.circular(20),
                    child: InkWell(
                      onTap: () => showAppLanguageBottomSheet(context, lang),
                      borderRadius: BorderRadius.circular(20),
                      child: Container(
                        padding: const EdgeInsets.symmetric(horizontal: 10, vertical: 6),
                        decoration: BoxDecoration(
                          color: Colors.white,
                          borderRadius: BorderRadius.circular(20),
                          boxShadow: const [
                            BoxShadow(
                              color: Colors.black12,
                              blurRadius: 4,
                              offset: Offset(0, 1),
                            ),
                          ],
                        ),
                        child: Row(
                          mainAxisSize: MainAxisSize.min,
                          children: [
                            Text(
                              lang.isTamil ? 'தமிழ்' : 'ENG',
                              style: GoogleFonts.poppins(
                                fontSize: 11.5,
                                fontWeight: FontWeight.w800,
                                color: const Color(0xFFB71C1C),
                              ),
                            ),
                            const SizedBox(width: 2),
                            const Icon(
                              Icons.keyboard_arrow_down_rounded,
                              size: 14,
                              color: Color(0xFFB71C1C),
                            ),
                          ],
                        ),
                      ),
                    ),
                  ),

                 
                 
                ],
              ),
            ],
          ),
        ],
      ),
    );
  }

  // ---------------------------------------------------------------------------
  // HERO ROUTE & SEARCH CARD: Big, Clear, High Readability
  // ---------------------------------------------------------------------------
  Widget _buildRouteCard(BuildContext context, RideProvider rideProvider) {
    final lang = Provider.of<LanguageProvider>(context);

    return Container(
      margin: const EdgeInsets.fromLTRB(16, 16, 16, 0),
      padding: const EdgeInsets.all(16),
      decoration: BoxDecoration(
        color: Colors.white,
        borderRadius: BorderRadius.circular(24),
        boxShadow: [
          BoxShadow(
            color: Colors.black.withValues(alpha: 0.05),
            blurRadius: 16,
            offset: const Offset(0, 6),
          ),
        ],
      ),
      child: Column(
        children: [
          // 1. Pickup Location Row
          InkWell(
            onTap: () => _showLocationSearchSheet(
              context,
              rideProvider,
              isPickup: true,
            ),
            borderRadius: BorderRadius.circular(14),
            child: Padding(
              padding: const EdgeInsets.symmetric(vertical: 4),
              child: Row(
                children: [
                  Container(
                    width: 14,
                    height: 14,
                    decoration: BoxDecoration(
                      color: AppColors.success,
                      shape: BoxShape.circle,
                      border: Border.all(color: Colors.white, width: 2),
                      boxShadow: [
                        BoxShadow(
                          color: AppColors.success.withValues(alpha: 0.4),
                          blurRadius: 6,
                        ),
                      ],
                    ),
                  ),
                  const SizedBox(width: 12),
                  Expanded(
                    child: Column(
                      crossAxisAlignment: CrossAxisAlignment.start,
                      children: [
                        Text(
                          lang.tr('pickupLocation'),
                          style: GoogleFonts.inter(
                            fontSize: 11,
                            color: AppColors.textMuted,
                            fontWeight: FontWeight.w700,
                            letterSpacing: 0.3,
                          ),
                        ),
                        const SizedBox(height: 1),
                        Text(
                          rideProvider.pickupLocation.isEmpty
                              ? lang.tr('whereAreYouStarting')
                              : lang.trLocation(rideProvider.pickupLocation),
                          maxLines: 1,
                          overflow: TextOverflow.ellipsis,
                          style: GoogleFonts.inter(
                            fontSize: 14.5,
                            fontWeight: FontWeight.w700,
                            color: rideProvider.pickupLocation.isEmpty
                                ? AppColors.textMuted
                                : AppColors.textPrimary,
                          ),
                        ),
                      ],
                    ),
                  ),
                  const SizedBox(width: 8),
                  // Dedicated "My GPS" Button
                  Material(
                    color: const Color(0xFFF1F5F9),
                    borderRadius: BorderRadius.circular(12),
                    child: InkWell(
                      onTap: rideProvider.isDetectingLocation
                          ? null
                          : () => _detectAndApplyLocation(rideProvider),
                      borderRadius: BorderRadius.circular(12),
                      child: Padding(
                        padding: const EdgeInsets.symmetric(horizontal: 10, vertical: 7),
                        child: rideProvider.isDetectingLocation
                            ? const SizedBox(
                                width: 16,
                                height: 16,
                                child: CircularProgressIndicator(
                                  strokeWidth: 2,
                                  valueColor: AlwaysStoppedAnimation<Color>(
                                    Color(0xFFD32F2F),
                                  ),
                                ),
                              )
                            : Row(
                                mainAxisSize: MainAxisSize.min,
                                children: [
                                  const Icon(
                                    Icons.my_location_rounded,
                                    size: 15,
                                    color: Color(0xFFD32F2F),
                                  ),
                                  const SizedBox(width: 4),
                                  Text(
                                    lang.isTamil ? 'GPS' : 'GPS',
                                    style: GoogleFonts.inter(
                                      fontSize: 11,
                                      fontWeight: FontWeight.w800,
                                      color: const Color(0xFFD32F2F),
                                    ),
                                  ),
                                ],
                              ),
                      ),
                    ),
                  ),
                ],
              ),
            ),
          ),

          // Divider with connector line
          Padding(
            padding: const EdgeInsets.symmetric(vertical: 4),
            child: Row(
              children: [
                const SizedBox(width: 6),
                Container(
                  width: 2,
                  height: 20,
                  decoration: BoxDecoration(
                    color: const Color(0xFFCBD5E1),
                    borderRadius: BorderRadius.circular(1),
                  ),
                ),
                const SizedBox(width: 20),
                Expanded(
                  child: Container(
                    height: 1,
                    color: const Color(0xFFF1F5F9),
                  ),
                ),
              ],
            ),
          ),

          // 2. Large Hero "Where to?" Destination Box (Very easy for 18-50)
          Material(
            color: const Color(0xFFFFFBEB), // Soft Warm Amber Tint
            borderRadius: BorderRadius.circular(16),
            child: InkWell(
              onTap: () => _showLocationSearchSheet(context, rideProvider),
              borderRadius: BorderRadius.circular(16),
              child: Padding(
                padding: const EdgeInsets.symmetric(horizontal: 14, vertical: 12),
                child: Row(
                  children: [
                    Container(
                      width: 14,
                      height: 14,
                      decoration: BoxDecoration(
                        color: const Color(0xFFDC2626),
                        shape: BoxShape.circle,
                        border: Border.all(color: Colors.white, width: 2),
                        boxShadow: [
                          BoxShadow(
                            color: const Color(0xFFDC2626).withValues(alpha: 0.4),
                            blurRadius: 6,
                          ),
                        ],
                      ),
                    ),
                    const SizedBox(width: 12),
                    Expanded(
                      child: Column(
                        crossAxisAlignment: CrossAxisAlignment.start,
                        children: [
                          Text(
                            lang.tr('dropLocation'),
                            style: GoogleFonts.inter(
                              fontSize: 11,
                              color: const Color(0xFFB45309),
                              fontWeight: FontWeight.w700,
                              letterSpacing: 0.3,
                            ),
                          ),
                          const SizedBox(height: 1),
                          Text(
                            rideProvider.dropLocation.isEmpty
                                ? (lang.isTamil
                                    ? 'எங்கு செல்ல வேண்டும்? - தேடவும்'
                                    : 'Where to? - Search drop location')
                                : lang.trLocation(rideProvider.dropLocation),
                            maxLines: 1,
                            overflow: TextOverflow.ellipsis,
                            style: GoogleFonts.inter(
                              fontSize: 15,
                              fontWeight: FontWeight.w800,
                              color: rideProvider.dropLocation.isEmpty
                                  ? const Color(0xFF92400E)
                                  : AppColors.textPrimary,
                            ),
                          ),
                        ],
                      ),
                    ),
                    Container(
                      padding: const EdgeInsets.all(8),
                      decoration: BoxDecoration(
                        color: const Color(0xFFF59E0B),
                        borderRadius: BorderRadius.circular(12),
                        boxShadow: const [
                          BoxShadow(
                            color: Colors.black12,
                            blurRadius: 4,
                            offset: Offset(0, 1),
                          ),
                        ],
                      ),
                      child: const Icon(
                        Icons.search_rounded,
                        color: Colors.white,
                        size: 20,
                      ),
                    ),
                  ],
                ),
              ),
            ),
          ),

          // 3. Trip Distance & Selected Vehicle Strip (Shows when route is selected)
          if (rideProvider.dropLocation.trim().isNotEmpty &&
              rideProvider.hasSelectedVehicle) ...[
            const SizedBox(height: 12),
            Container(
              padding: const EdgeInsets.symmetric(horizontal: 12, vertical: 8),
              decoration: BoxDecoration(
                color: const Color(0xFFF8FAFC),
                borderRadius: BorderRadius.circular(14),
                border: Border.all(color: const Color(0xFFE2E8F0)),
              ),
              child: Row(
                mainAxisAlignment: MainAxisAlignment.spaceBetween,
                children: [
                  Row(
                    mainAxisSize: MainAxisSize.min,
                    children: [
                      const Icon(
                        Icons.route_rounded,
                        size: 16,
                        color: Color(0xFF2563EB),
                      ),
                      const SizedBox(width: 6),
                      Text(
                        '${lang.tr('tripDistance')}: ${rideProvider.tripDistanceKm.toStringAsFixed(1)} ${lang.tr('km')}',
                        style: GoogleFonts.inter(
                          fontSize: 12.5,
                          fontWeight: FontWeight.w700,
                          color: AppColors.textPrimary,
                        ),
                      ),
                    ],
                  ),
                  if (rideProvider.hasSelectedVehicle)
                    Container(
                      padding: const EdgeInsets.symmetric(horizontal: 10, vertical: 4),
                      decoration: BoxDecoration(
                        color: const Color(0xFFFEF3C7),
                        borderRadius: BorderRadius.circular(8),
                      ),
                      child: Text(
                        '${lang.isTamil ? _getTamilVehicleName(rideProvider.selectedVehicle.id) : rideProvider.selectedVehicle.name} • ₹${rideProvider.selectedVehicleFare.toInt()}',
                        style: GoogleFonts.poppins(
                          fontSize: 12,
                          fontWeight: FontWeight.w800,
                          color: const Color(0xFFB45309),
                        ),
                      ),
                    )
                  else
                    Container(
                      padding: const EdgeInsets.symmetric(horizontal: 10, vertical: 4),
                      decoration: BoxDecoration(
                        color: const Color(0xFFF1F5F9),
                        borderRadius: BorderRadius.circular(8),
                      ),
                      child: Text(
                        lang.isTamil ? 'வாகனம் தேர்ந்தெடுக்கவும்' : 'Select Vehicle',
                        style: GoogleFonts.poppins(
                          fontSize: 12,
                          fontWeight: FontWeight.w700,
                          color: const Color(0xFF64748B),
                        ),
                      ),
                    ),
                ],
              ),
            ),
          ],
        ],
      ),
    );
  }

  // ---------------------------------------------------------------------------
  // QUICK SHORTCUTS: 1-Tap Booking for Daily Commuters (18-50)
  // ---------------------------------------------------------------------------
  Widget _buildQuickShortcuts(BuildContext context, RideProvider rideProvider) {
    final lang = Provider.of<LanguageProvider>(context);

    final shortcuts = [
      {
        'key': 'home',
        'icon': Icons.home_rounded,
        'labelEn': 'Home',
        'labelTa': 'வீடு',
        'subEn': (_homeAddress != null && _homeAddress!.isNotEmpty) ? 'Saved' : 'Set once',
        'subTa': (_homeAddress != null && _homeAddress!.isNotEmpty) ? 'சேமிக்கப்பட்டது' : 'அமைக்க',
        'color': const Color(0xFF2563EB),
        'bg': const Color(0xFFEFF6FF),
        'isSet': _homeAddress != null && _homeAddress!.isNotEmpty,
      },
      {
        'key': 'work',
        'icon': Icons.work_rounded,
        'labelEn': 'Work',
        'labelTa': 'அலுவலகம்',
        'subEn': (_workAddress != null && _workAddress!.isNotEmpty) ? 'Saved' : 'Set once',
        'subTa': (_workAddress != null && _workAddress!.isNotEmpty) ? 'சேமிக்கப்பட்டது' : 'அமைக்க',
        'color': const Color(0xFF059669),
        'bg': const Color(0xFFECFDF5),
        'isSet': _workAddress != null && _workAddress!.isNotEmpty,
      },
      {
        'key': 'junction',
        'icon': Icons.train_rounded,
        'labelEn': 'Junction',
        'labelTa': 'ஜங்ஷன்',
        'subEn': (() {
          final lat = rideProvider.pickupLat ?? rideProvider.currentLat ?? LocationService.lastLatitude;
          final lng = rideProvider.pickupLng ?? rideProvider.currentLng ?? LocationService.lastLongitude;
          final j = LocationItem.getJunctionForLocation(
            city: rideProvider.currentCity,
            userLat: lat,
            userLng: lng,
          );
          return j.title
              .replaceAll(' Railway Station', '')
              .replaceAll(' Junction', '')
              .replaceAll(' (MGR Central)', '')
              .trim();
        })(),
        'subTa': 'ரயில் நிலையம்',
        'color': const Color(0xFFD97706),
        'bg': const Color(0xFFFFFBEB),
        'isSet': true,
      },
      {
        'key': 'airport',
        'icon': Icons.flight_takeoff_rounded,
        'labelEn': 'Airport',
        'labelTa': 'விமானம்',
        'subEn': (() {
          final lat = rideProvider.pickupLat ?? rideProvider.currentLat ?? LocationService.lastLatitude;
          final lng = rideProvider.pickupLng ?? rideProvider.currentLng ?? LocationService.lastLongitude;
          final a = LocationItem.getAirportForLocation(
            city: rideProvider.currentCity,
            userLat: lat,
            userLng: lng,
          );
          return a.title.contains('(')
              ? a.title.split('(')[1].replaceAll(')', '').trim()
              : a.title.replaceAll(' International Airport', '').trim();
        })(),
        'subTa': 'ஏர்போர்ட்',
        'color': const Color(0xFFDC2626),
        'bg': const Color(0xFFFEF2F2),
        'isSet': true,
      },
    ];

    return Padding(
      padding: const EdgeInsets.symmetric(horizontal: 16),
      child: Row(
        mainAxisAlignment: MainAxisAlignment.spaceBetween,
        children: shortcuts.map((s) {
          final key = s['key'] as String;
          final color = s['color'] as Color;
          final bg = s['bg'] as Color;
          final icon = s['icon'] as IconData;
          final label = lang.isTamil ? s['labelTa'] as String : s['labelEn'] as String;
          final sub = lang.isTamil ? s['subTa'] as String : s['subEn'] as String;
          final isSet = s['isSet'] as bool;

          return Expanded(
            child: Padding(
              padding: const EdgeInsets.symmetric(horizontal: 4),
              child: Material(
                color: bg,
                borderRadius: BorderRadius.circular(16),
                child: InkWell(
                  onTap: () {
                    if (key == 'home') {
                      if (_homeAddress != null && _homeAddress!.isNotEmpty) {
                        rideProvider.setDrop(
                          _homeAddress!,
                          lat: _homeLat,
                          lng: _homeLng,
                        );
                        _showShortcutSnackBar(
                          context,
                          icon: Icons.home_rounded,
                          title: lang.isTamil
                              ? 'இலக்கு: வீடு - $_homeAddress'
                              : 'Drop set to Home: $_homeAddress',
                          onEdit: () => _showSetAddressSheet(
                            context,
                            isHome: true,
                            rideProvider: rideProvider,
                          ),
                        );
                      } else {
                        _showSetAddressSheet(
                          context,
                          isHome: true,
                          rideProvider: rideProvider,
                        );
                      }
                    } else if (key == 'work') {
                      if (_workAddress != null && _workAddress!.isNotEmpty) {
                        rideProvider.setDrop(
                          _workAddress!,
                          lat: _workLat,
                          lng: _workLng,
                        );
                        _showShortcutSnackBar(
                          context,
                          icon: Icons.work_rounded,
                          title: lang.isTamil
                              ? 'இலக்கு: அலுவலகம் - $_workAddress'
                              : 'Drop set to Work: $_workAddress',
                          onEdit: () => _showSetAddressSheet(
                            context,
                            isHome: false,
                            rideProvider: rideProvider,
                          ),
                        );
                      } else {
                        _showSetAddressSheet(
                          context,
                          isHome: false,
                          rideProvider: rideProvider,
                        );
                      }
                    } else if (key == 'junction') {
                      final lat = rideProvider.pickupLat ?? rideProvider.currentLat ?? LocationService.lastLatitude;
                      final lng = rideProvider.pickupLng ?? rideProvider.currentLng ?? LocationService.lastLongitude;
                      final junction = LocationItem.getJunctionForLocation(
                        city: rideProvider.currentCity,
                        userLat: lat,
                        userLng: lng,
                      );
                      final address = '${junction.title}, ${junction.subtitle}';
                      rideProvider.setDrop(
                        address,
                        lat: junction.latitude,
                        lng: junction.longitude,
                      );
                      _showShortcutSnackBar(
                        context,
                        icon: Icons.train_rounded,
                        title: lang.isTamil
                            ? 'இலக்கு: ${junction.title}'
                            : 'Drop set to ${junction.title}',
                      );
                    } else if (key == 'airport') {
                      final lat = rideProvider.pickupLat ?? rideProvider.currentLat ?? LocationService.lastLatitude;
                      final lng = rideProvider.pickupLng ?? rideProvider.currentLng ?? LocationService.lastLongitude;
                      final airport = LocationItem.getAirportForLocation(
                        city: rideProvider.currentCity,
                        userLat: lat,
                        userLng: lng,
                      );
                      final address = '${airport.title}, ${airport.subtitle}';
                      rideProvider.setDrop(
                        address,
                        lat: airport.latitude,
                        lng: airport.longitude,
                      );
                      _showShortcutSnackBar(
                        context,
                        icon: Icons.flight_takeoff_rounded,
                        title: lang.isTamil
                            ? 'இலக்கு: ${airport.title}'
                            : 'Drop set to ${airport.title}',
                      );
                    }
                  },
                  onLongPress: (key == 'home' || key == 'work')
                      ? () => _showSetAddressSheet(
                            context,
                            isHome: key == 'home',
                            rideProvider: rideProvider,
                          )
                      : null,
                  borderRadius: BorderRadius.circular(16),
                  child: Padding(
                    padding: const EdgeInsets.symmetric(vertical: 9, horizontal: 4),
                    child: Column(
                      mainAxisSize: MainAxisSize.min,
                      children: [
                        Stack(
                          clipBehavior: Clip.none,
                          children: [
                            Container(
                              padding: const EdgeInsets.all(8),
                              decoration: BoxDecoration(
                                color: Colors.white,
                                shape: BoxShape.circle,
                                boxShadow: [
                                  BoxShadow(
                                    color: color.withValues(alpha: 0.18),
                                    blurRadius: 4,
                                    offset: const Offset(0, 1),
                                  ),
                                ],
                              ),
                              child: Icon(icon, color: color, size: 21),
                            ),
                            if ((key == 'home' || key == 'work') && isSet)
                              Positioned(
                                right: -2,
                                top: -2,
                                child: Container(
                                  padding: const EdgeInsets.all(2),
                                  decoration: const BoxDecoration(
                                    color: Color(0xFF10B981),
                                    shape: BoxShape.circle,
                                  ),
                                  child: const Icon(
                                    Icons.check,
                                    size: 9,
                                    color: Colors.white,
                                  ),
                                ),
                              ),
                          ],
                        ),
                        const SizedBox(height: 5),
                        Text(
                          label,
                          maxLines: 1,
                          overflow: TextOverflow.ellipsis,
                          style: GoogleFonts.inter(
                            fontSize: 12,
                            fontWeight: FontWeight.w700,
                            color: AppColors.textPrimary,
                          ),
                        ),
                        const SizedBox(height: 1),
                        Text(
                          sub,
                          maxLines: 1,
                          overflow: TextOverflow.ellipsis,
                          style: GoogleFonts.inter(
                            fontSize: 9.5,
                            fontWeight: FontWeight.w600,
                            color: isSet ? color : const Color(0xFF94A3B8),
                          ),
                        ),
                      ],
                    ),
                  ),
                ),
              ),
            ),
          );
        }).toList(),
      ),
    );
  }

  // ---------------------------------------------------------------------------
  // VEHICLE LIST: High Visual Impact & Fully Highlighted Container (Item 2 & 8)
  // ---------------------------------------------------------------------------
  Widget _buildVehicleList(RideProvider rideProvider) {
    final lang = Provider.of<LanguageProvider>(context);
    final vehicles = rideProvider.vehicles;
    final hasBothLocations = rideProvider.pickupLocation.trim().isNotEmpty &&
        rideProvider.dropLocation.trim().isNotEmpty;

    return Container(
      margin: const EdgeInsets.symmetric(horizontal: 16),
      padding: const EdgeInsets.all(16),
      decoration: BoxDecoration(
        gradient: const LinearGradient(
          colors: [
            Color(0xFFFFFBEB), // Soft Warm Amber Tint
            Colors.white,
          ],
          begin: Alignment.topCenter,
          end: Alignment.bottomCenter,
        ),
        borderRadius: BorderRadius.circular(24),
        border: Border.all(
          color: const Color(0xFFF59E0B), // Bold Glowing Amber Border (Item 2)
          width: 2.4,
        ),
        boxShadow: [
          BoxShadow(
            color: const Color(0xFFF59E0B).withValues(alpha: 0.20),
            blurRadius: 18,
            offset: const Offset(0, 4),
          ),
        ],
      ),
      child: Column(
        crossAxisAlignment: CrossAxisAlignment.start,
        children: [
          // Section Header inside the highlighted container
          Row(
            mainAxisAlignment: MainAxisAlignment.spaceBetween,
            children: [
              Expanded(
                child: Column(
                  crossAxisAlignment: CrossAxisAlignment.start,
                  children: [
                    Row(
                      children: [
                        Flexible(
                          child: Text(
                            lang.isTamil ? 'சவாரியைத் தேர்ந்தெடுக்கவும்' : 'Choose Your Ride',
                            maxLines: 1,
                            overflow: TextOverflow.ellipsis,
                            style: GoogleFonts.poppins(
                              fontSize: 17.5,
                              fontWeight: FontWeight.w800,
                              color: AppColors.textPrimary,
                              letterSpacing: 0.2,
                            ),
                          ),
                        ),
                        const SizedBox(width: 6),
                        const Text('🚖', style: TextStyle(fontSize: 16)),
                      ],
                    ),
                    const SizedBox(height: 2),
                    Text(
                      hasBothLocations
                          ? (lang.isTamil
                              ? 'நேரடி கட்டணக் கணக்கீடு • உடனடி பிக்கப்'
                              : 'Route-calculated fares • Instant pickup')
                          : (lang.isTamil
                              ? 'பிக்கப் மற்றும் இலக்கு அமைத்தால் கட்டணம் தெரியும்'
                              : 'Set pickup & drop to view exact fares'),
                      maxLines: 1,
                      overflow: TextOverflow.ellipsis,
                      style: GoogleFonts.inter(
                        fontSize: 11.5,
                        fontWeight: FontWeight.w600,
                        color: hasBothLocations
                            ? const Color(0xFF047857)
                            : const Color(0xFFB45309),
                      ),
                    ),
                  ],
                ),
              ),
              const SizedBox(width: 8),
              Container(
                padding: const EdgeInsets.symmetric(
                  horizontal: 10,
                  vertical: 5,
                ),
                decoration: BoxDecoration(
                  color: const Color(0xFFFEF3C7),
                  borderRadius: BorderRadius.circular(20),
                  border: Border.all(color: const Color(0xFFFDE68A)),
                ),
                child: Row(
                  mainAxisSize: MainAxisSize.min,
                  children: [
                    const Icon(
                      Icons.flash_on_rounded,
                      size: 15,
                      color: Color(0xFFD97706),
                    ),
                    const SizedBox(width: 3),
                    Text(
                      lang.isTamil ? 'உடனே வரும்' : 'Fast Pickup',
                      style: GoogleFonts.inter(
                        fontSize: 11,
                        fontWeight: FontWeight.w700,
                        color: const Color(0xFFB45309),
                      ),
                    ),
                  ],
                ),
              ),
            ],
          ),

          const SizedBox(height: 14),

          // Vehicle List Cards
          ListView.separated(
            shrinkWrap: true,
            physics: const NeverScrollableScrollPhysics(),
            itemCount: vehicles.length,
            separatorBuilder: (context, index) => const SizedBox(height: 10),
            itemBuilder: (context, index) {
              final vehicle = vehicles[index];
              final isSelected =
                  rideProvider.hasSelectedVehicle &&
                  rideProvider.selectedVehicle.id == vehicle.id;
              final fare = rideProvider.calculateFareForVehicle(vehicle.id).toInt();

              final vehicleName =
                  lang.isTamil ? _getTamilVehicleName(vehicle.id) : vehicle.name;

              return Material(
                color: Colors.transparent,
                child: InkWell(
                  onTap: () {
                    rideProvider.selectVehicle(vehicle);
                  },
                  borderRadius: BorderRadius.circular(18),
                  child: AnimatedContainer(
                    duration: const Duration(milliseconds: 200),
                    padding: const EdgeInsets.symmetric(horizontal: 14, vertical: 12),
                    decoration: BoxDecoration(
                      color: isSelected ? const Color(0xFFFFFBEB) : Colors.white,
                      borderRadius: BorderRadius.circular(18),
                      border: Border.all(
                        color: isSelected
                            ? const Color(0xFFDC2626) // Highlight active ride
                            : const Color(0xFFE2E8F0),
                        width: isSelected ? 2.2 : 1,
                      ),
                      boxShadow: [
                        BoxShadow(
                          color: isSelected
                              ? const Color(0xFFDC2626).withValues(alpha: 0.18)
                              : Colors.black.withValues(alpha: 0.03),
                          blurRadius: isSelected ? 10 : 3,
                          offset: const Offset(0, 2),
                        ),
                      ],
                    ),
                    child: Row(
                      children: [
                        // Point 8: Vehicle Image instead of vehicle Icon
                        Container(
                          width: 58,
                          height: 58,
                          padding: const EdgeInsets.all(5),
                          decoration: BoxDecoration(
                            color: isSelected
                                ? const Color(0xFFFEF3C7)
                                : const Color(0xFFF1F5F9),
                            borderRadius: BorderRadius.circular(16),
                            boxShadow: isSelected
                                ? [
                                    BoxShadow(
                                      color: const Color(0xFFF59E0B).withValues(alpha: 0.28),
                                      blurRadius: 6,
                                      offset: const Offset(0, 2),
                                    ),
                                  ]
                                : null,
                          ),
                          child: Center(
                            child: (vehicle.imageAsset != null && vehicle.imageAsset!.isNotEmpty)
                                ? Image.asset(
                                    vehicle.imageAsset!,
                                    width: 48,
                                    height: 48,
                                    fit: BoxFit.contain,
                                    errorBuilder: (_, __, ___) => Icon(
                                      vehicle.icon,
                                      size: 34,
                                      color: isSelected
                                          ? const Color(0xFF1E2022)
                                          : const Color(0xFF1E293B),
                                    ),
                                  )
                                : Icon(
                                    vehicle.icon,
                                    size: 34,
                                    color: isSelected
                                        ? const Color(0xFF1E2022)
                                        : const Color(0xFF1E293B),
                                  ),
                          ),
                        ),

                        const SizedBox(width: 14),

                        // Center Info: Name, Seating, ETA & Tag
                        Expanded(
                          child: Column(
                            crossAxisAlignment: CrossAxisAlignment.start,
                            children: [
                              Row(
                                children: [
                                  Flexible(
                                    child: Text(
                                      vehicleName,
                                      maxLines: 1,
                                      overflow: TextOverflow.ellipsis,
                                      style: GoogleFonts.poppins(
                                        fontSize: 15.5,
                                        fontWeight: isSelected ? FontWeight.w800 : FontWeight.w700,
                                        color: AppColors.textPrimary,
                                      ),
                                    ),
                                  ),
                                  if (vehicle.tag.isNotEmpty) ...[
                                    const SizedBox(width: 6),
                                    Container(
                                      padding: const EdgeInsets.symmetric(horizontal: 7, vertical: 2),
                                      decoration: BoxDecoration(
                                        color: isSelected
                                            ? const Color(0xFFFEF3C7)
                                            : const Color(0xFFF1F5F9),
                                        borderRadius: BorderRadius.circular(6),
                                      ),
                                      child: Text(
                                        vehicle.tag,
                                        style: GoogleFonts.inter(
                                          fontSize: 10,
                                          fontWeight: FontWeight.w700,
                                          color: isSelected
                                              ? const Color(0xFFB45309)
                                              : const Color(0xFF64748B),
                                        ),
                                      ),
                                    ),
                                  ],
                                ],
                              ),
                              const SizedBox(height: 3),
                              Row(
                                children: [
                                  // Seating Capacity
                                  Text(
                                    lang.isTamil
                                        ? vehicle.capacity
                                            .replaceAll('Seats', 'இருக்கைகள்')
                                            .replaceAll('Seat', 'இருக்கை')
                                        : vehicle.capacity,
                                    style: GoogleFonts.inter(
                                      fontSize: 12,
                                      fontWeight: FontWeight.w600,
                                      color: AppColors.textSecondary,
                                    ),
                                  ),
                                  const SizedBox(width: 6),
                                  Container(
                                    width: 3.5,
                                    height: 3.5,
                                    decoration: const BoxDecoration(
                                      color: Color(0xFF94A3B8),
                                      shape: BoxShape.circle,
                                    ),
                                  ),
                                  const SizedBox(width: 6),
                                  // Live ETA
                                  Row(
                                    mainAxisSize: MainAxisSize.min,
                                    children: [
                                      const Icon(
                                        Icons.bolt_rounded,
                                        size: 14,
                                        color: Color(0xFF059669),
                                      ),
                                      Text(
                                        '${vehicle.etaMinutes} ${lang.isTamil ? 'நிமிடம்' : 'mins'}',
                                        style: GoogleFonts.inter(
                                          fontSize: 12,
                                          fontWeight: FontWeight.w700,
                                          color: const Color(0xFF059669),
                                        ),
                                      ),
                                    ],
                                  ),
                                ],
                              ),
                              const SizedBox(height: 2),
                              // Short Description
                              Text(
                                vehicle.description,
                                maxLines: 1,
                                overflow: TextOverflow.ellipsis,
                                style: GoogleFonts.inter(
                                  fontSize: 11.5,
                                  fontWeight: FontWeight.w500,
                                  color: AppColors.textMuted,
                                ),
                              ),
                            ],
                          ),
                        ),

                        const SizedBox(width: 10),

                        // Point 1: Price only shows when both pickup and drop are set!
                        Column(
                          crossAxisAlignment: CrossAxisAlignment.end,
                          children: [
                            if (hasBothLocations)
                              Text(
                                '₹$fare',
                                style: GoogleFonts.poppins(
                                  fontSize: 18,
                                  fontWeight: FontWeight.w900,
                                  color: isSelected
                                      ? const Color(0xFFDC2626)
                                      : const Color(0xFF047857),
                                ),
                              )
                            else
                              Container(
                                padding: const EdgeInsets.symmetric(horizontal: 8, vertical: 3),
                                decoration: BoxDecoration(
                                  color: const Color(0xFFF1F5F9),
                                  borderRadius: BorderRadius.circular(6),
                                ),
                                child: Text(
                                  lang.isTamil ? 'இலக்கு தேர்வு' : 'Set drop',
                                  style: GoogleFonts.inter(
                                    fontSize: 11,
                                    fontWeight: FontWeight.w700,
                                    color: const Color(0xFF94A3B8),
                                  ),
                                ),
                              ),
                            const SizedBox(height: 6),
                            Icon(
                              isSelected
                                  ? Icons.check_circle_rounded
                                  : Icons.radio_button_unchecked_rounded,
                              size: 22,
                              color: isSelected
                                  ? const Color(0xFFDC2626)
                                  : const Color(0xFFCBD5E1),
                            ),
                          ],
                        ),
                      ],
                    ),
                  ),
                ),
              );
            },
          ),
        ],
      ),
    );
  }

  // ---------------------------------------------------------------------------
  // DEDICATED CAR RENTALS CARD: Separate Outstation / Day Rental Option
  // ---------------------------------------------------------------------------
  Widget _buildDedicatedRentalCard(
    BuildContext context,
    RideProvider rideProvider,
  ) {
    final lang = Provider.of<LanguageProvider>(context);

    return Padding(
      padding: const EdgeInsets.symmetric(horizontal: 16),
      child: Material(
        color: Colors.transparent,
        child: InkWell(
          onTap: () => _showCarRentalSheet(context, rideProvider),
          borderRadius: BorderRadius.circular(22),
          child: Container(
            padding: const EdgeInsets.all(18),
            decoration: BoxDecoration(
              gradient: const LinearGradient(
                colors: [Color(0xFF0F172A), Color(0xFF1E293B)],
                begin: Alignment.topLeft,
                end: Alignment.bottomRight,
              ),
              borderRadius: BorderRadius.circular(22),
              border: Border.all(
                color: const Color(0xFFF59E0B).withValues(alpha: 0.5),
                width: 1.5,
              ),
              boxShadow: [
                BoxShadow(
                  color: const Color(0xFF0F172A).withValues(alpha: 0.18),
                  blurRadius: 12,
                  offset: const Offset(0, 5),
                ),
              ],
            ),
            child: Column(
              crossAxisAlignment: CrossAxisAlignment.start,
              children: [
                // Top Tag + Price from
                Row(
                  mainAxisAlignment: MainAxisAlignment.spaceBetween,
                  children: [
                    Flexible(
                      child: Container(
                        padding: const EdgeInsets.symmetric(horizontal: 10, vertical: 4),
                        decoration: BoxDecoration(
                          color: const Color(0xFFFEF3C7),
                          borderRadius: BorderRadius.circular(8),
                        ),
                        child: Row(
                          mainAxisSize: MainAxisSize.min,
                          children: [
                            const Icon(
                              Icons.stars_rounded,
                              size: 14,
                              color: Color(0xFFB45309),
                            ),
                            const SizedBox(width: 4),
                            Flexible(
                              child: Text(
                                lang.isTamil
                                    ? 'தனித்துவ சேவை • கார் வாடகை'
                                    : 'EXCLUSIVE • CHAUFFEURED CAR RENTAL',
                                maxLines: 1,
                                overflow: TextOverflow.ellipsis,
                                style: GoogleFonts.inter(
                                  fontSize: 10.5,
                                  fontWeight: FontWeight.w800,
                                  color: const Color(0xFFB45309),
                                  letterSpacing: 0.3,
                                ),
                              ),
                            ),
                          ],
                        ),
                      ),
                    ),
                    const SizedBox(width: 8),
                    Container(
                      padding: const EdgeInsets.symmetric(horizontal: 8, vertical: 3),
                      decoration: BoxDecoration(
                        color: Colors.white.withValues(alpha: 0.12),
                        borderRadius: BorderRadius.circular(12),
                      ),
                      child: Text(
                        lang.isTamil ? 'நாள் ₹1,200 முதல்' : 'From ₹1,200/day',
                        style: GoogleFonts.inter(
                          fontSize: 11,
                          fontWeight: FontWeight.w700,
                          color: const Color(0xFFFBBF24),
                        ),
                      ),
                    ),
                  ],
                ),
                const SizedBox(height: 12),

                // Center info: Icon + Title & Subtitle
                Row(
                  children: [
                    Container(
                      width: 52,
                      height: 52,
                      decoration: BoxDecoration(
                        gradient: const LinearGradient(
                          colors: [Color(0xFFF59E0B), Color(0xFFD97706)],
                          begin: Alignment.topLeft,
                          end: Alignment.bottomRight,
                        ),
                        borderRadius: BorderRadius.circular(16),
                        boxShadow: [
                          BoxShadow(
                            color: const Color(0xFFF59E0B).withValues(alpha: 0.3),
                            blurRadius: 8,
                            offset: const Offset(0, 3),
                          ),
                        ],
                      ),
                      child: const Icon(
                        Icons.car_rental_rounded,
                        color: Colors.white,
                        size: 30,
                      ),
                    ),
                    const SizedBox(width: 14),
                    Expanded(
                      child: Column(
                        crossAxisAlignment: CrossAxisAlignment.start,
                        children: [
                          Text(
                            lang.isTamil ? 'நம்ம கார் வாடகை' : 'Namma Car Rentals',
                            style: GoogleFonts.poppins(
                              fontSize: 17,
                              fontWeight: FontWeight.w800,
                              color: Colors.white,
                            ),
                          ),
                          const SizedBox(height: 2),
                          Text(
                            lang.isTamil
                                ? 'செடான், SUV, இன்னோவா • சொந்த ஓட்டுநருடன்'
                                : 'Hatchback, Sedan & SUV • Private Chauffeur',
                            style: GoogleFonts.inter(
                              fontSize: 12,
                              fontWeight: FontWeight.w500,
                              color: const Color(0xFF94A3B8),
                            ),
                          ),
                        ],
                      ),
                    ),
                  ],
                ),
                const SizedBox(height: 14),

                // Bottom feature chips & Rent button
                Row(
                  children: [
                    Expanded(
                      child: Wrap(
                        spacing: 6,
                        runSpacing: 4,
                        children: [
                          _buildRentalFeatureChip(
                            Icons.ac_unit_rounded,
                            lang.isTamil ? '100% ஏசி' : '100% AC',
                          ),
                          _buildRentalFeatureChip(
                            Icons.route_rounded,
                            lang.isTamil ? 'பல நிறுத்தங்கள்' : 'Multi-stop',
                          ),
                          _buildRentalFeatureChip(
                            Icons.verified_user_rounded,
                            lang.isTamil ? 'ஜீரோ சர்ஜ்' : 'Zero Surge',
                          ),
                        ],
                      ),
                    ),
                    const SizedBox(width: 8),
                    Container(
                      padding: const EdgeInsets.symmetric(horizontal: 14, vertical: 8),
                      decoration: BoxDecoration(
                        gradient: const LinearGradient(
                          colors: [Color(0xFFDC2626), Color(0xFFB91C1C)],
                        ),
                        borderRadius: BorderRadius.circular(20),
                        boxShadow: [
                          BoxShadow(
                            color: const Color(0xFFDC2626).withValues(alpha: 0.35),
                            blurRadius: 6,
                            offset: const Offset(0, 2),
                          ),
                        ],
                      ),
                      child: Row(
                        mainAxisSize: MainAxisSize.min,
                        children: [
                          Text(
                            lang.isTamil ? 'வாடகைக்கு எடு' : 'Rent Now',
                            style: GoogleFonts.inter(
                              fontSize: 12,
                              fontWeight: FontWeight.w800,
                              color: Colors.white,
                            ),
                          ),
                          const SizedBox(width: 4),
                          const Icon(
                            Icons.arrow_forward_rounded,
                            size: 14,
                            color: Colors.white,
                          ),
                        ],
                      ),
                    ),
                  ],
                ),
              ],
            ),
          ),
        ),
      ),
    );
  }

  Widget _buildRentalFeatureChip(IconData icon, String label) {
    return Container(
      padding: const EdgeInsets.symmetric(horizontal: 7, vertical: 3),
      decoration: BoxDecoration(
        color: Colors.white.withValues(alpha: 0.08),
        borderRadius: BorderRadius.circular(6),
      ),
      child: Row(
        mainAxisSize: MainAxisSize.min,
        children: [
          Icon(icon, size: 11, color: const Color(0xFFFBBF24)),
          const SizedBox(width: 4),
          Text(
            label,
            style: GoogleFonts.inter(
              fontSize: 10.5,
              fontWeight: FontWeight.w600,
              color: const Color(0xFFE2E8F0),
            ),
          ),
        ],
      ),
    );
  }

  // ---------------------------------------------------------------------------
  // PROMOTIONS & OFFERS CAROUSEL: Dynamic Admin Banners (Point 1)
  // ---------------------------------------------------------------------------
  Widget _buildPromoBanners(BuildContext context) {
    final lang = Provider.of<LanguageProvider>(context);
    final hasAdminBanners = _adminBanners.isNotEmpty;
    final totalCount = hasAdminBanners ? _adminBanners.length : PromoBanner.dummyPromos.length;

    return Column(
      crossAxisAlignment: CrossAxisAlignment.start,
      children: [
        Padding(
          padding: const EdgeInsets.symmetric(horizontal: 16),
          child: Row(
            mainAxisAlignment: MainAxisAlignment.spaceBetween,
            children: [
              Row(
                children: [
                  Container(
                    padding: const EdgeInsets.all(5),
                    decoration: BoxDecoration(
                      color: const Color(0xFFFEE2E2),
                      borderRadius: BorderRadius.circular(8),
                    ),
                    child: const Icon(
                      Icons.campaign_rounded,
                      size: 16,
                      color: Color(0xFFDC2626),
                    ),
                  ),
                  const SizedBox(width: 8),
                  Text(
                    lang.isTamil ? 'விளம்பரங்கள்' : 'Promotions',
                    style: GoogleFonts.poppins(
                      fontSize: 16.5,
                      fontWeight: FontWeight.w800,
                      color: AppColors.textPrimary,
                    ),
                  ),
                ],
              ),
            ],
          ),
        ),

        const SizedBox(height: 12),

        SizedBox(
          height: 182,
          child: PageView.builder(
            controller: _promoPageController,
            physics: const BouncingScrollPhysics(),
            onPageChanged: (pageIndex) {
              setState(() {
                _currentPromoPage = pageIndex;
              });
            },
            // Continuous forward infinite loop in a line!
            itemBuilder: (context, index) {
              // 1. Dynamic Admin Uploaded Banner
              if (hasAdminBanners) {
                final banner = _adminBanners[index % _adminBanners.length];
                final name = banner['name']?.toString() ?? '';
                final rawImg = banner['image_url']?.toString() ?? banner['image']?.toString() ?? '';
                final imgUrl = _resolveBannerImageUrl(rawImg);
                final link = banner['link']?.toString() ?? '';

                return GestureDetector(
                  onTap: () {
                    if (link.trim().isNotEmpty) {
                      _openBannerLink(link);
                    }
                  },
                  child: Padding(
                    padding: const EdgeInsets.symmetric(horizontal: 6),
                    child: Column(
                      crossAxisAlignment: CrossAxisAlignment.start,
                      children: [
                        // Uploaded Image ONLY (No text overlay covering it)
                        Expanded(
                          child: Container(
                            width: double.infinity,
                            decoration: BoxDecoration(
                              borderRadius: BorderRadius.circular(18),
                              boxShadow: [
                                BoxShadow(
                                  color: Colors.black.withValues(alpha: 0.08),
                                  blurRadius: 10,
                                  offset: const Offset(0, 3),
                                ),
                              ],
                            ),
                            child: ClipRRect(
                              borderRadius: BorderRadius.circular(18),
                              child: Stack(
                                fit: StackFit.expand,
                                children: [
                                  imgUrl.isNotEmpty
                                      ? Image.network(
                                          imgUrl,
                                          width: double.infinity,
                                          height: double.infinity,
                                          fit: BoxFit.cover,
                                          headers: const {'ngrok-skip-browser-warning': 'true'},
                                          errorBuilder: (_, __, ___) => Container(
                                            decoration: const BoxDecoration(
                                              gradient: LinearGradient(
                                                colors: [Color(0xFFDC2626), Color(0xFFF59E0B)],
                                                begin: Alignment.topLeft,
                                                end: Alignment.bottomRight,
                                              ),
                                            ),
                                            child: Center(
                                              child: Text(
                                                name,
                                                style: GoogleFonts.poppins(
                                                  color: Colors.white,
                                                  fontSize: 16,
                                                  fontWeight: FontWeight.w800,
                                                ),
                                              ),
                                            ),
                                          ),
                                        )
                                      : Container(
                                          decoration: const BoxDecoration(
                                            gradient: LinearGradient(
                                              colors: [Color(0xFFDC2626), Color(0xFFF59E0B)],
                                              begin: Alignment.topLeft,
                                              end: Alignment.bottomRight,
                                            ),
                                          ),
                                        ),

                                  // Small click indicator badge if link is present
                                  if (link.trim().isNotEmpty)
                                    Positioned(
                                      bottom: 8,
                                      right: 8,
                                      child: Container(
                                        padding: const EdgeInsets.symmetric(horizontal: 7, vertical: 3.5),
                                        decoration: BoxDecoration(
                                          color: Colors.black.withValues(alpha: 0.65),
                                          borderRadius: BorderRadius.circular(10),
                                        ),
                                        child: const Row(
                                          mainAxisSize: MainAxisSize.min,
                                          children: [
                                            Text(
                                              'Open',
                                              style: TextStyle(
                                                color: Colors.white,
                                                fontSize: 10,
                                                fontWeight: FontWeight.w700,
                                              ),
                                            ),
                                            SizedBox(width: 3),
                                            Icon(
                                              Icons.open_in_new_rounded,
                                              color: Colors.white,
                                              size: 11,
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

                        if (name.isNotEmpty) ...[
                          const SizedBox(height: 7),
                          // Banner Name Below the Image ("athu oda name killa athu oda name varanum")
                          Padding(
                            padding: const EdgeInsets.symmetric(horizontal: 4),
                            child: Row(
                              children: [
                                Expanded(
                                  child: Text(
                                    name,
                                    maxLines: 1,
                                    overflow: TextOverflow.ellipsis,
                                    style: GoogleFonts.poppins(
                                      fontSize: 13.5,
                                      fontWeight: FontWeight.w700,
                                      color: AppColors.textPrimary,
                                    ),
                                  ),
                                ),
                                if (link.trim().isNotEmpty)
                                  const Padding(
                                    padding: EdgeInsets.only(left: 4),
                                    child: Icon(
                                      Icons.arrow_forward_ios_rounded,
                                      size: 11,
                                      color: AppColors.textSecondary,
                                    ),
                                  ),
                              ],
                            ),
                          ),
                        ],
                      ],
                    ),
                  ),
                );
              }

              // 2. Default Static Promos Fallback
              final promos = PromoBanner.dummyPromos;
              final promo = promos[index % promos.length];
              final title = AppTranslations.getPromoTitle(
                promo.id,
                lang.isTamil,
                promo.title,
              );
              final description = AppTranslations.getPromoDescription(
                promo.id,
                lang.isTamil,
                promo.description,
              );

              return Padding(
                padding: const EdgeInsets.symmetric(horizontal: 6),
                child: Column(
                  crossAxisAlignment: CrossAxisAlignment.start,
                  children: [
                    Expanded(
                      child: Container(
                        padding: const EdgeInsets.all(16),
                        decoration: BoxDecoration(
                          gradient: LinearGradient(
                            colors: [promo.primaryColor, const Color(0xFFFF9800)],
                            begin: Alignment.topLeft,
                            end: Alignment.bottomRight,
                          ),
                          borderRadius: BorderRadius.circular(20),
                          boxShadow: [
                            BoxShadow(
                              color: promo.primaryColor.withValues(alpha: 0.25),
                              blurRadius: 10,
                              offset: const Offset(0, 4),
                            ),
                          ],
                        ),
                        child: Row(
                          children: [
                            Expanded(
                              child: Text(
                                description,
                                maxLines: 2,
                                overflow: TextOverflow.ellipsis,
                                style: GoogleFonts.inter(
                                  fontSize: 12,
                                  fontWeight: FontWeight.w600,
                                  color: Colors.white,
                                ),
                              ),
                            ),
                            const SizedBox(width: 8),
                            Container(
                              padding: const EdgeInsets.all(10),
                              decoration: const BoxDecoration(
                                color: Colors.white,
                                shape: BoxShape.circle,
                              ),
                              child: Icon(
                                promo.icon,
                                size: 26,
                                color: const Color(0xFFDC2626),
                              ),
                            ),
                          ],
                        ),
                      ),
                    ),
                    const SizedBox(height: 7),
                    Padding(
                      padding: const EdgeInsets.symmetric(horizontal: 4),
                      child: Text(
                        title,
                        maxLines: 1,
                        overflow: TextOverflow.ellipsis,
                        style: GoogleFonts.poppins(
                          fontSize: 13.5,
                          fontWeight: FontWeight.w700,
                          color: AppColors.textPrimary,
                        ),
                      ),
                    ),
                  ],
                ),
              );
            },
          ),
        ),

        const SizedBox(height: 8),

        // Indicator Dots (Loops with current page index)
        if (totalCount > 1)
          Row(
            mainAxisAlignment: MainAxisAlignment.center,
            children: List.generate(totalCount, (dotIndex) {
              final isSelected = (_currentPromoPage % totalCount) == dotIndex;
              return AnimatedContainer(
                duration: const Duration(milliseconds: 250),
                margin: const EdgeInsets.symmetric(horizontal: 3),
                width: isSelected ? 18 : 6,
                height: 6,
                decoration: BoxDecoration(
                  color: isSelected
                      ? const Color(0xFFDC2626)
                      : const Color(0xFFCBD5E1),
                  borderRadius: BorderRadius.circular(3),
                ),
              );
            }),
          ),
      ],
    );
  }

  // ---------------------------------------------------------------------------
  // POPULAR HUBS: 1-Tap Pick for City Hubs (Stations, Bus Stands, Malls)
  // ---------------------------------------------------------------------------
  Widget _buildSavedPlaces(BuildContext context, RideProvider rideProvider) {
    final lang = Provider.of<LanguageProvider>(context);

    final effectiveCity = (rideProvider.pickupLat != null &&
            rideProvider.pickupLng != null)
        ? LocationItem.getCityNameFromCoordinates(
            rideProvider.pickupLat!,
            rideProvider.pickupLng!,
            fallbackCity: rideProvider.currentCity,
          )
        : ((rideProvider.currentLat != null && rideProvider.currentLng != null)
            ? LocationItem.getCityNameFromCoordinates(
                rideProvider.currentLat!,
                rideProvider.currentLng!,
                fallbackCity: rideProvider.currentCity,
              )
            : LocationService.cleanCityName(rideProvider.currentCity));

    final locations = LocationItem.getPopularHubsForCity(
      effectiveCity,
      userLat: rideProvider.pickupLat ?? rideProvider.currentLat,
      userLng: rideProvider.pickupLng ?? rideProvider.currentLng,
    ).take(4).toList();

    return Padding(
      padding: const EdgeInsets.symmetric(horizontal: 16),
      child: Column(
        crossAxisAlignment: CrossAxisAlignment.start,
        children: [
          Row(
            mainAxisAlignment: MainAxisAlignment.spaceBetween,
            children: [
              Expanded(
                child: Text(
                  '${lang.tr('popularHubsIn')} ${lang.trLocation(effectiveCity)}',
                  maxLines: 1,
                  overflow: TextOverflow.ellipsis,
                  style: GoogleFonts.poppins(
                    fontSize: 16,
                    fontWeight: FontWeight.w800,
                    color: AppColors.textPrimary,
                  ),
                ),
              ),
              const SizedBox(width: 8),
              Text(
                lang.isTamil ? '1-தட்டல் பதிவு' : '1-Tap Select',
                style: GoogleFonts.inter(
                  fontSize: 11,
                  fontWeight: FontWeight.w700,
                  color: const Color(0xFF2563EB),
                ),
              ),
            ],
          ),
          const SizedBox(height: 10),
          Container(
            decoration: BoxDecoration(
              color: Colors.white,
              borderRadius: BorderRadius.circular(20),
              boxShadow: [
                BoxShadow(
                  color: Colors.black.withValues(alpha: 0.03),
                  blurRadius: 10,
                  offset: const Offset(0, 3),
                ),
              ],
            ),
            child: Material(
              color: Colors.transparent,
              borderRadius: BorderRadius.circular(20),
              clipBehavior: Clip.antiAlias,
              child: ListView.separated(
                shrinkWrap: true,
                physics: const NeverScrollableScrollPhysics(),
                itemCount: locations.length,
                separatorBuilder: (_, _) => const Divider(
                  color: Color(0xFFF1F5F9),
                  height: 1,
                ),
                itemBuilder: (context, index) {
                  final loc = locations[index];
                  return ListTile(
                    contentPadding: const EdgeInsets.symmetric(horizontal: 14, vertical: 2),
                    leading: Container(
                      padding: const EdgeInsets.all(9),
                      decoration: BoxDecoration(
                        color: const Color(0xFFF8FAFC),
                        borderRadius: BorderRadius.circular(12),
                      ),
                      child: Icon(
                        loc.icon,
                        color: const Color(0xFFDC2626),
                        size: 22,
                      ),
                    ),
                    title: Text(
                      lang.trLocation(loc.title),
                      style: GoogleFonts.poppins(
                        fontSize: 14,
                        fontWeight: FontWeight.w700,
                        color: AppColors.textPrimary,
                      ),
                    ),
                    subtitle: Text(
                      lang.trLocation(loc.subtitle),
                      maxLines: 1,
                      overflow: TextOverflow.ellipsis,
                      style: GoogleFonts.inter(
                        fontSize: 11.5,
                        fontWeight: FontWeight.w500,
                        color: AppColors.textSecondary,
                      ),
                    ),
                    trailing: Container(
                      padding: const EdgeInsets.symmetric(horizontal: 8, vertical: 4),
                      decoration: BoxDecoration(
                        color: const Color(0xFFF1F5F9),
                        borderRadius: BorderRadius.circular(8),
                      ),
                      child: Text(
                        loc.distance,
                        style: GoogleFonts.inter(
                          fontSize: 11,
                          fontWeight: FontWeight.w700,
                          color: const Color(0xFF047857),
                        ),
                      ),
                    ),
                    onTap: () {
                      final subtitle = loc.subtitle.trim();
                      final address = subtitle.isEmpty || subtitle == loc.title
                          ? loc.title
                          : '${loc.title}, $subtitle';
                      rideProvider.setDrop(
                        address,
                        lat: loc.latitude,
                        lng: loc.longitude,
                      );
                    },
                  );
                },
              ),
            ),
          ),
        ],
      ),
    );
  }

  // ---------------------------------------------------------------------------
  // SMART FLOATING BOOKING BAR: Prominent for All Ages (18-50)
  // ---------------------------------------------------------------------------
  Widget _buildBottomBookingBar(
    BuildContext context,
    RideProvider rideProvider,
  ) {
    // Point 3: Booking button MUST ONLY SHOW after a ride is chosen and drop location is set!
    if (!rideProvider.hasSelectedVehicle || rideProvider.dropLocation.trim().isEmpty) {
      return const SizedBox.shrink();
    }

    final lang = Provider.of<LanguageProvider>(context);
    final vehicle = rideProvider.selectedVehicle;
    final fare = rideProvider.selectedVehicleFare.toInt();
    final hasDrop = rideProvider.dropLocation.trim().isNotEmpty;
    final screenWidth = MediaQuery.of(context).size.width;

    return Center(
      child: ConstrainedBox(
        constraints: BoxConstraints(
          maxWidth: (screenWidth - 28).clamp(260.0, 440.0),
        ),
        child: Container(
          height: 60,
          decoration: BoxDecoration(
            gradient: const LinearGradient(
              colors: [Color(0xFFDC2626), Color(0xFFB91C1C)],
              begin: Alignment.topLeft,
              end: Alignment.bottomRight,
            ),
            borderRadius: BorderRadius.circular(30),
            boxShadow: [
              BoxShadow(
                color: const Color(0xFFDC2626).withValues(alpha: 0.40),
                blurRadius: 18,
                offset: const Offset(0, 6),
              ),
            ],
          ),
          child: Material(
            color: Colors.transparent,
            child: InkWell(
              borderRadius: BorderRadius.circular(30),
              onTap: () async {
                // If drop location is missing, directly open the destination search!
                if (!hasDrop) {
                  _showLocationSearchSheet(context, rideProvider);
                  return;
                }

                if (!_validateVehicleSelection(context, rideProvider)) return;

                final authProvider = Provider.of<AuthProvider>(context, listen: false);
                final String rideOtp = '${math.Random().nextInt(8999) + 1000}';
                rideProvider.setRideOtp(rideOtp);

                // Start booking directly (Driver enters OTP upon pickup arrival)
                final res = await rideProvider.startBooking(
                  userName: authProvider.displayName,
                  userPhone: authProvider.displayPhone,
                );

                if (!context.mounted) return;

                if (res['status'] != true && (rideProvider.activeBookingId == null || rideProvider.activeBookingId!.isEmpty)) {
                  final errorMsg = res['message'] ??
                      (lang.isTamil
                          ? 'சர்வரில் இணைக்க முடியவில்லை. இணையத்தை சரிபார்க்கவும்.'
                          : 'Unable to connect to server. Please check connection.');
                  ScaffoldMessenger.of(context).showSnackBar(
                    SnackBar(
                      content: Text(errorMsg.toString()),
                      backgroundColor: const Color(0xFFDC2626),
                      duration: const Duration(seconds: 4),
                    ),
                  );
                  return;
                }

                Navigator.push(
                  context,
                  MaterialPageRoute(
                    builder: (context) => const RideTrackingScreen(),
                  ),
                );
              },
              child: Padding(
                padding: const EdgeInsets.symmetric(horizontal: 20),
                child: Row(
                  mainAxisAlignment: MainAxisAlignment.spaceBetween,
                  children: [
                    // Left: Ride details or Action prompt
                    Expanded(
                      child: Column(
                        mainAxisAlignment: MainAxisAlignment.center,
                        crossAxisAlignment: CrossAxisAlignment.start,
                        children: [
                          Text(
                            !hasDrop
                                ? (lang.isTamil
                                    ? 'எங்கு செல்ல வேண்டும்?'
                                    : 'Where do you want to go?')
                                : (!rideProvider.hasSelectedVehicle
                                    ? (lang.isTamil
                                        ? 'வாகனத்தைத் தேர்ந்தெடுக்கவும்'
                                        : 'Select Your Ride')
                                    : (lang.isTamil
                                        ? '${_getTamilVehicleName(vehicle.id)} பதிவு செய் • ₹$fare'
                                        : 'Book ${vehicle.name} • ₹$fare')),
                            maxLines: 1,
                            overflow: TextOverflow.ellipsis,
                            style: GoogleFonts.poppins(
                              fontSize: 15,
                              fontWeight: FontWeight.w800,
                              color: Colors.white,
                              letterSpacing: 0.2,
                            ),
                          ),
                          Text(
                            !hasDrop
                                ? (lang.isTamil
                                    ? 'இடத்தைத் தட்டவும் ➔'
                                    : 'Tap to enter destination ➔')
                                : (!rideProvider.hasSelectedVehicle
                                    ? (lang.isTamil
                                        ? 'சவாரி செய்ய மேலே ஒரு வாகனத்தைத் தொடவும் ➔'
                                        : 'Choose a vehicle above to book ➔')
                                    : (lang.isTamil
                                        ? 'உடனடி உறுதி • 1-தட்டல் பதிவு ➔'
                                        : 'Instant Confirm • 1-Tap Book ➔')),
                            maxLines: 1,
                            overflow: TextOverflow.ellipsis,
                            style: GoogleFonts.inter(
                              fontSize: 11.5,
                              fontWeight: FontWeight.w600,
                              color: Colors.white.withValues(alpha: 0.85),
                            ),
                          ),
                        ],
                      ),
                    ),

                    // Right: Action Circle Button
                    Container(
                      width: 36,
                      height: 36,
                      decoration: const BoxDecoration(
                        color: Colors.white,
                        shape: BoxShape.circle,
                      ),
                      child: const Icon(
                        Icons.arrow_forward_rounded,
                        color: Color(0xFFDC2626),
                        size: 20,
                      ),
                    ),
                  ],
                ),
              ),
            ),
          ),
        ),
      ),
    );
  }

  // ---------------------------------------------------------------------------
  // VEHICLE SELECTION VALIDATION
  // ---------------------------------------------------------------------------

  bool _validateVehicleSelection(
    BuildContext context,
    RideProvider rideProvider,
  ) {
    if (rideProvider.hasSelectedVehicle) return true;
    final lang = Provider.of<LanguageProvider>(context, listen: false);

    showDialog<void>(
      context: context,
      builder: (dialogContext) => AlertDialog(
        shape: RoundedRectangleBorder(borderRadius: BorderRadius.circular(18)),
        icon: const Icon(
          Icons.directions_car_rounded,
          color: Color(0xFFDC2626),
          size: 42,
        ),
        title: Text(
          lang.tr('selectVehicle'),
          textAlign: TextAlign.center,
          style: GoogleFonts.inter(fontWeight: FontWeight.w700),
        ),
        content: Text(
          lang.tr('selectVehiclePrompt'),
          textAlign: TextAlign.center,
          style: GoogleFonts.inter(fontSize: 14),
        ),
        actions: [
          SizedBox(
            width: double.infinity,
            child: ElevatedButton(
              onPressed: () => Navigator.pop(dialogContext),
              style: ElevatedButton.styleFrom(
                backgroundColor: const Color(0xFFDC2626),
                foregroundColor: Colors.white,
                shape: RoundedRectangleBorder(
                  borderRadius: BorderRadius.circular(12),
                ),
              ),
              child: Text(lang.tr('ok')),
            ),
          ),
        ],
      ),
    );
    return false;
  }

  Widget _buildRentalSheetBadge(IconData icon, String label) {
    return Expanded(
      child: Container(
        padding: const EdgeInsets.symmetric(vertical: 8, horizontal: 4),
        decoration: BoxDecoration(
          color: const Color(0xFFF1F5F9),
          borderRadius: BorderRadius.circular(10),
        ),
        child: Column(
          children: [
            Icon(icon, size: 16, color: const Color(0xFF475569)),
            const SizedBox(height: 3),
            Text(
              label,
              style: GoogleFonts.inter(
                fontSize: 10,
                fontWeight: FontWeight.w600,
                color: const Color(0xFF334155),
              ),
              textAlign: TextAlign.center,
              maxLines: 1,
              overflow: TextOverflow.ellipsis,
            ),
          ],
        ),
      ),
    );
  }

  void _showCarRentalSheet(BuildContext context, RideProvider rideProvider) {
    final lang = Provider.of<LanguageProvider>(context, listen: false);
    final rentalOptions = RentalCarOption.options.map((opt) {
      if (rideProvider.dbRentalDailyPrices.containsKey(opt.id)) {
        return opt.copyWith(dailyPrice: rideProvider.dbRentalDailyPrices[opt.id]);
      }
      return opt;
    }).toList();

    // Default to Prime Sedan (index 1) or first car
    RentalCarOption selectedCar = rentalOptions.length > 1
        ? rentalOptions[1]
        : rentalOptions.first;
    int days = rideProvider.rentalDays > 0 ? rideProvider.rentalDays : 1;

    final pickupController = TextEditingController(
      text: rideProvider.pickupLocation.trim().isNotEmpty
          ? rideProvider.pickupLocation.trim()
          : (lang.isTamil ? 'என் தற்போதைய இடம்' : 'Current Location'),
    );

    showModalBottomSheet(
      context: context,
      isScrollControlled: true,
      backgroundColor: Colors.transparent,
      builder: (sheetContext) {
        return StatefulBuilder(
          builder: (context, setSheetState) {
            final totalFare = selectedCar.dailyPrice * days;
            final carName = lang.isTamil ? selectedCar.nameTa : selectedCar.name;

            return Container(
              constraints: BoxConstraints(
                maxHeight: MediaQuery.of(context).size.height * 0.90,
              ),
              decoration: const BoxDecoration(
                color: Colors.white,
                borderRadius: BorderRadius.vertical(top: Radius.circular(32)),
                boxShadow: [
                  BoxShadow(
                    color: Colors.black26,
                    blurRadius: 28,
                    offset: Offset(0, -6),
                  ),
                ],
              ),
              child: Column(
                mainAxisSize: MainAxisSize.min,
                children: [
                  // Top Drag Handle & Title Bar (Fixed)
                  Padding(
                    padding: const EdgeInsets.fromLTRB(20, 12, 16, 12),
                    child: Column(
                      children: [
                        Center(
                          child: Container(
                            width: 44,
                            height: 4.5,
                            margin: const EdgeInsets.only(bottom: 12),
                            decoration: BoxDecoration(
                              color: const Color(0xFFCBD5E1),
                              borderRadius: BorderRadius.circular(3),
                            ),
                          ),
                        ),
                        Row(
                          children: [
                            Container(
                              width: 46,
                              height: 46,
                              decoration: BoxDecoration(
                                gradient: const LinearGradient(
                                  colors: [Color(0xFFDC2626), Color(0xFFB91C1C)],
                                  begin: Alignment.topLeft,
                                  end: Alignment.bottomRight,
                                ),
                                borderRadius: BorderRadius.circular(14),
                              ),
                              child: const Icon(
                                Icons.car_rental_rounded,
                                color: Colors.white,
                                size: 26,
                              ),
                            ),
                            const SizedBox(width: 12),
                            Expanded(
                              child: Column(
                                crossAxisAlignment: CrossAxisAlignment.start,
                                children: [
                                  Text(
                                    lang.isTamil ? 'நம்ம கார் வாடகை' : 'Namma Car Rental',
                                    style: GoogleFonts.poppins(
                                      fontSize: 18,
                                      fontWeight: FontWeight.w800,
                                      color: AppColors.textPrimary,
                                    ),
                                  ),
                                  Text(
                                    lang.isTamil
                                        ? 'சொந்த ஓட்டுநர் • பல நிறுத்தங்கள் • ஏசி கார்கள்'
                                        : 'Dedicated Chauffeur • Multi-Stop • AC Cars',
                                    style: GoogleFonts.inter(
                                      fontSize: 11.5,
                                      fontWeight: FontWeight.w500,
                                      color: AppColors.textMuted,
                                    ),
                                  ),
                                ],
                              ),
                            ),
                            Material(
                              color: const Color(0xFFF1F5F9),
                              shape: const CircleBorder(),
                              child: InkWell(
                                customBorder: const CircleBorder(),
                                onTap: () => Navigator.pop(sheetContext),
                                child: const Padding(
                                  padding: EdgeInsets.all(7),
                                  child: Icon(
                                    Icons.close_rounded,
                                    size: 20,
                                    color: Color(0xFF64748B),
                                  ),
                                ),
                              ),
                            ),
                          ],
                        ),
                      ],
                    ),
                  ),
                  const Divider(height: 1, thickness: 1, color: Color(0xFFF1F5F9)),

                  // Scrollable Body
                  Flexible(
                    child: SingleChildScrollView(
                      padding: const EdgeInsets.fromLTRB(20, 14, 20, 20),
                      child: Column(
                        crossAxisAlignment: CrossAxisAlignment.start,
                        children: [
                          // Section 1: Choose Car
                          Row(
                            mainAxisAlignment: MainAxisAlignment.spaceBetween,
                            children: [
                              Text(
                                lang.isTamil ? '1. காரைத் தேர்ந்தெடுக்கவும்' : '1. Select Your Car',
                                style: GoogleFonts.poppins(
                                  fontSize: 15,
                                  fontWeight: FontWeight.w700,
                                  color: AppColors.textPrimary,
                                ),
                              ),
                              Text(
                                '${rentalOptions.length} ${lang.isTamil ? 'வகைகள்' : 'options'}',
                                style: GoogleFonts.inter(
                                  fontSize: 11.5,
                                  fontWeight: FontWeight.w600,
                                  color: const Color(0xFF64748B),
                                ),
                              ),
                            ],
                          ),
                          const SizedBox(height: 10),

                          // Car Selection Options
                          ...rentalOptions.map((car) {
                            final isCarSelected = selectedCar.id == car.id;
                            final displayName = lang.isTamil ? car.nameTa : car.name;
                            final displayCategory = lang.isTamil ? car.categoryTa : car.category;

                            return Container(
                              margin: const EdgeInsets.only(bottom: 10),
                              child: Material(
                                color: Colors.transparent,
                                child: InkWell(
                                  onTap: () {
                                    setSheetState(() {
                                      selectedCar = car;
                                    });
                                  },
                                  borderRadius: BorderRadius.circular(16),
                                  child: AnimatedContainer(
                                    duration: const Duration(milliseconds: 200),
                                    padding: const EdgeInsets.symmetric(horizontal: 14, vertical: 12),
                                    decoration: BoxDecoration(
                                      color: isCarSelected
                                          ? const Color(0xFFFFFBEB)
                                          : const Color(0xFFF8FAFC),
                                      borderRadius: BorderRadius.circular(16),
                                      border: Border.all(
                                        color: isCarSelected
                                            ? const Color(0xFFF59E0B)
                                            : const Color(0xFFE2E8F0),
                                        width: isCarSelected ? 2 : 1,
                                      ),
                                    ),
                                    child: Row(
                                      children: [
                                        // Car Icon
                                        Container(
                                          width: 48,
                                          height: 48,
                                          decoration: BoxDecoration(
                                            color: isCarSelected
                                                ? const Color(0xFFFFD54F)
                                                : Colors.white,
                                            borderRadius: BorderRadius.circular(12),
                                          ),
                                          child: Icon(
                                            car.icon,
                                            color: const Color(0xFF0F172A),
                                            size: 28,
                                          ),
                                        ),
                                        const SizedBox(width: 12),

                                        // Details
                                        Expanded(
                                          child: Column(
                                            crossAxisAlignment: CrossAxisAlignment.start,
                                            children: [
                                              Row(
                                                children: [
                                                  Text(
                                                    displayName,
                                                    style: GoogleFonts.poppins(
                                                      fontSize: 14.5,
                                                      fontWeight: isCarSelected
                                                          ? FontWeight.w800
                                                          : FontWeight.w700,
                                                      color: AppColors.textPrimary,
                                                    ),
                                                  ),
                                                  if (car.tag.isNotEmpty) ...[
                                                    const SizedBox(width: 6),
                                                    Container(
                                                      padding: const EdgeInsets.symmetric(
                                                        horizontal: 6,
                                                        vertical: 1.5,
                                                      ),
                                                      decoration: BoxDecoration(
                                                        color: isCarSelected
                                                            ? const Color(0xFFFEF3C7)
                                                            : const Color(0xFFE2E8F0),
                                                        borderRadius: BorderRadius.circular(4),
                                                      ),
                                                      child: Text(
                                                        car.tag,
                                                        style: GoogleFonts.inter(
                                                          fontSize: 9.5,
                                                          fontWeight: FontWeight.w700,
                                                          color: isCarSelected
                                                              ? const Color(0xFFB45309)
                                                              : const Color(0xFF475569),
                                                        ),
                                                      ),
                                                    ),
                                                  ],
                                                ],
                                              ),
                                              const SizedBox(height: 2),
                                              Text(
                                                car.carModel,
                                                style: GoogleFonts.inter(
                                                  fontSize: 11.5,
                                                  fontWeight: FontWeight.w600,
                                                  color: const Color(0xFF475569),
                                                ),
                                              ),
                                              const SizedBox(height: 2),
                                              Text(
                                                '${car.capacity} • $displayCategory',
                                                style: GoogleFonts.inter(
                                                  fontSize: 10.5,
                                                  fontWeight: FontWeight.w500,
                                                  color: AppColors.textMuted,
                                                ),
                                              ),
                                            ],
                                          ),
                                        ),

                                        // Price
                                        Column(
                                          crossAxisAlignment: CrossAxisAlignment.end,
                                          children: [
                                            Text(
                                              '₹${car.dailyPrice}',
                                              style: GoogleFonts.poppins(
                                                fontSize: 16,
                                                fontWeight: FontWeight.w900,
                                                color: isCarSelected
                                                    ? const Color(0xFFDC2626)
                                                    : const Color(0xFF0F172A),
                                              ),
                                            ),
                                            Text(
                                              lang.isTamil ? '/நாள்' : '/day',
                                              style: GoogleFonts.inter(
                                                fontSize: 10.5,
                                                fontWeight: FontWeight.w600,
                                                color: AppColors.textMuted,
                                              ),
                                            ),
                                            const SizedBox(height: 4),
                                            Icon(
                                              isCarSelected
                                                  ? Icons.check_circle_rounded
                                                  : Icons.radio_button_unchecked_rounded,
                                              size: 18,
                                              color: isCarSelected
                                                  ? const Color(0xFFD97706)
                                                  : const Color(0xFFCBD5E1),
                                            ),
                                          ],
                                        ),
                                      ],
                                    ),
                                  ),
                                ),
                              ),
                            );
                          }),

                          const SizedBox(height: 12),

                          // Section 2: Duration (Days)
                          Text(
                            lang.isTamil ? '2. வாடகை காலம் (நாட்கள்)' : '2. Rental Duration (Days)',
                            style: GoogleFonts.poppins(
                              fontSize: 15,
                              fontWeight: FontWeight.w700,
                              color: AppColors.textPrimary,
                            ),
                          ),
                          const SizedBox(height: 8),

                          Container(
                            padding: const EdgeInsets.symmetric(horizontal: 16, vertical: 12),
                            decoration: BoxDecoration(
                              color: const Color(0xFFF8FAFC),
                              borderRadius: BorderRadius.circular(18),
                              border: Border.all(color: const Color(0xFFE2E8F0)),
                            ),
                            child: Row(
                              mainAxisAlignment: MainAxisAlignment.spaceBetween,
                              children: [
                                Column(
                                  crossAxisAlignment: CrossAxisAlignment.start,
                                  children: [
                                    Text(
                                      '$days ${days == 1 ? (lang.isTamil ? 'நாள்' : 'Day') : (lang.isTamil ? 'நாட்கள்' : 'Days')}',
                                      style: GoogleFonts.poppins(
                                        fontSize: 18,
                                        fontWeight: FontWeight.w800,
                                        color: AppColors.textPrimary,
                                      ),
                                    ),
                                    Text(
                                      lang.isTamil ? 'தேவைக்கேற்ப மாற்றலாம்' : 'Extend anytime during trip',
                                      style: GoogleFonts.inter(
                                        fontSize: 11,
                                        fontWeight: FontWeight.w500,
                                        color: AppColors.textMuted,
                                      ),
                                    ),
                                  ],
                                ),
                                Row(
                                  children: [
                                    Material(
                                      color: days > 1 ? const Color(0xFFFEE2E2) : const Color(0xFFE2E8F0),
                                      shape: const CircleBorder(),
                                      child: InkWell(
                                        customBorder: const CircleBorder(),
                                        onTap: days > 1
                                            ? () {
                                                setSheetState(() {
                                                  days--;
                                                  rideProvider.setRentalDays(days);
                                                });
                                              }
                                            : null,
                                        child: Padding(
                                          padding: const EdgeInsets.all(8),
                                          child: Icon(
                                            Icons.remove_rounded,
                                            size: 20,
                                            color: days > 1 ? const Color(0xFFDC2626) : const Color(0xFF94A3B8),
                                          ),
                                        ),
                                      ),
                                    ),
                                    Padding(
                                      padding: const EdgeInsets.symmetric(horizontal: 14),
                                      child: Text(
                                        '$days',
                                        style: GoogleFonts.poppins(
                                          fontSize: 18,
                                          fontWeight: FontWeight.w800,
                                          color: AppColors.textPrimary,
                                        ),
                                      ),
                                    ),
                                    Material(
                                      color: const Color(0xFFDC2626),
                                      shape: const CircleBorder(),
                                      child: InkWell(
                                        customBorder: const CircleBorder(),
                                        onTap: () {
                                          setSheetState(() {
                                            days++;
                                            rideProvider.setRentalDays(days);
                                          });
                                        },
                                        child: const Padding(
                                          padding: EdgeInsets.all(8),
                                          child: Icon(
                                            Icons.add_rounded,
                                            size: 20,
                                            color: Colors.white,
                                          ),
                                        ),
                                      ),
                                    ),
                                  ],
                                ),
                              ],
                            ),
                          ),
                          const SizedBox(height: 8),

                          // Quick Day Selection Pills
                          Row(
                            children: [1, 2, 3, 5, 7].map((d) {
                              final isCurrentDay = days == d;
                              return Expanded(
                                child: Container(
                                  margin: const EdgeInsets.symmetric(horizontal: 2.5),
                                  child: Material(
                                    color: isCurrentDay ? const Color(0xFFDC2626) : const Color(0xFFF1F5F9),
                                    borderRadius: BorderRadius.circular(10),
                                    child: InkWell(
                                      onTap: () {
                                        setSheetState(() {
                                          days = d;
                                          rideProvider.setRentalDays(days);
                                        });
                                      },
                                      borderRadius: BorderRadius.circular(10),
                                      child: Padding(
                                        padding: const EdgeInsets.symmetric(vertical: 7),
                                        child: Center(
                                          child: Text(
                                            '$d ${lang.isTamil ? 'நாள்' : 'd'}',
                                            style: GoogleFonts.inter(
                                              fontSize: 11.5,
                                              fontWeight: FontWeight.w700,
                                              color: isCurrentDay ? Colors.white : const Color(0xFF334155),
                                            ),
                                          ),
                                        ),
                                      ),
                                    ),
                                  ),
                                ),
                              );
                            }).toList(),
                          ),

                          const SizedBox(height: 14),

                          // Section 3: Pickup Location
                          Text(
                            lang.isTamil ? '3. கார் வர வேண்டிய இடம் (Pickup)' : '3. Pickup Location',
                            style: GoogleFonts.poppins(
                              fontSize: 15,
                              fontWeight: FontWeight.w700,
                              color: AppColors.textPrimary,
                            ),
                          ),
                          const SizedBox(height: 6),
                          Container(
                            padding: const EdgeInsets.symmetric(horizontal: 14, vertical: 6),
                            decoration: BoxDecoration(
                              color: const Color(0xFFF8FAFC),
                              borderRadius: BorderRadius.circular(16),
                              border: Border.all(color: const Color(0xFFCBD5E1)),
                            ),
                            child: Row(
                              children: [
                                const Icon(
                                  Icons.location_on_rounded,
                                  color: Color(0xFF059669),
                                  size: 22,
                                ),
                                const SizedBox(width: 8),
                                Expanded(
                                  child: TextField(
                                    controller: pickupController,
                                    decoration: InputDecoration(
                                      border: InputBorder.none,
                                      hintText: lang.isTamil ? 'ஏறும் இடத்தை உள்ளிடவும்' : 'Enter pickup location',
                                      hintStyle: GoogleFonts.inter(
                                        fontSize: 13,
                                        color: AppColors.textMuted,
                                      ),
                                      isDense: true,
                                    ),
                                    style: GoogleFonts.inter(
                                      fontSize: 13,
                                      fontWeight: FontWeight.w600,
                                      color: AppColors.textPrimary,
                                    ),
                                  ),
                                ),
                              ],
                            ),
                          ),

                          const SizedBox(height: 14),

                          // Benefits Badges
                          Row(
                            children: [
                              _buildRentalSheetBadge(
                                Icons.person_rounded,
                                lang.isTamil ? 'தனியார் ஓட்டுநர்' : 'Private Driver',
                              ),
                              const SizedBox(width: 6),
                              _buildRentalSheetBadge(
                                Icons.ac_unit_rounded,
                                lang.isTamil ? '100% ஏசி' : '100% AC',
                              ),
                              const SizedBox(width: 6),
                              _buildRentalSheetBadge(
                                Icons.route_rounded,
                                lang.isTamil ? 'பல இடங்கள்' : 'Multi-stop',
                              ),
                              const SizedBox(width: 6),
                              _buildRentalSheetBadge(
                                Icons.cancel_outlined,
                                lang.isTamil ? 'இலவச ரத்து' : 'Free Cancel',
                              ),
                            ],
                          ),

                          const SizedBox(height: 14),

                          // Fare Summary Card
                          Container(
                            padding: const EdgeInsets.symmetric(horizontal: 16, vertical: 12),
                            decoration: BoxDecoration(
                              color: const Color(0xFFFEF2F2),
                              borderRadius: BorderRadius.circular(16),
                              border: Border.all(color: const Color(0xFFFECACA)),
                            ),
                            child: Row(
                              mainAxisAlignment: MainAxisAlignment.spaceBetween,
                              children: [
                                Column(
                                  crossAxisAlignment: CrossAxisAlignment.start,
                                  children: [
                                    Text(
                                      lang.isTamil ? 'மொத்த வாடகை கட்டணம்' : 'Total Rental Fare',
                                      style: GoogleFonts.inter(
                                        fontSize: 12,
                                        fontWeight: FontWeight.w600,
                                        color: const Color(0xFF991B1B),
                                      ),
                                    ),
                                    Text(
                                      '₹${selectedCar.dailyPrice} × $days ${days == 1 ? (lang.isTamil ? 'நாள்' : 'day') : (lang.isTamil ? 'நாட்கள்' : 'days')}',
                                      style: GoogleFonts.inter(
                                        fontSize: 11,
                                        color: const Color(0xFFB91C1C),
                                      ),
                                    ),
                                  ],
                                ),
                                Text(
                                  '₹$totalFare',
                                  style: GoogleFonts.poppins(
                                    fontSize: 22,
                                    fontWeight: FontWeight.w900,
                                    color: const Color(0xFFDC2626),
                                  ),
                                ),
                              ],
                            ),
                          ),
                        ],
                      ),
                    ),
                  ),

                  // Bottom Action Button (Fixed)
                  Padding(
                    padding: EdgeInsets.fromLTRB(
                      20,
                      10,
                      20,
                      MediaQuery.of(context).viewInsets.bottom + 16,
                    ),
                    child: SizedBox(
                      width: double.infinity,
                      height: 54,
                      child: ElevatedButton(
                        onPressed: () {
                          final pickupAddr = pickupController.text.trim().isNotEmpty
                              ? pickupController.text.trim()
                              : (rideProvider.pickupLocation.trim().isNotEmpty
                                  ? rideProvider.pickupLocation.trim()
                                  : 'T. Nagar, Chennai');

                          Navigator.pop(sheetContext);

                          final auth = Provider.of<AuthProvider>(context, listen: false);
                          final String generatedOtp = '${math.Random().nextInt(8999) + 1000}';
                          final bookingId = '#NTR-${math.Random().nextInt(89999) + 10000}';

                          // 1. Cache rental ride
                          final rentalItem = RideHistoryItem(
                            id: bookingId,
                            rideOtp: generatedOtp,
                            vehicleId: 'rental',
                            vehicleName: 'Rental ${selectedCar.name}',
                            vehicleNumber: selectedCar.vehicleNumber,
                            driverName: selectedCar.driverName,
                            pickupLocation: pickupAddr,
                            dropLocation: '$days-Day Rental (${rideProvider.currentCity})',
                            fare: totalFare,
                            distanceKm: days * 100.0,
                            paymentMethod: 'Online / UPI',
                            completedAt: DateTime.now(),
                            status: 'Completed',
                          );
                          StorageService().saveCompletedRide(rentalItem);

                          // 2. Persist to MySQL DB (namma_rides)
                          ApiService.recordBooking({
                            'booking_id': bookingId,
                            'otp': generatedOtp,
                            'user_name': auth.displayName,
                            'user_phone': auth.displayPhone,
                            'driver_name': selectedCar.driverName,
                            'vehicle_number': selectedCar.vehicleNumber,
                            'pickup_address': pickupAddr,
                            'drop_address': '$days-Day Rental (${rideProvider.currentCity})',
                            'vehicle_category': 'Rental ${selectedCar.name}',
                            'vehicle_type_slug': 'rental',
                            'fare_amount': totalFare,
                            'distance_km': days * 100.0,
                            'payment_method': 'Online / UPI',
                            'payment_status': 'completed',
                            'status': 'completed',
                          });

                          rideProvider.setRideOtp(generatedOtp);

                          if (context.mounted) {
                            ScaffoldMessenger.of(context).showSnackBar(
                              SnackBar(
                                content: Text(
                                  lang.isTamil
                                      ? 'வாடகை கார் முன்பதிவு செய்யப்பட்டது! OTP: $generatedOtp'
                                      : 'Rental booked successfully! Share OTP: $generatedOtp with driver.',
                                ),
                                backgroundColor: const Color(0xFF059669),
                              ),
                            );
                          }
                        },
                        style: ElevatedButton.styleFrom(
                          backgroundColor: const Color(0xFFDC2626),
                          foregroundColor: Colors.white,
                          elevation: 3,
                          shape: RoundedRectangleBorder(
                            borderRadius: BorderRadius.circular(16),
                          ),
                        ),
                        child: Row(
                          mainAxisAlignment: MainAxisAlignment.center,
                          children: [
                            Flexible(
                              child: Text(
                                lang.isTamil
                                    ? '$carName முன்பதிவு செய் • ₹$totalFare'
                                    : 'Book $carName • ₹$totalFare',
                                maxLines: 1,
                                overflow: TextOverflow.ellipsis,
                                style: GoogleFonts.poppins(
                                  fontSize: 15,
                                  fontWeight: FontWeight.w800,
                                  color: Colors.white,
                                ),
                              ),
                            ),
                            const SizedBox(width: 8),
                            const Icon(
                              Icons.arrow_forward_rounded,
                              size: 18,
                              color: Colors.white,
                            ),
                          ],
                        ),
                      ),
                    ),
                  ),
                ],
              ),
            );
          },
        );
      },
    );
  }

  Future<void> _showLocationSearchSheet(
    BuildContext context,
    RideProvider rideProvider, {
    bool isPickup = false,
  }) async {
    final result = await showModalBottomSheet<LocationSearchResult>(
      context: context,
      isScrollControlled: true,
      backgroundColor: Colors.transparent,
      builder: (ctx) => LocationSearchSheet(
        isPickup: isPickup,
        currentCity: isPickup ? 'Tamil Nadu' : rideProvider.currentCity,
        userLat: isPickup
            ? null
            : rideProvider.pickupLat ?? rideProvider.currentLat ?? LocationService.lastLatitude,
        userLng: isPickup
            ? null
            : rideProvider.pickupLng ?? rideProvider.currentLng ?? LocationService.lastLongitude,
        pickupLat: rideProvider.pickupLat,
        pickupLng: rideProvider.pickupLng,
        pickupAddress: rideProvider.pickupLocation,
        currentAddress: isPickup
            ? rideProvider.pickupLocation
            : rideProvider.dropLocation,
      ),
    );

    if (!mounted || result == null) return;

    if (result.address == '__PIN_ON_MAP__') {
      final mapResult = await Navigator.push<dynamic>(
        this.context,
        MaterialPageRoute(
          builder: (_) => MapPickerScreen(
            isPickup: isPickup,
            initialAddress: isPickup
                ? rideProvider.pickupLocation
                : (rideProvider.dropLocation.isNotEmpty
                      ? rideProvider.dropLocation
                      : null),
            initialLatLng: isPickup
                ? (rideProvider.pickupLat != null &&
                          rideProvider.pickupLng != null
                      ? ll.LatLng(
                          rideProvider.pickupLat!,
                          rideProvider.pickupLng!,
                        )
                      : null)
                : (rideProvider.dropLat != null && rideProvider.dropLng != null
                      ? ll.LatLng(rideProvider.dropLat!, rideProvider.dropLng!)
                      : null),
          ),
        ),
      );
      if (!mounted || mapResult == null) return;
      final String addressText = mapResult is MapPickerResult
          ? mapResult.address
          : mapResult.toString();
      final double? chosenLat = mapResult is MapPickerResult
          ? mapResult.latitude
          : (isPickup ? rideProvider.pickupLat : rideProvider.dropLat);
      final double? chosenLng = mapResult is MapPickerResult
          ? mapResult.longitude
          : (isPickup ? rideProvider.pickupLng : rideProvider.dropLng);

      if (isPickup) {
        rideProvider.setPickup(
          addressText,
          lat: chosenLat,
          lng: chosenLng,
        );
        _applyCityFromAddress(
          rideProvider,
          addressText,
          lat: chosenLat,
          lng: chosenLng,
        );
      } else {
        rideProvider.setDrop(
          addressText,
          lat: chosenLat,
          lng: chosenLng,
        );
      }
    } else if (result.address == '__CURRENT_GPS__') {
      _detectAndApplyLocation(rideProvider);
    } else if (result.address.isNotEmpty) {
      if (isPickup) {
        rideProvider.setPickup(
          result.address,
          lat: result.latitude,
          lng: result.longitude,
        );
        _applyCityFromAddress(
          rideProvider,
          result.address,
          lat: result.latitude,
          lng: result.longitude,
        );
      } else {
        rideProvider.setDrop(
          result.address,
          lat: result.latitude,
          lng: result.longitude,
        );
      }
    }
  }

  void _applyCityFromAddress(
    RideProvider rideProvider,
    String address, {
    double? lat,
    double? lng,
  }) {
    if (lat != null && lng != null) {
      final city = LocationItem.getCityNameFromCoordinates(lat, lng);
      rideProvider.setCurrentCity(city);
      return;
    }

    final detected = LocationService.extractCityFromAddress(address);
    if (detected.isNotEmpty) {
      rideProvider.setCurrentCity(detected);
      return;
    }

    const knownCities = [
      'Coimbatore',
      'Madurai',
      'Trichy',
      'Tiruchirappalli',
      'Salem',
      'Tirunelveli',
      'Erode',
      'Vellore',
      'Thoothukudi',
      'Tuticorin',
      'Tiruppur',
      'Dindigul',
      'Thanjavur',
      'Nagercoil',
      'Kanchipuram',
      'Chennai',
    ];

    final lowerAddress = address.toLowerCase();
    for (final city in knownCities) {
      if (lowerAddress.contains(city.toLowerCase())) {
        rideProvider.setCurrentCity(city);
        return;
      }
    }
  }
}

/// Animated Waving Hand Emoji Widget
class WavingHandEmoji extends StatefulWidget {
  const WavingHandEmoji({super.key});

  @override
  State<WavingHandEmoji> createState() => _WavingHandEmojiState();
}

class _WavingHandEmojiState extends State<WavingHandEmoji>
    with SingleTickerProviderStateMixin {
  late AnimationController _controller;
  late Animation<double> _rotation;
  late Animation<double> _scale;

  @override
  void initState() {
    super.initState();
    _controller = AnimationController(
      duration: const Duration(milliseconds: 1400),
      vsync: this,
    )..repeat(reverse: true);

    _rotation = TweenSequence<double>([
      TweenSequenceItem(
        tween: Tween<double>(begin: 0.0, end: 0.35)
            .chain(CurveTween(curve: Curves.easeInOut)),
        weight: 25,
      ),
      TweenSequenceItem(
        tween: Tween<double>(begin: 0.35, end: -0.25)
            .chain(CurveTween(curve: Curves.easeInOut)),
        weight: 25,
      ),
      TweenSequenceItem(
        tween: Tween<double>(begin: -0.25, end: 0.30)
            .chain(CurveTween(curve: Curves.easeInOut)),
        weight: 25,
      ),
      TweenSequenceItem(
        tween: Tween<double>(begin: 0.30, end: 0.0)
            .chain(CurveTween(curve: Curves.easeInOut)),
        weight: 25,
      ),
    ]).animate(_controller);

    _scale = Tween<double>(begin: 1.0, end: 1.15).animate(
      CurvedAnimation(
        parent: _controller,
        curve: Curves.easeInOut,
      ),
    );
  }

  @override
  void dispose() {
    _controller.dispose();
    super.dispose();
  }

  @override
  Widget build(BuildContext context) {
    return AnimatedBuilder(
      animation: _controller,
      builder: (context, child) {
        return Transform.scale(
          scale: _scale.value,
          child: Transform.rotate(
            angle: _rotation.value,
            origin: const Offset(0, 8),
            child: child,
          ),
        );
      },
      child: const Text(
        '👋',
        style: TextStyle(fontSize: 20),
      ),
    );
  }
}
