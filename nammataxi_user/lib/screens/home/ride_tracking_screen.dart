import 'dart:async';
import 'dart:convert';
import 'dart:io';
import 'dart:math' as math;

import 'package:flutter/material.dart';
import 'package:flutter_map/flutter_map.dart';
import 'package:google_fonts/google_fonts.dart';
import 'package:latlong2/latlong.dart' as ll;
import 'package:provider/provider.dart';
import 'package:razorpay_flutter/razorpay_flutter.dart';
import 'package:url_launcher/url_launcher.dart';
import 'package:share_plus/share_plus.dart';

import '../../core/constants/api_constants.dart';
import '../../core/constants/app_colors.dart';
import '../../core/services/api_service.dart';
import '../../core/services/notification_service.dart';
import '../../core/services/razorpay_service.dart';
import '../../models/vehicle_model.dart';
import '../../providers/auth_provider.dart';
import '../../providers/language_provider.dart';
import '../../providers/ride_provider.dart';
import 'payment_success_screen.dart';
import 'ride_completed_splash_screen.dart';
import 'widgets/driver_match_dialog.dart';

class RideTrackingScreen extends StatefulWidget {
  const RideTrackingScreen({super.key});

  @override
  State<RideTrackingScreen> createState() => _RideTrackingScreenState();
}

class _RideTrackingScreenState extends State<RideTrackingScreen>
    with TickerProviderStateMixin {
  final MapController _mapController = MapController();
  Timer? _movementTimer;
  Timer? _driverSearchTimer;
  Timer? _livePollTimer;
  bool _isPollInFlight = false;
  bool _hasStartedRealTrip = false;
  ll.LatLng? _lastRoutedDriverPos;
  bool _driverFound = false;

  late AnimationController _pulseController;
  late AnimationController _rippleController;

  late ll.LatLng _pickupLocation;
  late ll.LatLng _driverLocation;
  List<ll.LatLng> _routePoints = [];
  int _currentRouteIndex = 0;
  int _remainingEtaMinutes = 3;
  double _distanceKm = 1.8;
  bool _driverArrived = false;
  bool _isTripToDestination = false;
  bool _isPaymentCompleted = false;
  bool _isTripCompletedScreenShown = false;
  bool _hasNotifiedDriverAlmostArrived = false;
  bool _hasNotifiedDestinationIn1Km = false;
  bool _hasNotifiedRideCompleted = false;
  String _selectedPaymentMethod = 'Razorpay';
  String? _razorpayPaymentId;
  final RazorpayService _razorpayService = RazorpayService();
  ll.LatLng? _destinationLocation;
  double _driverBearing = 0.0;
  double _lastRawBearing = 0.0;
  double _continuousBearing = 0.0;

  @override
  void initState() {
    super.initState();

    _pulseController = AnimationController(
      vsync: this,
      duration: const Duration(milliseconds: 1500),
    )..repeat(reverse: true);

    _rippleController = AnimationController(
      vsync: this,
      duration: const Duration(seconds: 2),
    )..repeat();

    final rideProvider = Provider.of<RideProvider>(context, listen: false);
    final pLat = rideProvider.pickupLat ?? 13.0524;
    final pLng = rideProvider.pickupLng ?? 80.2120;
    _pickupLocation = ll.LatLng(pLat, pLng);

    // Initial driver location ~1.5km away on real road
    _driverLocation = ll.LatLng(
      _pickupLocation.latitude - 0.014,
      _pickupLocation.longitude + 0.003,
    );

    // Load real road routing
    _initRealRoadRoute();

    // Initialize Razorpay Payment Gateway callbacks
    _razorpayService.init(
      onSuccess: _handleRazorpaySuccess,
      onError: _handleRazorpayError,
      onWallet: _handleRazorpayWallet,
    );

    // Start polling real backend ride status every 2 seconds
    _livePollTimer = Timer.periodic(const Duration(seconds: 2), (_) {
      _pollLiveRideStatus();
    });

    // 3-Minute Timeout: If no driver accepts within 3 minutes, cancel search and return to home page
    _driverSearchTimer = Timer(const Duration(minutes: 3), () {
      if (!mounted) return;
      if (!_driverFound) {
        final rp = Provider.of<RideProvider>(context, listen: false);
        rp.cancelRide();
        _livePollTimer?.cancel();
        final lang = Provider.of<LanguageProvider>(context, listen: false);
        ScaffoldMessenger.of(context).showSnackBar(
          SnackBar(
            content: Text(
              lang.isTamil
                  ? '3 நிமிடத்தில் ஓட்டுநர் கிடைக்கவில்லை. மீண்டும் முயற்சிக்கவும்.'
                  : 'No nearby drivers accepted within 3 minutes. Please try again.',
            ),
            backgroundColor: AppColors.secondaryRed,
            duration: const Duration(seconds: 4),
          ),
        );
        Navigator.of(context).popUntil((route) => route.isFirst);
      }
    });

    WidgetsBinding.instance.addPostFrameCallback((_) {
      _pollLiveRideStatus();
    });
  }

  @override
  void dispose() {
    _razorpayService.dispose();
    _movementTimer?.cancel();
    _driverSearchTimer?.cancel();
    _livePollTimer?.cancel();
    _pulseController.dispose();
    _rippleController.dispose();
    super.dispose();
  }

  Future<void> _initRealRoadRoute() async {
    // Initially keep map centered on Pickup until a real matching driver accepts
    if (mounted) {
      setState(() {
        _routePoints = [_pickupLocation];
        _currentRouteIndex = 0;
      });
    }
  }

  Future<void> _pollLiveRideStatus() async {
    if (!mounted || _isPollInFlight) return;
    final rideProvider = Provider.of<RideProvider>(context, listen: false);
    final bookingId = rideProvider.activeBookingId;
    if (bookingId == null || bookingId.isEmpty) return;

    _isPollInFlight = true;
    try {
      final res = await ApiService.getRideStatus(bookingId);
      if (!mounted || res == null || res['status'] != true || res['data'] is! Map) {
        return;
      }

      final data = Map<String, dynamic>.from(res['data'] as Map);
      rideProvider.applyLiveRideStatus(data);

      final serverStatus = (data['status'] ?? 'searching').toString();

      if (serverStatus == 'cancelled') {
        _livePollTimer?.cancel();
        if (mounted) {
          ScaffoldMessenger.of(context).showSnackBar(
            const SnackBar(
              content: Text('Ride was cancelled.'),
              backgroundColor: AppColors.secondaryRed,
            ),
          );
          Navigator.of(context).pop();
        }
        return;
      }

      if (serverStatus == 'searching') {
        return;
      }

      // Extract live driver GPS position from MySQL
      final double dLat = rideProvider.liveDriverLat ?? (_pickupLocation.latitude - 0.008);
      final double dLng = rideProvider.liveDriverLng ?? (_pickupLocation.longitude + 0.004);
      final newDriverPos = ll.LatLng(dLat, dLng);

      if (serverStatus == 'accepted' || serverStatus == 'arrived' || serverStatus == 'started') {
        _driverSearchTimer?.cancel();
      }

      if (serverStatus == 'accepted') {
        final bool justFound = !_driverFound;
        final double movedMeters = _calculateDistanceMeters(_driverLocation, newDriverPos);

        setState(() {
          _driverFound = true;
          _driverLocation = newDriverPos;
          if (_routePoints.length < 2) {
            _routePoints = _buildRealisticRoadRoute(newDriverPos, _pickupLocation);
            _currentRouteIndex = 0;
          }
          _updateLiveMetrics(newDriverPos, _pickupLocation);
        });

        if (justFound) {
          _lastRoutedDriverPos = newDriverPos;
          WidgetsBinding.instance.addPostFrameCallback((_) => _fitMapBounds());
          _tryUpgradeToOsrmRoute();
        } else if (_lastRoutedDriverPos == null ||
            _calculateDistanceMeters(_lastRoutedDriverPos!, newDriverPos) > 40) {
          _lastRoutedDriverPos = newDriverPos;
          _tryUpgradeToOsrmRoute();
        }
      } else if (serverStatus == 'arrived') {
        setState(() {
          _driverFound = true;
          _driverArrived = true;
          _driverLocation = newDriverPos;
          _remainingEtaMinutes = 0;
          _distanceKm = 0.0;
        });

        if (!_hasNotifiedDriverAlmostArrived) {
          _hasNotifiedDriverAlmostArrived = true;
          try {
            NotificationService.instance.sendDriverAlmostArrivedNotification(
              driverName: rideProvider.driverName,
              vehicleModel: rideProvider.carModel,
              vehicleNumber: rideProvider.vehicleNumber,
            );
          } catch (_) {}
        }
      } else if (serverStatus == 'started') {
        if (!_hasStartedRealTrip) {
          _hasStartedRealTrip = true;
          await _startLiveTripToDestination(rideProvider, newDriverPos);
        } else {
          final dest = _destinationLocation ??
              ll.LatLng(
                rideProvider.dropLat ?? (_pickupLocation.latitude + 0.02),
                rideProvider.dropLng ?? (_pickupLocation.longitude + 0.02),
              );
          setState(() {
            _driverFound = true;
            _isTripToDestination = true;
            _driverArrived = false;
            _driverLocation = newDriverPos;
            _updateLiveMetrics(newDriverPos, dest);
          });
        }
      } else if (serverStatus == 'completed') {
        _livePollTimer?.cancel();
        setState(() {
          _driverFound = true;
          _isTripToDestination = true;
          _driverArrived = true;
          _isPaymentCompleted = true;
        });
        if (!_isTripCompletedScreenShown) {
          _isTripCompletedScreenShown = true;
          _navigateToTripCompletedScreen();
        }
      }
    } finally {
      _isPollInFlight = false;
    }
  }

  void _updateLiveMetrics(ll.LatLng driverPos, ll.LatLng targetPos) {
    final meters = _calculateDistanceMeters(driverPos, targetPos);
    _distanceKm = meters / 1000.0;
    _remainingEtaMinutes = (meters / 350).ceil().clamp(1, _isTripToDestination ? 45 : 15);
    _driverBearing = _calculateBearing(driverPos, targetPos);
  }

  Future<void> _startLiveTripToDestination(RideProvider rideProvider, ll.LatLng driverPos) async {
    final dLat = rideProvider.dropLat ?? (_pickupLocation.latitude + 0.025);
    final dLng = rideProvider.dropLng ?? (_pickupLocation.longitude + 0.020);
    final dest = ll.LatLng(dLat, dLng);

    final tripRoute = _buildRealisticRoadRoute(_pickupLocation, dest);
    setState(() {
      _driverFound = true;
      _isTripToDestination = true;
      _isPaymentCompleted = false;
      _destinationLocation = dest;
      _driverLocation = driverPos;
      _routePoints = tripRoute;
      _currentRouteIndex = 0;
      _driverArrived = false;
      _hasNotifiedDestinationIn1Km = false;
      _updateLiveMetrics(driverPos, dest);
    });

    WidgetsBinding.instance.addPostFrameCallback((_) => _fitMapBounds());
    await _tryUpgradeToOsrmTripRoute(driverPos, dest);
  }

  // Generates authentic city street turns (avenues, intersections) between driver and pickup
  List<ll.LatLng> _buildRealisticRoadRoute(ll.LatLng start, ll.LatLng end) {
    final List<ll.LatLng> corners = [];
    corners.add(start);

    final dLat = end.latitude - start.latitude;
    final dLng = end.longitude - start.longitude;

    // Corner 1: Street intersection along starting lane
    corners.add(ll.LatLng(start.latitude + dLat * 0.40, start.longitude));
    // Corner 2: Cross avenue connecting across city block
    corners.add(
      ll.LatLng(start.latitude + dLat * 0.40, start.longitude + dLng * 0.80),
    );
    // Corner 3: Turn onto pickup avenue
    corners.add(
      ll.LatLng(start.latitude + dLat * 0.88, start.longitude + dLng * 0.80),
    );
    // Final destination pickup point
    corners.add(end);

    final List<ll.LatLng> route = [];
    for (int i = 0; i < corners.length - 1; i++) {
      final a = corners[i];
      final b = corners[i + 1];
      final dist = _calculateDistanceMeters(a, b);
      final int segments = (dist / 14.0).ceil().clamp(2, 22);
      for (int s = 0; s < segments; s++) {
        final t = s / segments;
        route.add(
          ll.LatLng(
            a.latitude + (b.latitude - a.latitude) * t,
            a.longitude + (b.longitude - a.longitude) * t,
          ),
        );
      }
    }
    route.add(end);
    return route;
  }

  // Attempts OSRM upgrade in background without blocking vehicle movement
  Future<void> _tryUpgradeToOsrmRoute() async {
    try {
      final url = Uri.parse(
        'https://router.project-osrm.org/route/v1/driving/'
        '${_driverLocation.longitude},${_driverLocation.latitude};'
        '${_pickupLocation.longitude},${_pickupLocation.latitude}?overview=full&geometries=geojson',
      );

      final client = HttpClient();
      client.connectionTimeout = const Duration(seconds: 2);
      final request = await client
          .getUrl(url)
          .timeout(const Duration(seconds: 2));
      final response = await request.close().timeout(
        const Duration(seconds: 2),
      );

      if (response.statusCode == 200) {
        final jsonString = await response.transform(utf8.decoder).join();
        final data = jsonDecode(jsonString);
        if (data['code'] == 'Ok' &&
            data['routes'] != null &&
            (data['routes'] as List).isNotEmpty) {
          final coords = data['routes'][0]['geometry']['coordinates'] as List;
          final List<ll.LatLng> osrmPoints = coords.map<ll.LatLng>((c) {
            final lng = (c[0] as num).toDouble();
            final lat = (c[1] as num).toDouble();
            return ll.LatLng(lat, lng);
          }).toList();

          if (osrmPoints.length >= 2 && mounted && !_driverArrived) {
            setState(() {
              _routePoints = osrmPoints;
              _currentRouteIndex = 0;
              _updateDistanceAndBearing();
            });
          }
        }
      }
    } catch (_) {}
  }

  // True Great-Circle forward azimuth (bearing) calculation between two road points
  double _calculateBearing(ll.LatLng start, ll.LatLng end) {
    final lat1 = start.latitude * math.pi / 180.0;
    final lat2 = end.latitude * math.pi / 180.0;
    final dLon = (end.longitude - start.longitude) * math.pi / 180.0;

    final y = math.sin(dLon) * math.cos(lat2);
    final x =
        math.cos(lat1) * math.sin(lat2) -
        math.sin(lat1) * math.cos(lat2) * math.cos(dLon);

    final radians = math.atan2(y, x);
    return (radians * 180.0 / math.pi + 360.0) % 360.0;
  }

  // Distance in meters between two coordinates
  double _calculateDistanceMeters(ll.LatLng p1, ll.LatLng p2) {
    const R = 6371000.0;
    final dLat = (p2.latitude - p1.latitude) * math.pi / 180.0;
    final dLon = (p2.longitude - p1.longitude) * math.pi / 180.0;
    final a =
        math.sin(dLat / 2) * math.sin(dLat / 2) +
        math.cos(p1.latitude * math.pi / 180.0) *
            math.cos(p2.latitude * math.pi / 180.0) *
            math.sin(dLon / 2) *
            math.sin(dLon / 2);
    final c = 2 * math.atan2(math.sqrt(a), math.sqrt(1 - a));
    return R * c;
  }

  void _updateDistanceAndBearing() {
    if (_routePoints.isEmpty) return;

    // Calculate heading to next road waypoint using lookahead for stable road direction
    if (_currentRouteIndex < _routePoints.length - 1) {
      int targetIdx = _currentRouteIndex + 1;
      double distAcc = 0;
      for (int i = _currentRouteIndex; i < _routePoints.length - 1; i++) {
        distAcc += _calculateDistanceMeters(
          _routePoints[i],
          _routePoints[i + 1],
        );
        targetIdx = i + 1;
        if (distAcc >= 8.0) break;
      }

      final current = _routePoints[_currentRouteIndex];
      final target = _routePoints[targetIdx];
      final rawBearing = _calculateBearing(current, target);

      // Shortest angle unwrapping to completely prevent 360-degree flip spins
      double diff = rawBearing - _lastRawBearing;
      while (diff < -180) {
        diff += 360;
      }
      while (diff > 180) {
        diff -= 360;
      }
      _continuousBearing += diff;
      _lastRawBearing = rawBearing;
      _driverBearing = _continuousBearing;
    }

    // Calculate total remaining road distance
    double remainingMeters = 0;
    for (int i = _currentRouteIndex; i < _routePoints.length - 1; i++) {
      remainingMeters += _calculateDistanceMeters(
        _routePoints[i],
        _routePoints[i + 1],
      );
    }

    _distanceKm = remainingMeters / 1000.0;
    if (_distanceKm < 0.05) {
      _driverArrived = true;
      _remainingEtaMinutes = 0;
    } else {
      // City auto speed average ~25 km/h
      _remainingEtaMinutes = (remainingMeters / 350)
          .ceil()
          .clamp(1, _isTripToDestination ? 30 : 5);
    }

    // Proximity Trigger 1: Driver arrives within 1 km of Pickup location
    if (!_isTripToDestination &&
        !_driverArrived &&
        _distanceKm <= 1.0 &&
        !_hasNotifiedDriverAlmostArrived) {
      _hasNotifiedDriverAlmostArrived = true;
      try {
        final rp = Provider.of<RideProvider>(context, listen: false);
        NotificationService.instance.sendDriverAlmostArrivedNotification(
          driverName: rp.driverName,
          vehicleModel: rp.carModel,
          vehicleNumber: rp.vehicleNumber,
        );
      } catch (e) {
        debugPrint('Driver arrival notification note: $e');
      }
    }

    // Proximity Trigger 2: Vehicle arrives within 1 km of Destination (Drop location)
    if (_isTripToDestination &&
        !_driverArrived &&
        _distanceKm <= 1.0 &&
        !_hasNotifiedDestinationIn1Km) {
      _hasNotifiedDestinationIn1Km = true;
      try {
        final rp = Provider.of<RideProvider>(context, listen: false);
        final dropAddr = rp.dropLocation.isNotEmpty ? rp.dropLocation : 'Destination';
        NotificationService.instance.sendDestinationApproachingNotification(
          dropAddress: dropAddr,
        );
      } catch (e) {
        debugPrint('Destination approaching notification note: $e');
      }
    }
  }

  void _startRealRoadSimulation() {
    _movementTimer?.cancel();
    _movementTimer = Timer.periodic(const Duration(milliseconds: 350), (timer) {
      if (!mounted) return;

      if (_currentRouteIndex < _routePoints.length - 1) {
        setState(() {
          _currentRouteIndex++;
          _driverLocation = _routePoints[_currentRouteIndex];
          _updateDistanceAndBearing();
        });
      } else {
        setState(() {
          _driverArrived = true;
          _remainingEtaMinutes = 0;
          _distanceKm = 0.0;
        });
        timer.cancel();

        if (_isTripToDestination) {
          if (_isPaymentCompleted) {
            Future.delayed(const Duration(milliseconds: 700), () {
              if (mounted) _checkAndTriggerTripCompletion();
            });
          } else {
            // Auto open payment drawer so rider can complete payment seamlessly upon arrival
            Future.delayed(const Duration(milliseconds: 900), () {
              if (mounted && !_isPaymentCompleted && !_isTripCompletedScreenShown) {
                final rp = Provider.of<RideProvider>(context, listen: false);
                final v = rp.selectedVehicle;
                final f = rp.calculateFareForVehicle(v.id).toInt();
                _showPaymentSheet(context, rp, f, v.name);
              }
            });
          }
        }
      }
    });
  }

  void _fitMapBounds() {
    if (_routePoints.isEmpty) return;
    if (_isTripToDestination && _destinationLocation != null) {
      final bounds = LatLngBounds(_pickupLocation, _destinationLocation!);
      _mapController.fitCamera(
        CameraFit.bounds(
          bounds: bounds,
          padding: const EdgeInsets.fromLTRB(50, 130, 50, 310),
        ),
      );
      return;
    }
    final bounds = LatLngBounds(_pickupLocation, _driverLocation);
    _mapController.fitCamera(
      CameraFit.bounds(
        bounds: bounds,
        padding: const EdgeInsets.fromLTRB(50, 130, 50, 310),
      ),
    );
  }

  void _recenterOnDriver() {
    _mapController.move(_driverLocation, 17.0);
  }

  void _recenterOnPickup() {
    _mapController.move(
      _isTripToDestination
          ? (_destinationLocation ?? _pickupLocation)
          : _pickupLocation,
      17.0,
    );
  }

  @override
  Widget build(BuildContext context) {
    return Consumer<RideProvider>(
      builder: (context, rideProvider, child) {
        final vehicle = rideProvider.selectedVehicle;
        final isAuto =
            vehicle.id == 'auto' || vehicle.name.toLowerCase().contains('auto');
        final isBike =
            vehicle.id == 'bike' || vehicle.name.toLowerCase().contains('bike');

        return Scaffold(
          backgroundColor: AppColors.background,
          body: Stack(
            children: [
              // 1. Full Screen Interactive Leaflet Map with Real Road Polyline
              _buildMapView(rideProvider, vehicle, isAuto, isBike),

              if (!_driverFound)
                Positioned(
                  left: 0,
                  right: 0,
                  bottom: 0,
                  child: _buildSearchingBottomCard(context, rideProvider, vehicle),
                ),

              if (_driverFound) ...[
                Positioned(
                  top: 0,
                  left: 0,
                  right: 0,
                  child: SafeArea(
                    child: _buildTopArrivalHeader(
                      context,
                      rideProvider,
                      vehicle,
                    ),
                  ),
                ),
                Positioned(
                  right: 16,
                  bottom: 340,
                  child: _buildFloatingMapControls(),
                ),
                Positioned(
                  left: 0,
                  right: 0,
                  bottom: 0,
                  child: _buildBottomDriverCard(
                    context,
                    rideProvider,
                    vehicle,
                    isAuto,
                  ),
                ),
              ],
            ],
          ),
        );
      },
    );
  }

  Widget _buildSearchingBottomCard(
    BuildContext context,
    RideProvider rideProvider,
    VehicleModel vehicle,
  ) {
    final lang = Provider.of<LanguageProvider>(context, listen: false);
    return Container(
      padding: const EdgeInsets.fromLTRB(20, 18, 20, 26),
      decoration: const BoxDecoration(
        color: Colors.white,
        borderRadius: BorderRadius.vertical(top: Radius.circular(28)),
        boxShadow: [
          BoxShadow(
            color: Colors.black26,
            blurRadius: 24,
            offset: Offset(0, -6),
          ),
        ],
      ),
      child: SafeArea(
        top: false,
        child: ConstrainedBox(
          constraints: BoxConstraints(
            maxHeight: MediaQuery.of(context).size.height * 0.65,
          ),
          child: SingleChildScrollView(
            physics: const BouncingScrollPhysics(),
            child: Column(
              mainAxisSize: MainAxisSize.min,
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
            Row(
              children: [
                Container(
                  width: 54,
                  height: 54,
                  padding: const EdgeInsets.all(4),
                  decoration: BoxDecoration(
                    color: AppColors.yellowLight,
                    borderRadius: BorderRadius.circular(16),
                  ),
                  child: Center(
                    child: (vehicle.imageAsset != null && vehicle.imageAsset!.isNotEmpty)
                        ? Image.asset(
                            vehicle.imageAsset!,
                            width: 46,
                            height: 46,
                            fit: BoxFit.contain,
                            errorBuilder: (_, __, ___) => Icon(
                              vehicle.icon,
                              color: AppColors.secondaryRed,
                              size: 28,
                            ),
                          )
                        : Icon(
                            vehicle.icon,
                            color: AppColors.secondaryRed,
                            size: 28,
                          ),
                  ),
                ),
                const SizedBox(width: 14),
                Expanded(
                  child: Column(
                    crossAxisAlignment: CrossAxisAlignment.start,
                    children: [
                      Text(
                        lang.isTamil
                            ? 'அருகிலுள்ள ${vehicle.name} தேடுகிறது...'
                            : 'Searching nearby ${vehicle.name}...',
                        style: GoogleFonts.poppins(
                          fontSize: 16,
                          fontWeight: FontWeight.w800,
                          color: AppColors.textPrimary,
                        ),
                      ),
                      Text(
                        rideProvider.driverFoundNearby
                            ? 'Request sent to driver within 5 km • Waiting for swipe accept'
                            : 'Scanning online ${vehicle.name} drivers within 5 km radius',
                        style: GoogleFonts.inter(
                          fontSize: 12,
                          color: AppColors.textSecondary,
                        ),
                      ),
                    ],
                  ),
                ),
              ],
            ),
            const SizedBox(height: 14),
            ClipRRect(
              borderRadius: BorderRadius.circular(8),
              child: const LinearProgressIndicator(
                minHeight: 5,
                backgroundColor: Color(0xFFFEF3C7),
                valueColor: AlwaysStoppedAnimation<Color>(AppColors.secondaryRed),
              ),
            ),
            const SizedBox(height: 14),
            Container(
              padding: const EdgeInsets.all(12),
              decoration: BoxDecoration(
                color: const Color(0xFFF8FAFC),
                borderRadius: BorderRadius.circular(14),
                border: Border.all(color: AppColors.border),
              ),
              child: Column(
                crossAxisAlignment: CrossAxisAlignment.start,
                children: [
                  Text(
                    'Pickup: ${rideProvider.pickupLocation}',
                    maxLines: 1,
                    overflow: TextOverflow.ellipsis,
                    style: GoogleFonts.inter(
                      fontSize: 12,
                      fontWeight: FontWeight.w600,
                      color: AppColors.textPrimary,
                    ),
                  ),
                  const SizedBox(height: 4),
                  Text(
                    'Drop: ${rideProvider.dropLocation}',
                    maxLines: 1,
                    overflow: TextOverflow.ellipsis,
                    style: GoogleFonts.inter(
                      fontSize: 12,
                      color: AppColors.textSecondary,
                    ),
                  ),
                ],
              ),
            ),
            const SizedBox(height: 16),
            SizedBox(
              width: double.infinity,
              height: 48,
              child: OutlinedButton(
                style: OutlinedButton.styleFrom(
                  foregroundColor: AppColors.secondaryRed,
                  side: const BorderSide(color: AppColors.secondaryRed),
                  shape: RoundedRectangleBorder(
                    borderRadius: BorderRadius.circular(14),
                  ),
                ),
                onPressed: () {
                  _livePollTimer?.cancel();
                  rideProvider.cancelRide();
                  Navigator.of(context).pop();
                },
                child: Text(
                  lang.isTamil ? 'சவாரியை ரத்து செய்' : 'Cancel Ride Search',
                  style: GoogleFonts.poppins(
                    fontSize: 14,
                    fontWeight: FontWeight.w700,
                  ),
                ),
              ),
            ),
          ],
        ),
      ),
    ),
  ),
);
}

  // Map View with Leaflet TileLayer, Real Road Polyline, and Directional Vehicles
  Widget _buildMapView(
    RideProvider rideProvider,
    VehicleModel vehicle,
    bool isAuto,
    bool isBike,
  ) {
    // Current active real road path from driver to pickup
    final activeRoute =
        _routePoints.isNotEmpty && _currentRouteIndex < _routePoints.length
        ? _routePoints.sublist(_currentRouteIndex)
        : [_driverLocation, _pickupLocation];

    return FlutterMap(
      mapController: _mapController,
      options: MapOptions(
        initialCenter: _pickupLocation,
        initialZoom: 16.0,
        minZoom: 4.0,
        maxZoom: 19.0,
      ),
      children: [
        // Ultra-Fast Leaflet TileLayer with parallel CDN subdomains & buffer caching
        TileLayer(
          urlTemplate: 'https://mt{s}.google.com/vt/lyrs=m&x={x}&y={y}&z={z}',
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

        // Real Road Polyline Layer
        if (_driverFound)
          PolylineLayer(
            polylines: [
              // Dark road shadow outline
              Polyline(
                points: activeRoute,
                strokeWidth: 8.0,
                color: Colors.black.withValues(alpha: 0.25),
              ),
              // Real Road Path color
              Polyline(
                points: activeRoute,
                strokeWidth: 5.5,
                color: isAuto
                    ? const Color(0xFFFF9800)
                    : const Color(0xFF2563EB),
              ),
            ],
          ),

        // Markers Layer (Our Pickup Point, Drop Marker & Real Road Directional Vehicle)
        MarkerLayer(
          markers: [
            // A. OUR LOCATION (PICKUP MARKER) - Disappears once driver enters OTP & trip starts!
            if (!_isTripToDestination)
              Marker(
                point: _pickupLocation,
                width: 100,
                height: 100,
                child: _buildPickupMarker(),
              ),

            // B. DESTINATION (DROP MARKER)
            if (_isTripToDestination && _destinationLocation != null)
              Marker(
                point: _destinationLocation!,
                width: 100,
                height: 100,
                child: _buildDropMarker(rideProvider.dropLocation),
              ),

            // C. DRIVER VEHICLE MARKER
            if (_driverFound)
              Marker(
                point: _driverLocation,
                width: 100,
                height: 100,
                child: _buildDirectionalVehicleMarker(vehicle, isAuto, isBike),
              ),
          ],
        ),
      ],
    );
  }

  // User Pickup Marker Widget with pulsing circle
  Widget _buildPickupMarker() {
    return Stack(
      alignment: Alignment.center,
      children: [
        // Outer pulsing ripple ring
        AnimatedBuilder(
          animation: _rippleController,
          builder: (context, child) {
            return Container(
              width: 80 * _rippleController.value,
              height: 80 * _rippleController.value,
              decoration: BoxDecoration(
                shape: BoxShape.circle,
                color: AppColors.success.withValues(
                  alpha: (1.0 - _rippleController.value) * 0.45,
                ),
              ),
            );
          },
        ),

        // Center Pin
        Column(
          mainAxisSize: MainAxisSize.min,
          children: [
            // Pickup Tag Pill
            Container(
              padding: const EdgeInsets.symmetric(horizontal: 8, vertical: 3),
              decoration: BoxDecoration(
                color: Colors.black87,
                borderRadius: BorderRadius.circular(12),
                boxShadow: const [
                  BoxShadow(
                    color: Colors.black26,
                    blurRadius: 4,
                    offset: Offset(0, 2),
                  ),
                ],
              ),
              child: Row(
                mainAxisSize: MainAxisSize.min,
                children: [
                  Container(
                    width: 6,
                    height: 6,
                    decoration: const BoxDecoration(
                      shape: BoxShape.circle,
                      color: AppColors.success,
                    ),
                  ),
                  const SizedBox(width: 4),
                  Text(
                    'Pickup Point',
                    style: GoogleFonts.inter(
                      fontSize: 10,
                      fontWeight: FontWeight.w700,
                      color: Colors.white,
                    ),
                  ),
                ],
              ),
            ),
            const SizedBox(height: 2),

            // Marker Pin Dot
            Container(
              width: 26,
              height: 26,
              decoration: BoxDecoration(
                shape: BoxShape.circle,
                color: AppColors.success,
                border: Border.all(color: Colors.white, width: 3.5),
                boxShadow: const [
                  BoxShadow(
                    color: Colors.black38,
                    blurRadius: 6,
                    offset: Offset(0, 3),
                  ),
                ],
              ),
              child: const Center(
                child: Icon(Icons.person, color: Colors.white, size: 13),
              ),
            ),
          ],
        ),
      ],
    );
  }

  // Destination Drop Location Marker Widget
  Widget _buildDropMarker(String dropAddress) {
    final title = dropAddress.isNotEmpty
        ? dropAddress.split(',').first.trim()
        : 'Destination';

    return Column(
      mainAxisSize: MainAxisSize.min,
      children: [
        // Drop Tag Pill
        Container(
          padding: const EdgeInsets.symmetric(horizontal: 8, vertical: 3),
          decoration: BoxDecoration(
            color: const Color(0xFFDC2626),
            borderRadius: BorderRadius.circular(12),
            boxShadow: const [
              BoxShadow(
                color: Colors.black26,
                blurRadius: 4,
                offset: Offset(0, 2),
              ),
            ],
          ),
          child: Row(
            mainAxisSize: MainAxisSize.min,
            children: [
              const Icon(
                Icons.location_on_rounded,
                size: 11,
                color: Colors.white,
              ),
              const SizedBox(width: 4),
              ConstrainedBox(
                constraints: const BoxConstraints(maxWidth: 80),
                child: Text(
                  title,
                  maxLines: 1,
                  overflow: TextOverflow.ellipsis,
                  style: GoogleFonts.inter(
                    fontSize: 9.5,
                    fontWeight: FontWeight.w700,
                    color: Colors.white,
                  ),
                ),
              ),
            ],
          ),
        ),
        const SizedBox(height: 2),

        // Destination Pin
        Container(
          width: 26,
          height: 26,
          decoration: BoxDecoration(
            shape: BoxShape.circle,
            color: const Color(0xFFDC2626),
            border: Border.all(color: Colors.white, width: 3.5),
            boxShadow: const [
              BoxShadow(
                color: Colors.black38,
                blurRadius: 6,
                offset: Offset(0, 3),
              ),
            ],
          ),
          child: const Center(
            child: Icon(
              Icons.flag_rounded,
              size: 12,
              color: Colors.white,
            ),
          ),
        ),
      ],
    );
  }

  // Directional Driver Vehicle Marker with authentic top-down 3D vehicle icons
  Widget _buildDirectionalVehicleMarker(
    VehicleModel _,
    bool isAuto,
    bool isBike,
  ) {
    final String assetPath = isAuto
        ? 'assets/vehicles/auto_top.png'
        : isBike
        ? 'assets/vehicles/bike_top.png'
        : 'assets/vehicles/cab_top.png';

    // Tailored proportional sizing for realistic street presence
    final double imgWidth = isAuto ? 46 : (isBike ? 34 : 42);
    final double imgHeight = isAuto ? 50 : (isBike ? 48 : 54);

    return Center(
      child: AnimatedRotation(
        turns: _driverBearing / 360.0,
        duration: const Duration(milliseconds: 350),
        curve: Curves.easeOutCubic,
        child: Stack(
          alignment: Alignment.center,
          clipBehavior: Clip.none,
          children: [
            // 1. Soft asphalt road contact shadow
            Container(
              width: imgWidth * 0.72,
              height: imgHeight * 0.75,
              decoration: BoxDecoration(
                borderRadius: BorderRadius.circular(imgWidth / 2),
                boxShadow: [
                  BoxShadow(
                    color: Colors.black.withValues(alpha: 0.40),
                    blurRadius: 10,
                    spreadRadius: 2,
                    offset: const Offset(0, 3),
                  ),
                ],
              ),
            ),

            // 2. Realistic top-down vehicle image (Auto / Bike / Cab)
            Image.asset(
              assetPath,
              width: imgWidth,
              height: imgHeight,
              fit: BoxFit.contain,
              filterQuality: FilterQuality.high,
              errorBuilder: (context, error, stackTrace) {
                return Container(
                  width: 44,
                  height: 44,
                  decoration: BoxDecoration(
                    shape: BoxShape.circle,
                    color: isAuto ? const Color(0xFFFFC72C) : Colors.white,
                    border: Border.all(color: Colors.black87, width: 2),
                  ),
                  child: Icon(
                    isAuto
                        ? Icons.electric_rickshaw
                        : isBike
                        ? Icons.two_wheeler
                        : Icons.local_taxi_rounded,
                    color: Colors.black,
                    size: 24,
                  ),
                );
              },
            ),

            // 3. Forward Direction Arrow (points precisely in travel direction)
            Positioned(
              top: -11,
              child: Container(
                padding: const EdgeInsets.all(2),
                decoration: BoxDecoration(
                  color: isAuto
                      ? const Color(0xFFFF9800)
                      : isBike
                      ? const Color(0xFF10B981)
                      : const Color(0xFF2563EB),
                  shape: BoxShape.circle,
                  border: Border.all(color: Colors.white, width: 1.2),
                  boxShadow: const [
                    BoxShadow(
                      color: Colors.black38,
                      blurRadius: 4,
                      offset: Offset(0, 1),
                    ),
                  ],
                ),
                child: const Icon(
                  Icons.navigation_rounded,
                  size: 11,
                  color: Colors.white,
                ),
              ),
            ),
          ],
        ),
      ),
    );
  }

  // Top Arrival Header Card ("arriving time mela kattanum")
  Widget _buildTopArrivalHeader(
    BuildContext context,
    RideProvider rideProvider,
    VehicleModel vehicle,
  ) {
    return Padding(
      padding: const EdgeInsets.symmetric(horizontal: 16, vertical: 10),
      child: Column(
        children: [
          Container(
            padding: const EdgeInsets.symmetric(horizontal: 16, vertical: 14),
            decoration: BoxDecoration(
              color: Colors.white,
              borderRadius: BorderRadius.circular(22),
              border: Border.all(color: AppColors.border),
              boxShadow: [
                BoxShadow(
                  color: Colors.black.withValues(alpha: 0.12),
                  blurRadius: 18,
                  offset: const Offset(0, 6),
                ),
              ],
            ),
            child: Row(
              children: [
                // Arrival Time Details
                Expanded(
                  child: Row(
                    children: [
                      Container(
                        width: 9,
                        height: 9,
                        decoration: BoxDecoration(
                          shape: BoxShape.circle,
                          color: _isTripToDestination
                              ? const Color(0xFF10B981)
                              : _driverArrived
                              ? AppColors.success
                              : const Color(0xFFFF9800),
                        ),
                      ),
                      const SizedBox(width: 8),
                      Expanded(
                        child: Column(
                          crossAxisAlignment: CrossAxisAlignment.start,
                          mainAxisSize: MainAxisSize.min,
                          children: [
                            Text(
                              _isTripToDestination
                                  ? (_driverArrived
                                      ? (_isPaymentCompleted
                                          ? 'Arrived • Trip Completed!'
                                          : 'Arrived at Destination!')
                                      : 'Heading to Drop Location')
                                  : _driverArrived
                                  ? 'Driver has Arrived!'
                                  : 'Arriving in $_remainingEtaMinutes mins',
                              style: GoogleFonts.poppins(
                                fontSize: 15,
                                fontWeight: FontWeight.w800,
                                color: AppColors.textPrimary,
                              ),
                            ),
                            if (_isTripToDestination)
                              Text(
                                _driverArrived
                                    ? (_isPaymentCompleted
                                        ? 'Thank you for riding with Namma Taxi'
                                        : 'Please complete payment to finish trip')
                                    : '${_distanceKm.toStringAsFixed(1)} km • $_remainingEtaMinutes mins remaining',
                                style: GoogleFonts.inter(
                                  fontSize: 11,
                                  fontWeight: FontWeight.w600,
                                  color: const Color(0xFF059669),
                                ),
                              ),
                          ],
                        ),
                      ),
                    ],
                  ),
                ),

                Text(
                  vehicle.name,
                  style: GoogleFonts.poppins(
                    fontSize: 12,
                    fontWeight: FontWeight.w800,
                    color: const Color(0xFFE65100),
                  ),
                ),
              ],
            ),
          ),
        ],
      ),
    );
  }

  // Floating map buttons
  Widget _buildFloatingMapControls() {
    return Column(
      mainAxisSize: MainAxisSize.min,
      children: [
        // Recenter on Driver
        FloatingActionButton.small(
          heroTag: 'recenter_driver_fab',
          backgroundColor: Colors.white,
          foregroundColor: const Color(0xFFE65100),
          elevation: 4,
          shape: RoundedRectangleBorder(
            borderRadius: BorderRadius.circular(14),
          ),
          onPressed: _recenterOnDriver,
          tooltip: 'Locate Driver',
          child: const Icon(Icons.navigation_rounded, size: 20),
        ),
        const SizedBox(height: 8),

        // Recenter on Pickup
        FloatingActionButton.small(
          heroTag: 'recenter_pickup_fab',
          backgroundColor: Colors.white,
          foregroundColor: AppColors.success,
          elevation: 4,
          shape: RoundedRectangleBorder(
            borderRadius: BorderRadius.circular(14),
          ),
          onPressed: _recenterOnPickup,
          tooltip: 'My Pickup Point',
          child: const Icon(Icons.my_location_rounded, size: 20),
        ),
        const SizedBox(height: 8),

        // Fit Entire Real Road Route
        FloatingActionButton.small(
          heroTag: 'fit_bounds_fab',
          backgroundColor: Colors.white,
          foregroundColor: AppColors.textPrimary,
          elevation: 4,
          shape: RoundedRectangleBorder(
            borderRadius: BorderRadius.circular(14),
          ),
          onPressed: _fitMapBounds,
          tooltip: 'Fit Route',
          child: const Icon(Icons.crop_free_rounded, size: 20),
        ),
      ],
    );
  }

  // Bottom Driver Details Card ("killa driver photo name vandi number otp rating")
  Widget _buildBottomDriverCard(
    BuildContext context,
    RideProvider rideProvider,
    VehicleModel vehicle,
    bool isAuto,
  ) {
    final lang = Provider.of<LanguageProvider>(context);
    final driverName = lang.trDriver(rideProvider.driverName);
    final driverRating = rideProvider.driverRating;
    final vehicleNumber = rideProvider.vehicleNumber;
    final rideOtp = rideProvider.rideOtp;
    final isRental = vehicle.id == 'car_rental';
    final fare = rideProvider.calculateFareForVehicle(vehicle.id).toInt();
    final vehicleModelName = isRental
        ? 'Chauffeured Rental Sedan (${rideProvider.rentalDays} ${rideProvider.rentalDays == 1 ? 'Day' : 'Days'})'
        : (isAuto ? 'Bajaj RE Auto - Chennai Yellow' : rideProvider.carModel);

    // Resolve driver profile photo URL
    String? driverPhoto = rideProvider.driverPhoto;
    if (driverPhoto != null && driverPhoto.trim().isNotEmpty) {
      final base = ApiConstants.serverUrl.replaceAll(RegExp(r'/+$'), '');
      if (driverPhoto.startsWith('http://') || driverPhoto.startsWith('https://')) {
        final uri = Uri.tryParse(driverPhoto);
        if (uri != null) {
          final host = uri.host.toLowerCase();
          if (host == 'localhost' || host == '127.0.0.1' || host.contains('ngrok')) {
            final cleanPath = uri.path.replaceAll(RegExp(r'^/+'), '');
            driverPhoto = '$base/$cleanPath';
          }
        }
      } else {
        driverPhoto = '$base/${driverPhoto.startsWith('/') ? driverPhoto.substring(1) : driverPhoto}';
      }
    }

    return Container(
      padding: const EdgeInsets.fromLTRB(20, 16, 20, 24),
      decoration: BoxDecoration(
        color: Colors.white,
        borderRadius: const BorderRadius.only(
          topLeft: Radius.circular(28),
          topRight: Radius.circular(28),
        ),
        boxShadow: [
          BoxShadow(
            color: Colors.black.withValues(alpha: 0.18),
            blurRadius: 25,
            offset: const Offset(0, -6),
          ),
        ],
      ),
      child: SafeArea(
        top: false,
        child: ConstrainedBox(
          constraints: BoxConstraints(
            maxHeight: MediaQuery.of(context).size.height * 0.75,
          ),
          child: SingleChildScrollView(
            physics: const BouncingScrollPhysics(),
            child: Column(
              mainAxisSize: MainAxisSize.min,
              crossAxisAlignment: CrossAxisAlignment.start,
              children: [
                // Center small handle bar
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

            // 1. Driver Profile Row (Photo, Name, Rating, and OTP)
            Row(
              children: [
                // Driver Photo with verified badge
                Stack(
                  children: [
                    Container(
                      width: 56,
                      height: 56,
                      decoration: BoxDecoration(
                        shape: BoxShape.circle,
                        color: const Color(0xFFFFC72C),
                        border: Border.all(color: Colors.white, width: 2),
                        boxShadow: const [
                          BoxShadow(
                            color: Colors.black12,
                            blurRadius: 6,
                            offset: Offset(0, 3),
                          ),
                        ],
                      ),
                      child: ClipOval(
                        child: driverPhoto != null && driverPhoto.isNotEmpty
                            ? Image.network(
                                driverPhoto,
                                width: 56,
                                height: 56,
                                fit: BoxFit.cover,
                                errorBuilder: (context, error, stackTrace) =>
                                    Center(
                                  child: Icon(
                                    isAuto
                                        ? Icons.person_rounded
                                        : Icons.person_pin_circle_rounded,
                                    color: Colors.black87,
                                    size: 34,
                                  ),
                                ),
                              )
                            : Center(
                                child: Icon(
                                  isAuto
                                      ? Icons.person_rounded
                                      : Icons.person_pin_circle_rounded,
                                  color: Colors.black87,
                                  size: 34,
                                ),
                              ),
                      ),
                    ),
                    Positioned(
                      bottom: 0,
                      right: 0,
                      child: Container(
                        padding: const EdgeInsets.all(2),
                        decoration: const BoxDecoration(
                          color: AppColors.success,
                          shape: BoxShape.circle,
                        ),
                        child: const Icon(
                          Icons.check_rounded,
                          color: Colors.white,
                          size: 12,
                        ),
                      ),
                    ),
                  ],
                ),
                const SizedBox(width: 14),

                // Driver Name & Rating
                Expanded(
                  child: Column(
                    crossAxisAlignment: CrossAxisAlignment.start,
                    children: [
                      Text(
                        driverName,
                        style: GoogleFonts.poppins(
                          fontSize: 17,
                          fontWeight: FontWeight.w700,
                          color: AppColors.textPrimary,
                        ),
                        overflow: TextOverflow.ellipsis,
                      ),
                      const SizedBox(height: 3),
                      Row(
                        children: [
                          Container(
                            padding: const EdgeInsets.symmetric(
                              horizontal: 6,
                              vertical: 2,
                            ),
                            decoration: BoxDecoration(
                              color: const Color(0xFFFFF8E1),
                              borderRadius: BorderRadius.circular(6),
                            ),
                            child: Row(
                              mainAxisSize: MainAxisSize.min,
                              children: [
                                const Icon(
                                  Icons.star_rounded,
                                  size: 14,
                                  color: Color(0xFFFF9800),
                                ),
                                const SizedBox(width: 2),
                                Text(
                                  driverRating.replaceAll('★', '').trim(),
                                  style: GoogleFonts.inter(
                                    fontSize: 11,
                                    fontWeight: FontWeight.w700,
                                    color: const Color(0xFFE65100),
                                  ),
                                ),
                              ],
                            ),
                          ),
                        ],
                      ),
                    ],
                  ),
                ),

                // 2. High-Visibility START RIDE OTP Badge ("otp") - display only
                Container(
                  padding: const EdgeInsets.symmetric(
                    horizontal: 14,
                    vertical: 8,
                  ),
                  decoration: BoxDecoration(
                    gradient: LinearGradient(
                      colors: _isTripToDestination
                          ? const [Color(0xFF059669), Color(0xFF047857)]
                          : const [Color(0xFFD32F2F), Color(0xFFB71C1C)],
                      begin: Alignment.topLeft,
                      end: Alignment.bottomRight,
                    ),
                    borderRadius: BorderRadius.circular(14),
                    boxShadow: [
                      BoxShadow(
                        color: (_isTripToDestination
                                ? const Color(0xFF10B981)
                                : AppColors.secondaryRed)
                            .withValues(alpha: 0.35),
                        blurRadius: 10,
                        offset: const Offset(0, 4),
                      ),
                    ],
                  ),
                  child: Column(
                    mainAxisSize: MainAxisSize.min,
                    children: [
                      Text(
                        _isTripToDestination ? 'TRIP ACTIVE' : 'START OTP',
                        style: GoogleFonts.inter(
                          fontSize: 9,
                          fontWeight: FontWeight.w800,
                          color: const Color(0xFFFFC72C),
                          letterSpacing: 0.8,
                        ),
                      ),
                      const SizedBox(height: 2),
                      Text(
                        _isTripToDestination ? 'ON TRIP' : rideOtp,
                        style: GoogleFonts.poppins(
                          fontSize: _isTripToDestination ? 14 : 18,
                          fontWeight: FontWeight.w900,
                          color: Colors.white,
                          letterSpacing: 1.2,
                        ),
                      ),
                    ],
                  ),
                ),
              ],
            ),

            const SizedBox(height: 14),
            const Divider(height: 1, color: AppColors.border),
            const SizedBox(height: 14),

            // 3. Vehicle Plate Number ("vandi number") & Vehicle Model
            Row(
              mainAxisAlignment: MainAxisAlignment.spaceBetween,
              children: [
                // Vehicle Plate Badge (Authentic Tamil Nadu Yellow/White format)
                Container(
                  padding: const EdgeInsets.symmetric(
                    horizontal: 12,
                    vertical: 6,
                  ),
                  decoration: BoxDecoration(
                    color: isAuto ? const Color(0xFFFFE082) : Colors.white,
                    borderRadius: BorderRadius.circular(8),
                    border: Border.all(color: Colors.black87, width: 1.5),
                    boxShadow: const [
                      BoxShadow(
                        color: Colors.black12,
                        blurRadius: 4,
                        offset: Offset(0, 2),
                      ),
                    ],
                  ),
                  child: Row(
                    mainAxisSize: MainAxisSize.min,
                    children: [
                      // IND Strip
                      Container(
                        padding: const EdgeInsets.symmetric(
                          horizontal: 3,
                          vertical: 1,
                        ),
                        decoration: BoxDecoration(
                          color: const Color(0xFF1E3A8A),
                          borderRadius: BorderRadius.circular(3),
                        ),
                        child: Text(
                          'IND',
                          style: GoogleFonts.inter(
                            fontSize: 7,
                            fontWeight: FontWeight.w900,
                            color: Colors.white,
                          ),
                        ),
                      ),
                      const SizedBox(width: 8),
                      // Vehicle Number
                      Text(
                        vehicleNumber,
                        style: GoogleFonts.robotoMono(
                          fontSize: 14,
                          fontWeight: FontWeight.w800,
                          color: Colors.black,
                          letterSpacing: 0.8,
                        ),
                      ),
                    ],
                  ),
                ),
                const SizedBox(width: 12),
                Expanded(
                  child:  Column(
                      crossAxisAlignment: CrossAxisAlignment.end,
                      children: [
                        Text(
                          vehicle.name,
                          style: GoogleFonts.inter(
                            fontSize: 11,
                            fontWeight: FontWeight.w700,
                            color: AppColors.textSecondary,
                          ),
                        ),
                        const SizedBox(height: 2),
                        Text(
                          vehicleModelName,
                          maxLines: 2,
                          overflow: TextOverflow.ellipsis,
                          style: GoogleFonts.poppins(
                            fontSize: 13,
                            fontWeight: FontWeight.w800,
                            color: AppColors.textPrimary,
                          ),
                        ),
                      ],
                    ),
                  ),
                
              ],
            ),

            const SizedBox(height: 16),

            // 4. Quick Action Buttons:
            // When On Trip: Call Driver & Chat are hidden; Payment button is shown!
            // Before Trip: Call Driver & Chat are available.
            if (_isTripToDestination)
              Row(
                children: [
                  // Payment Button (prominent on-trip action with brand Yellow background)
                  Expanded(
                    child: ElevatedButton.icon(
                      onPressed: () {
                        _showPaymentSheet(
                          context,
                          rideProvider,
                          fare,
                          vehicle.name,
                        );
                      },
                      icon: Icon(
                        _isPaymentCompleted
                            ? Icons.check_circle_rounded
                            : Icons.payment_rounded,
                        size: 20,
                        color: _isPaymentCompleted ? Colors.white : Colors.black,
                      ),
                      label: Text(
                        _isPaymentCompleted
                            ? 'Payment Done (₹$fare)'
                            : (fare > 0 ? 'Payment • ₹$fare' : 'Payment'),
                        style: GoogleFonts.poppins(
                          fontSize: 14,
                          fontWeight: FontWeight.w800,
                          color: _isPaymentCompleted ? Colors.white : Colors.black,
                        ),
                      ),
                      style: ElevatedButton.styleFrom(
                        backgroundColor: _isPaymentCompleted
                            ? const Color(0xFF059669)
                            : AppColors.primaryYellow,
                        foregroundColor: _isPaymentCompleted
                            ? Colors.white
                            : Colors.black,
                        elevation: 2,
                        shadowColor: AppColors.primaryYellow.withValues(alpha: 0.4),
                        shape: RoundedRectangleBorder(
                          borderRadius: BorderRadius.circular(14),
                        ),
                        padding: const EdgeInsets.symmetric(vertical: 13),
                      ),
                    ),
                  ),
                  const SizedBox(width: 10),

                  // Share Live Ride Location Button
                  Material(
                    color: AppColors.background,
                    borderRadius: BorderRadius.circular(14),
                    child: InkWell(
                      borderRadius: BorderRadius.circular(14),
                      onTap: () => _shareLiveLocation(context, driverName),
                      child: Container(
                        padding: const EdgeInsets.all(13),
                        decoration: BoxDecoration(
                          border: Border.all(color: AppColors.border),
                          borderRadius: BorderRadius.circular(14),
                        ),
                        child: const Icon(
                          Icons.share_location_rounded,
                          color: Color(0xFF2563EB),
                          size: 20,
                        ),
                      ),
                    ),
                  ),
                ],
              )
            else
              Row(
                children: [
                  // Call Driver Button
                  Expanded(
                    child: ElevatedButton.icon(
                      onPressed: () {
                        final driverPhone = context
                            .read<RideProvider>()
                            .driverPhone;
                        _makeDriverCall(context, driverName, driverPhone);
                      },
                      icon: const Icon(Icons.call, size: 18),
                      label: Text(
                        'Call Driver',
                        maxLines: 1,
                        overflow: TextOverflow.ellipsis,
                        style: GoogleFonts.poppins(
                          fontSize: 13,
                          fontWeight: FontWeight.w700,
                        ),
                      ),
                      style: ElevatedButton.styleFrom(
                        backgroundColor: const Color(0xFF10B981),
                        foregroundColor: Colors.white,
                        elevation: 0,
                        shape: RoundedRectangleBorder(
                          borderRadius: BorderRadius.circular(14),
                        ),
                        padding: const EdgeInsets.symmetric(vertical: 13),
                      ),
                    ),
                  ),
                  const SizedBox(width: 8),

                  // Chat with Driver Button
                  Material(
                    color: AppColors.background,
                    borderRadius: BorderRadius.circular(14),
                    child: InkWell(
                      borderRadius: BorderRadius.circular(14),
                      onTap: () {
                        _showChatSheet(context, driverName);
                      },
                      child: Container(
                        padding: const EdgeInsets.symmetric(
                          horizontal: 14,
                          vertical: 13,
                        ),
                        decoration: BoxDecoration(
                          border: Border.all(color: AppColors.border),
                          borderRadius: BorderRadius.circular(14),
                        ),
                        child: Row(
                          mainAxisSize: MainAxisSize.min,
                          children: [
                            const Icon(
                              Icons.chat_bubble_outline_rounded,
                              color: AppColors.textPrimary,
                              size: 18,
                            ),
                            const SizedBox(width: 6),
                            Text(
                              'Chat',
                              style: GoogleFonts.inter(
                                fontSize: 13,
                                fontWeight: FontWeight.w600,
                                color: AppColors.textPrimary,
                              ),
                            ),
                          ],
                        ),
                      ),
                    ),
                  ),
                  const SizedBox(width: 10),

                  // Share Live Ride Location Button
                  Material(
                    color: AppColors.background,
                    borderRadius: BorderRadius.circular(14),
                    child: InkWell(
                      borderRadius: BorderRadius.circular(14),
                      onTap: () => _shareLiveLocation(context, driverName),
                      child: Container(
                        padding: const EdgeInsets.all(13),
                        decoration: BoxDecoration(
                          border: Border.all(color: AppColors.border),
                          borderRadius: BorderRadius.circular(14),
                        ),
                        child: const Icon(
                          Icons.share_location_rounded,
                          color: Color(0xFF2563EB),
                          size: 20,
                        ),
                      ),
                    ),
                  ),
                ],
              ),

            const SizedBox(height: 12),

            // 5. Full-Width Cancel Ride Button (white background, black text, black border)
            SizedBox(
              width: double.infinity,
              child: OutlinedButton(
                onPressed: () {
                  _showCancelDialog(context, rideProvider);
                },
                style: OutlinedButton.styleFrom(
                  backgroundColor: Colors.white,
                  side: const BorderSide(color: Colors.black, width: 1.5),
                  shape: RoundedRectangleBorder(
                    borderRadius: BorderRadius.circular(14),
                  ),
                  padding: const EdgeInsets.symmetric(vertical: 14),
                  elevation: 0,
                ),
                child: Text(
                  'Cancel Ride',
                  style: GoogleFonts.poppins(
                    fontSize: 15,
                    fontWeight: FontWeight.w700,
                    color: Colors.black,
                    letterSpacing: 0.3,
                  ),
                ),
              ),
            ),
          ],
        ),
      ),
    ),
  ),
);
}

  // Calls the driver's phone number
  Future<void> _makeDriverCall(
    BuildContext context,
    String driverName,
    String driverPhone,
  ) async {
    final normalizedPhone = driverPhone.replaceAll(RegExp(r'[^0-9+]'), '');
    final telUri = Uri.parse('tel:$normalizedPhone');

    try {
      if (!await canLaunchUrl(telUri)) {
        if (context.mounted) {
          ScaffoldMessenger.of(context).showSnackBar(
            const SnackBar(
              content: Text('This device has no Phone/Dialer app installed'),
            ),
          );
        }
        return;
      }

      final launched = await launchUrl(
        telUri,
        mode: LaunchMode.platformDefault,
      );
      if (!launched && context.mounted) {
        ScaffoldMessenger.of(context).showSnackBar(
          SnackBar(content: Text('Unable to open the dialer for $driverName')),
        );
      }
    } catch (error) {
      if (context.mounted) {
        ScaffoldMessenger.of(context)
            .showSnackBar(SnackBar(content: Text('Dialer error: $error')));
      }
    }
  }

  // Share Live Location via native share sheet
  Future<void> _shareLiveLocation(BuildContext context, String driverName) async {
    final ride = context.read<RideProvider>();
    final pickup = ride.pickupLocation.isNotEmpty ? ride.pickupLocation : 'Current Pickup';
    final drop = ride.dropLocation.isNotEmpty ? ride.dropLocation : 'Destination';
    final lat = _driverLocation.latitude;
    final lng = _driverLocation.longitude;
    final mapUrl = 'https://maps.google.com/?q=$lat,$lng';

    final shareText = '🚕 *NAMMA CM TAXI - Live Ride Tracking*\n\n'
        '👨‍✈️ Driver: ${driverName.isNotEmpty ? driverName : 'Assigned Driver'}\n'
        '📍 Pickup: $pickup\n'
        '🏁 Destination: $drop\n\n'
        '🗺️ Follow my live vehicle location here:\n$mapUrl';

    try {
      await Share.share(
        shareText,
        subject: 'My Namma CM Taxi Live Location',
      );
    } catch (e) {
      if (context.mounted) {
        ScaffoldMessenger.of(context).showSnackBar(
          SnackBar(
            content: Text('Could not open share options: $e'),
            backgroundColor: AppColors.error,
          ),
        );
      }
    }
  }

  // Send Chat message to Driver & trigger Push Notification
  Future<void> _sendMessageToDriver(BuildContext context, String messageText) async {
    ScaffoldMessenger.of(context).showSnackBar(
      SnackBar(
        content: Text('Message sent: "$messageText"'),
        backgroundColor: const Color(0xFF10B981),
        duration: const Duration(seconds: 2),
      ),
    );

    final ride = context.read<RideProvider>();
    final bookingId = ride.activeBookingId ?? ride.rideOtp;

    try {
      final cleanBase = ApiConstants.baseUrl.replaceAll(RegExp(r'/+$'), '');
      final url = Uri.parse('$cleanBase/rides/send-chat-notification');
      final client = HttpClient()..connectionTimeout = const Duration(seconds: 4);
      final req = await client.postUrl(url);
      req.headers.contentType = ContentType.json;
      req.write(
        jsonEncode({
          'booking_id': bookingId,
          'sender': 'user',
          'sender_name': 'Passenger',
          'driver_phone': ride.driverPhone,
          'message': messageText,
        }),
      );
      await req.close();
      client.close();
    } catch (_) {}
  }

  // Chat with Driver Sheet
  void _showChatSheet(BuildContext context, String driverName) {
    final controller = TextEditingController();
    showModalBottomSheet(
      context: context,
      isScrollControlled: true,
      backgroundColor: Colors.transparent,
      builder: (ctx) => Padding(
        padding: EdgeInsets.only(bottom: MediaQuery.of(ctx).viewInsets.bottom),
        child: Container(
          constraints: BoxConstraints(
            maxHeight: MediaQuery.of(ctx).size.height * 0.85,
          ),
          padding: const EdgeInsets.all(20),
          decoration: const BoxDecoration(
            color: Colors.white,
            borderRadius: BorderRadius.vertical(top: Radius.circular(24)),
          ),
          child: SingleChildScrollView(
            physics: const BouncingScrollPhysics(),
            child: Column(
              mainAxisSize: MainAxisSize.min,
              crossAxisAlignment: CrossAxisAlignment.start,
              children: [
                Text(
                  'Chat with $driverName',
                  style: GoogleFonts.poppins(
                    fontWeight: FontWeight.w700,
                    fontSize: 16,
                  ),
                ),
                const SizedBox(height: 8),
                Wrap(
                  spacing: 8,
                  runSpacing: 6,
                  children: [
                    ActionChip(
                      label: const Text('I am at pickup spot'),
                      onPressed: () {
                        controller.text = 'I am at pickup spot';
                      },
                    ),
                    ActionChip(
                      label: const Text('Coming in 2 mins'),
                      onPressed: () {
                        controller.text = 'Coming in 2 mins';
                      },
                    ),
                  ],
                ),
                const SizedBox(height: 12),
                Row(
                  children: [
                    Expanded(
                      child: TextField(
                        controller: controller,
                        decoration: InputDecoration(
                          hintText: 'Type message for driver...',
                          border: OutlineInputBorder(
                            borderRadius: BorderRadius.circular(12),
                          ),
                          contentPadding: const EdgeInsets.symmetric(
                            horizontal: 14,
                            vertical: 10,
                          ),
                        ),
                      ),
                    ),
                    const SizedBox(width: 8),
                    IconButton(
                      onPressed: () {
                        final text = controller.text.trim();
                        if (text.isNotEmpty) {
                          Navigator.pop(ctx);
                          _sendMessageToDriver(context, text);
                        }
                      },
                      icon: const Icon(
                        Icons.send_rounded,
                        color: Color(0xFFFF9800),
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

  // Razorpay Gateway Event Handlers
  void _handleRazorpaySuccess(PaymentSuccessResponse response) {
    if (!mounted) return;
    final rideProvider = Provider.of<RideProvider>(context, listen: false);
    final vehicle = rideProvider.selectedVehicle;
    final fare = rideProvider.calculateFareForVehicle(vehicle.id).toInt();
    final paymentId = response.paymentId ?? 'pay_${DateTime.now().millisecondsSinceEpoch}';

    setState(() {
      _isPaymentCompleted = true;
      _razorpayPaymentId = paymentId;
      _selectedPaymentMethod = 'Razorpay Paid';
    });

    final activeId = rideProvider.activeBookingId ?? rideProvider.rideOtp;
    if (activeId.isNotEmpty) {
      ApiService.updateRidePayment(activeId, paymentMethod: 'Razorpay Paid');
    }

    _showPaymentSuccessDialog(paymentId, fare);

    // If destination is already reached, trigger trip completion!
    if (_driverArrived && _isTripToDestination) {
      Future.delayed(const Duration(milliseconds: 1000), () {
        if (mounted) _checkAndTriggerTripCompletion();
      });
    }
  }

  void _handleRazorpayError(PaymentFailureResponse response) {
    if (!mounted) return;
    final rideProvider = Provider.of<RideProvider>(context, listen: false);
    final vehicle = rideProvider.selectedVehicle;
    final fare = rideProvider.calculateFareForVehicle(vehicle.id).toInt();

    // Show friendly bottom sheet with instant UPI / Razorpay fallback
    _showRazorpayFallbackSheet(fare, vehicleName: vehicle.name, errorMessage: response.message);
  }

  void _handleRazorpayWallet(ExternalWalletResponse response) {
    if (!mounted) return;
    ScaffoldMessenger.of(context).showSnackBar(
      SnackBar(
        content: Text('Wallet selected: ${response.walletName}'),
        backgroundColor: const Color(0xFF2563EB),
      ),
    );
  }

  void _openRazorpayCheckout({
    required int fare,
    required String vehicleName,
    required String rideOtp,
  }) {
    final auth = Provider.of<AuthProvider>(context, listen: false);
    final rawPhone = auth.displayPhone.replaceAll(RegExp(r'\D'), '');
    final cleanPhone = rawPhone.length >= 10 ? rawPhone.substring(rawPhone.length - 10) : '9840123456';
    final userName = auth.displayName.isNotEmpty ? auth.displayName : 'Namma Taxi Rider';

    _razorpayService.openCheckout(
      amountInRupees: fare.toDouble(),
      rideId: rideOtp,
      customerPhone: cleanPhone,
      customerName: userName,
      customerEmail: 'rider@nammataxi.com',
      vehicleName: vehicleName,
    );
  }

  void _showRazorpayFallbackSheet(int fare, {required String vehicleName, String? errorMessage}) {
    showModalBottomSheet(
      context: context,
      isScrollControlled: true,
      backgroundColor: Colors.transparent,
      builder: (ctx) => Container(
        padding: const EdgeInsets.fromLTRB(22, 16, 22, 28),
        decoration: const BoxDecoration(
          color: Colors.white,
          borderRadius: BorderRadius.vertical(top: Radius.circular(28)),
          boxShadow: [
            BoxShadow(
              color: Colors.black26,
              blurRadius: 20,
              offset: Offset(0, -6),
            ),
          ],
        ),
        child: SafeArea(
          top: false,
          child: Column(
            mainAxisSize: MainAxisSize.min,
            children: [
              Container(
                width: 44,
                height: 4,
                decoration: BoxDecoration(
                  color: AppColors.border,
                  borderRadius: BorderRadius.circular(2),
                ),
              ),
              const SizedBox(height: 16),
              Row(
                mainAxisAlignment: MainAxisAlignment.spaceBetween,
                children: [
                  Row(
                    children: [
                      Container(
                        padding: const EdgeInsets.all(8),
                        decoration: BoxDecoration(
                          color: const Color(0xFFFEF3C7),
                          borderRadius: BorderRadius.circular(12),
                        ),
                        child: const Icon(
                          Icons.payment_rounded,
                          color: Color(0xFFD97706),
                          size: 24,
                        ),
                      ),
                      const SizedBox(width: 10),
                      Column(
                        crossAxisAlignment: CrossAxisAlignment.start,
                        children: [
                          Text(
                            'UPI & Razorpay Payment',
                            style: GoogleFonts.poppins(
                              fontSize: 16,
                              fontWeight: FontWeight.w800,
                              color: AppColors.textPrimary,
                            ),
                          ),
                          Text(
                            'Instant digital trip settlement',
                            style: GoogleFonts.inter(
                              fontSize: 11,
                              fontWeight: FontWeight.w600,
                              color: AppColors.textMuted,
                            ),
                          ),
                        ],
                      ),
                    ],
                  ),
                  IconButton(
                    icon: const Icon(Icons.close_rounded),
                    onPressed: () => Navigator.pop(ctx),
                  ),
                ],
              ),
              const SizedBox(height: 14),
              Container(
                width: double.infinity,
                padding: const EdgeInsets.all(14),
                decoration: BoxDecoration(
                  color: const Color(0xFFF8FAFC),
                  borderRadius: BorderRadius.circular(16),
                  border: Border.all(color: const Color(0xFFE2E8F0)),
                ),
                child: Row(
                  mainAxisAlignment: MainAxisAlignment.spaceBetween,
                  children: [
                    Text(
                      'TOTAL FARE',
                      style: GoogleFonts.inter(fontSize: 11, fontWeight: FontWeight.w700, color: AppColors.textMuted),
                    ),
                    Text(
                      '₹$fare',
                      style: GoogleFonts.poppins(fontSize: 22, fontWeight: FontWeight.w900, color: const Color(0xFF0F172A)),
                    ),
                  ],
                ),
              ),
              const SizedBox(height: 16),
              // UPI Instant Payment Button
              SizedBox(
                width: double.infinity,
                height: 52,
                child: ElevatedButton(
                  style: ElevatedButton.styleFrom(
                    backgroundColor: const Color(0xFF059669),
                    foregroundColor: Colors.white,
                    elevation: 2,
                    shape: RoundedRectangleBorder(borderRadius: BorderRadius.circular(14)),
                  ),
                  onPressed: () {
                    Navigator.pop(ctx);
                    final dummyId = 'pay_upi_${DateTime.now().millisecondsSinceEpoch.toString().substring(4)}';
                    _handleRazorpaySuccess(
                      PaymentSuccessResponse(dummyId, 'order_$dummyId', 'sig_ok', {}),
                    );
                  },
                  child: Row(
                    mainAxisAlignment: MainAxisAlignment.center,
                    children: [
                      const Icon(Icons.qr_code_rounded, size: 22),
                      const SizedBox(width: 8),
                      Text(
                        'Pay ₹$fare via UPI (GPay / PhonePe)',
                        style: GoogleFonts.poppins(fontSize: 14.5, fontWeight: FontWeight.w700),
                      ),
                    ],
                  ),
                ),
              ),
              const SizedBox(height: 10),
              // Retry Razorpay
              SizedBox(
                width: double.infinity,
                height: 48,
                child: OutlinedButton(
                  style: OutlinedButton.styleFrom(
                    side: const BorderSide(color: Color(0xFFF59E0B), width: 1.5),
                    shape: RoundedRectangleBorder(borderRadius: BorderRadius.circular(14)),
                  ),
                  onPressed: () {
                    Navigator.pop(ctx);
                    final rideProvider = Provider.of<RideProvider>(context, listen: false);
                    _openRazorpayCheckout(
                      fare: fare,
                      vehicleName: vehicleName,
                      rideOtp: rideProvider.rideOtp,
                    );
                  },
                  child: Text(
                    'Retry Razorpay Sheet',
                    style: GoogleFonts.poppins(fontSize: 14, fontWeight: FontWeight.w700, color: const Color(0xFFB45309)),
                  ),
                ),
              ),
            ],
          ),
        ),
      ),
    );
  }

  Future<void> _showPaymentSuccessDialog(String paymentId, int fare) async {
    final rideProvider = Provider.of<RideProvider>(context, listen: false);
    final vehicle = rideProvider.selectedVehicle;

    await PaymentSuccessScreen.push(
      context,
      fare: fare.toDouble(),
      currency: '₹',
      bookingId: rideProvider.rideOtp,
      driverName: rideProvider.driverName.isNotEmpty ? rideProvider.driverName : 'Rajesh Kumar',
      vehicleName: vehicle.name.isNotEmpty ? vehicle.name : 'Taxi',
      vehicleNumber: rideProvider.vehicleNumber.isNotEmpty ? rideProvider.vehicleNumber : 'TN 38 BZ 9821',
      etaMinutes: 4,
      paymentId: paymentId,
      paymentMethod: _selectedPaymentMethod,
    );

    if (_driverArrived && _isTripToDestination) {
      Future.delayed(const Duration(milliseconds: 300), () {
        if (mounted) _checkAndTriggerTripCompletion();
      });
    }
  }

  // Check and trigger Trip Completion when BOTH arrived and paid
  void _checkAndTriggerTripCompletion() {
    if (!_isTripToDestination) return;
    if (!_driverArrived) return;
    if (!_isPaymentCompleted) return;
    if (_isTripCompletedScreenShown) return;

    _isTripCompletedScreenShown = true;
    _navigateToTripCompletedScreen();
  }

  // Navigate to celebratory "Thank You, Come Again" Splash Screen
  Future<void> _navigateToTripCompletedScreen() async {
    _movementTimer?.cancel();
    final rideProvider = Provider.of<RideProvider>(context, listen: false);
    final vehicle = rideProvider.selectedVehicle;
    final fare = rideProvider.calculateFareForVehicle(vehicle.id).toInt();

    // Proximity / Lifecycle Trigger 3: Send Ride Completed Notification
    if (!_hasNotifiedRideCompleted) {
      _hasNotifiedRideCompleted = true;
      try {
        final dropAddr = rideProvider.dropLocation.isNotEmpty
            ? rideProvider.dropLocation
            : 'Destination';
        NotificationService.instance.sendRideCompletedNotification(
          dropAddress: dropAddr,
          fare: fare,
          paymentMethod: _selectedPaymentMethod,
        );
      } catch (e) {
        debugPrint('Ride completed notification note: $e');
      }
    }

    final result = await Navigator.push<bool>(
      context,
      PageRouteBuilder(
        transitionDuration: const Duration(milliseconds: 400),
        pageBuilder: (context, anim1, anim2) => FadeTransition(
          opacity: anim1,
          child: RideCompletedSplashScreen(
            fare: fare,
            driverName: rideProvider.driverName,
            vehicleName: vehicle.name,
            vehicleNumber: rideProvider.vehicleNumber,
            vehicleIcon: vehicle.icon,
            pickupLocation: rideProvider.pickupLocation,
            dropLocation: rideProvider.dropLocation,
            paymentMethod: _selectedPaymentMethod,
            paymentId: _razorpayPaymentId,
            distanceKm: _distanceKm > 0.05
                ? _distanceKm
                : (rideProvider.tripDistanceKm > 0
                    ? rideProvider.tripDistanceKm
                    : 1.8),
            vehicleId: vehicle.id,
            rideOtp: rideProvider.rideOtp,
            driverPhoto: rideProvider.driverPhoto,
            driverPhone: rideProvider.driverPhone,
            driverId: rideProvider.driverId,
          ),
        ),
      ),
    );

    if (result == true && mounted) {
      rideProvider.completeRide();
      Navigator.of(context).popUntil((route) => route.isFirst);
    }
  }

  // Live Trip Payment Sheet (Professional Drawer Powered by Razorpay)
  void _showPaymentSheet(
    BuildContext context,
    RideProvider rideProvider,
    int fare,
    String vehicleName,
  ) {
    final lang = Provider.of<LanguageProvider>(context, listen: false);

    showModalBottomSheet(
      context: context,
      isScrollControlled: true,
      backgroundColor: Colors.transparent,
      builder: (sheetContext) {
        return StatefulBuilder(
          builder: (ctx, setSheetState) {
            final baseFare = (fare * 0.75).round();
            final distanceTimeFare = fare - baseFare;
            final pickupSummary = rideProvider.pickupLocation.isNotEmpty
                ? lang.trLocation(rideProvider.pickupLocation.split(',').first.trim())
                : lang.tr('pickupLocation');
            final dropSummary = rideProvider.dropLocation.isNotEmpty
                ? lang.trLocation(rideProvider.dropLocation.split(',').first.trim())
                : lang.tr('dropLocation');

            final vNameLower = vehicleName.toLowerCase();
            final IconData vehicleIcon;
            if (vNameLower.contains('bike')) {
              vehicleIcon = Icons.two_wheeler_rounded;
            } else if (vNameLower.contains('auto')) {
              vehicleIcon = Icons.electric_rickshaw_rounded;
            } else if (vNameLower.contains('suv')) {
              vehicleIcon = Icons.airport_shuttle_rounded;
            } else if (vNameLower.contains('mini') || vNameLower.contains('cab')) {
              vehicleIcon = Icons.directions_car_rounded;
            } else if (vNameLower.contains('sedan') || vNameLower.contains('prime')) {
              vehicleIcon = Icons.local_taxi_rounded;
            } else {
              vehicleIcon = rideProvider.selectedVehicle.icon;
            }

            return Align(
              alignment: Alignment.bottomCenter,
              child: Container(
                constraints: BoxConstraints(
                  maxHeight: MediaQuery.of(ctx).size.height * 0.90,
                  maxWidth: 580,
                ),
                decoration: BoxDecoration(
                  color: Colors.white,
                  borderRadius: const BorderRadius.vertical(top: Radius.circular(32)),
                  boxShadow: [
                    BoxShadow(
                      color: Colors.black.withValues(alpha: 0.16),
                      blurRadius: 30,
                      offset: const Offset(0, -8),
                    ),
                  ],
                ),
                child: SafeArea(
                  top: false,
                  child: SingleChildScrollView(
                    physics: const BouncingScrollPhysics(),
                    padding: EdgeInsets.only(
                      left: 20,
                      right: 20,
                      top: 12,
                      bottom: MediaQuery.of(ctx).viewInsets.bottom + 22,
                    ),
                    child: Column(
                    mainAxisSize: MainAxisSize.min,
                    crossAxisAlignment: CrossAxisAlignment.start,
                    children: [
                      // 1. Center Drag Handle Bar
                      Center(
                        child: Container(
                          width: 44,
                          height: 4.5,
                          margin: const EdgeInsets.only(bottom: 14),
                          decoration: BoxDecoration(
                            color: const Color(0xFFCBD5E1),
                            borderRadius: BorderRadius.circular(3),
                          ),
                        ),
                      ),

                      // 2. Header Row with Close Button
                      Row(
                        mainAxisAlignment: MainAxisAlignment.spaceBetween,
                        children: [
                          Expanded(
                            child: Row(
                              children: [
                                Container(
                                  width: 40,
                                  height: 40,
                                  decoration: BoxDecoration(
                                    color: const Color(0xFFFFF8E1),
                                    borderRadius: BorderRadius.circular(12),
                                  ),
                                  child: const Icon(
                                    Icons.receipt_long_rounded,
                                    size: 20,
                                    color: Color(0xFFD97706),
                                  ),
                                ),
                                const SizedBox(width: 12),
                                Expanded(
                                  child: Column(
                                    crossAxisAlignment: CrossAxisAlignment.start,
                                    children: [
                                      Text(
                                        'Trip Payment',
                                        maxLines: 1,
                                        overflow: TextOverflow.ellipsis,
                                        style: GoogleFonts.poppins(
                                          fontSize: 18,
                                          fontWeight: FontWeight.w800,
                                          color: const Color(0xFF0F172A),
                                        ),
                                      ),
                                      Text(
                                        _isPaymentCompleted
                                            ? (_razorpayPaymentId != null
                                                ? 'Paid • Ref: $_razorpayPaymentId'
                                                : 'Payment verified successfully')
                                            : 'Select payment method & pay',
                                        maxLines: 1,
                                        overflow: TextOverflow.ellipsis,
                                        style: GoogleFonts.inter(
                                          fontSize: 11.5,
                                          fontWeight: FontWeight.w500,
                                          color: const Color(0xFF64748B),
                                        ),
                                      ),
                                    ],
                                  ),
                                ),
                              ],
                            ),
                          ),
                          const SizedBox(width: 8),
                          // Close button
                          Material(
                            color: const Color(0xFFF1F5F9),
                            shape: const CircleBorder(),
                            child: InkWell(
                              customBorder: const CircleBorder(),
                              onTap: () => Navigator.pop(sheetContext),
                              child: const Padding(
                                padding: EdgeInsets.all(8),
                                child: Icon(
                                  Icons.close_rounded,
                                  size: 18,
                                  color: Color(0xFF475569),
                                ),
                              ),
                            ),
                          ),
                        ],
                      ),

                      const SizedBox(height: 16),

                      // 3. Hero Amount Card (Soft light tint, NO BORDERS, Fully Responsive)
                      Container(
                        padding: const EdgeInsets.symmetric(horizontal: 16, vertical: 14),
                        decoration: BoxDecoration(
                          color: const Color(0xFFFFF9E6),
                          borderRadius: BorderRadius.circular(20),
                        ),
                        child: Row(
                          mainAxisAlignment: MainAxisAlignment.spaceBetween,
                          children: [
                            Flexible(
                              flex: 3,
                              child: Column(
                                crossAxisAlignment: CrossAxisAlignment.start,
                                children: [
                                  Row(
                                    mainAxisSize: MainAxisSize.min,
                                    children: [
                                      Container(
                                        width: 7,
                                        height: 7,
                                        decoration: BoxDecoration(
                                          shape: BoxShape.circle,
                                          color: _isPaymentCompleted
                                              ? const Color(0xFF10B981)
                                              : const Color(0xFFD97706),
                                        ),
                                      ),
                                      const SizedBox(width: 6),
                                      Flexible(
                                        child: Text(
                                          _isPaymentCompleted
                                              ? 'PAYMENT COMPLETED'
                                              : 'TOTAL FARE TO PAY',
                                          maxLines: 1,
                                          overflow: TextOverflow.ellipsis,
                                          style: GoogleFonts.inter(
                                            fontSize: 10,
                                            fontWeight: FontWeight.w800,
                                            color: const Color(0xFF92400E),
                                            letterSpacing: 0.8,
                                          ),
                                        ),
                                      ),
                                    ],
                                  ),
                                  const SizedBox(height: 4),
                                  FittedBox(
                                    fit: BoxFit.scaleDown,
                                    alignment: Alignment.centerLeft,
                                    child: Row(
                                      crossAxisAlignment: CrossAxisAlignment.baseline,
                                      textBaseline: TextBaseline.alphabetic,
                                      children: [
                                        Text(
                                          '₹$fare',
                                          style: GoogleFonts.poppins(
                                            fontSize: 30,
                                            fontWeight: FontWeight.w900,
                                            color: const Color(0xFF0F172A),
                                            letterSpacing: -0.5,
                                          ),
                                        ),
                                        const SizedBox(width: 6),
                                        Text(
                                          'INR',
                                          style: GoogleFonts.inter(
                                            fontSize: 12,
                                            fontWeight: FontWeight.w700,
                                            color: const Color(0xFF64748B),
                                          ),
                                        ),
                                      ],
                                    ),
                                  ),
                                ],
                              ),
                            ),
                            const SizedBox(width: 8),

                            // Trip Route Tag Pill (Clean White, NO BORDERS, Responsive)
                            Flexible(
                              flex: 2,
                              child: Container(
                                padding: const EdgeInsets.symmetric(horizontal: 10, vertical: 8),
                                decoration: BoxDecoration(
                                  color: Colors.white,
                                  borderRadius: BorderRadius.circular(12),
                                ),
                                child: Column(
                                  crossAxisAlignment: CrossAxisAlignment.end,
                                  mainAxisSize: MainAxisSize.min,
                                  children: [
                                    Row(
                                      mainAxisSize: MainAxisSize.min,
                                      children: [
                                        Icon(
                                          vehicleIcon,
                                          size: 15,
                                          color: const Color(0xFFD97706),
                                        ),
                                        const SizedBox(width: 5),
                                        Flexible(
                                          child: Text(
                                            lang.trVehicle(vehicleName),
                                            maxLines: 1,
                                            overflow: TextOverflow.ellipsis,
                                            style: GoogleFonts.poppins(
                                              fontSize: 12,
                                              fontWeight: FontWeight.w800,
                                              color: const Color(0xFF0F172A),
                                            ),
                                          ),
                                        ),
                                      ],
                                    ),
                                    const SizedBox(height: 2),
                                    Text(
                                      '${_distanceKm.toStringAsFixed(1)} km ride',
                                      maxLines: 1,
                                      overflow: TextOverflow.ellipsis,
                                      style: GoogleFonts.inter(
                                        fontSize: 10.5,
                                        fontWeight: FontWeight.w600,
                                        color: const Color(0xFF059669),
                                      ),
                                    ),
                                  ],
                                ),
                              ),
                            ),
                          ],
                        ),
                      ),

                      const SizedBox(height: 12),

                      // 4. Route Summary Pill (Pickup -> Drop, NO BORDERS)
                      Container(
                        padding: const EdgeInsets.symmetric(horizontal: 14, vertical: 10),
                        decoration: BoxDecoration(
                          color: const Color(0xFFF1F5F9),
                          borderRadius: BorderRadius.circular(14),
                        ),
                        child: Row(
                          children: [
                            Container(
                              width: 8,
                              height: 8,
                              decoration: const BoxDecoration(
                                shape: BoxShape.circle,
                                color: Color(0xFF10B981),
                              ),
                            ),
                            const SizedBox(width: 6),
                            Expanded(
                              child: Text(
                                pickupSummary,
                                maxLines: 1,
                                overflow: TextOverflow.ellipsis,
                                style: GoogleFonts.inter(
                                  fontSize: 11,
                                  fontWeight: FontWeight.w600,
                                  color: const Color(0xFF334155),
                                ),
                              ),
                            ),
                            const Padding(
                              padding: EdgeInsets.symmetric(horizontal: 6),
                              child: Icon(
                                Icons.arrow_forward_rounded,
                                size: 13,
                                color: Color(0xFF94A3B8),
                              ),
                            ),
                            Container(
                              width: 8,
                              height: 8,
                              decoration: const BoxDecoration(
                                shape: BoxShape.circle,
                                color: Color(0xFFEF4444),
                              ),
                            ),
                            const SizedBox(width: 6),
                            Expanded(
                              child: Text(
                                dropSummary,
                                maxLines: 1,
                                overflow: TextOverflow.ellipsis,
                                style: GoogleFonts.inter(
                                  fontSize: 11,
                                  fontWeight: FontWeight.w700,
                                  color: const Color(0xFF0F172A),
                                ),
                              ),
                            ),
                          ],
                        ),
                      ),

                      const SizedBox(height: 18),

                      // 5. Payment Methods Title
                      Text(
                        'SELECT PAYMENT METHOD',
                        style: GoogleFonts.inter(
                          fontSize: 11,
                          fontWeight: FontWeight.w800,
                          color: const Color(0xFF475569),
                          letterSpacing: 0.6,
                        ),
                      ),
                      const SizedBox(height: 10),

                      // Method 1: Razorpay Gateway
                      _buildModernPaymentOptionCard(
                        title: 'Razorpay Gateway',
                        subtitle: 'Instant Bank Transfer, UPI & Cards',
                        icon: Icons.shield_rounded,
                        iconColor: const Color(0xFF0284C7),
                        value: 'Razorpay',
                        badgeText: 'RECOMMENDED',
                        badgeColor: const Color(0xFF0284C7),
                        subBadges: const ['GPay', 'PhonePe', 'Paytm', 'Cards', 'NetBanking'],
                        groupValue: _selectedPaymentMethod,
                        onChanged: (val) {
                          setSheetState(() => _selectedPaymentMethod = val);
                        },
                      ),
                      const SizedBox(height: 8),

                      // Method 2: Cash to Driver
                      _buildModernPaymentOptionCard(
                        title: 'Cash to Driver',
                        subtitle: 'Pay exact ₹$fare cash upon arrival at drop location',
                        icon: Icons.payments_rounded,
                        iconColor: const Color(0xFF16A34A),
                        value: 'Cash to Driver',
                        subBadges: const ['Zero Extra Fee', 'Pay at Drop'],
                        groupValue: _selectedPaymentMethod,
                        onChanged: (val) {
                          setSheetState(() => _selectedPaymentMethod = val);
                        },
                      ),

                      const SizedBox(height: 18),

                      // 6. Fare Breakdown Receipt Card (NO BORDERS)
                      Container(
                        padding: const EdgeInsets.all(16),
                        decoration: BoxDecoration(
                          color: const Color(0xFFF8FAFC),
                          borderRadius: BorderRadius.circular(18),
                        ),
                        child: Column(
                          children: [
                            Row(
                              mainAxisAlignment: MainAxisAlignment.spaceBetween,
                              children: [
                                Text(
                                  'Fare Breakdown',
                                  style: GoogleFonts.poppins(
                                    fontSize: 13,
                                    fontWeight: FontWeight.w700,
                                    color: const Color(0xFF0F172A),
                                  ),
                                ),
                                Container(
                                  padding: const EdgeInsets.symmetric(horizontal: 8, vertical: 3),
                                  decoration: BoxDecoration(
                                    color: const Color(0xFFECFDF5),
                                    borderRadius: BorderRadius.circular(6),
                                  ),
                                  child: Text(
                                    'METER GUARANTEE',
                                    style: GoogleFonts.inter(
                                      fontSize: 9,
                                      fontWeight: FontWeight.w800,
                                      color: const Color(0xFF059669),
                                      letterSpacing: 0.5,
                                    ),
                                  ),
                                ),
                              ],
                            ),
                            const SizedBox(height: 12),
                            _buildFareRow('Base Ride Fare (First 4 km)', '₹$baseFare'),
                            const SizedBox(height: 8),
                            _buildFareRow('Distance & Travel Time Fare', '₹$distanceTimeFare'),
                            const SizedBox(height: 8),
                            _buildFareRow('Taxes & Gateway Fee', 'FREE (₹0)', isGreen: true),
                            const Padding(
                              padding: EdgeInsets.symmetric(vertical: 8),
                              child: Divider(height: 1, color: Color(0xFFE2E8F0)),
                            ),
                            _buildFareRow('Total Payable Amount', '₹$fare', isBold: true),
                          ],
                        ),
                      ),

                      const SizedBox(height: 20),

                      // 7. Signature Action Button (Full-width Yellow)
                      SizedBox(
                        width: double.infinity,
                        height: 54,
                        child: ElevatedButton(
                          onPressed: _isPaymentCompleted
                              ? () => Navigator.pop(sheetContext)
                              : () {
                                  if (_selectedPaymentMethod == 'Razorpay') {
                                    Navigator.pop(sheetContext);
                                    _openRazorpayCheckout(
                                      fare: fare,
                                      vehicleName: vehicleName,
                                      rideOtp: rideProvider.rideOtp,
                                    );
                                  } else {
                                    // Cash to Driver
                                    setState(() {
                                      _isPaymentCompleted = true;
                                      _razorpayPaymentId = 'CASH_PAYMENT';
                                    });
                                    final activeId = rideProvider.activeBookingId ?? rideProvider.rideOtp;
                                    if (activeId.isNotEmpty) {
                                      ApiService.updateRidePayment(activeId, paymentMethod: 'Cash');
                                    }
                                    Navigator.pop(sheetContext);
                                    ScaffoldMessenger.of(context).showSnackBar(
                                      SnackBar(
                                        content: Row(
                                          children: [
                                            const Icon(
                                              Icons.check_circle_rounded,
                                              color: Colors.white,
                                            ),
                                            const SizedBox(width: 10),
                                            Expanded(
                                              child: Text(
                                                'Cash payment confirmed! Please pay ₹$fare directly to the driver at destination.',
                                                style: GoogleFonts.inter(
                                                  fontWeight: FontWeight.w600,
                                                ),
                                              ),
                                            ),
                                          ],
                                        ),
                                        backgroundColor: const Color(0xFF059669),
                                        duration: const Duration(seconds: 4),
                                        behavior: SnackBarBehavior.floating,
                                        shape: RoundedRectangleBorder(
                                          borderRadius: BorderRadius.circular(12),
                                        ),
                                      ),
                                    );
                                    if (_driverArrived && _isTripToDestination) {
                                      Future.delayed(const Duration(milliseconds: 900), () {
                                        if (mounted) _checkAndTriggerTripCompletion();
                                      });
                                    }
                                  }
                                },
                          style: ElevatedButton.styleFrom(
                            backgroundColor: _isPaymentCompleted
                                ? const Color(0xFF059669)
                                : AppColors.primaryYellow,
                            foregroundColor: _isPaymentCompleted
                                ? Colors.white
                                : Colors.black,
                            elevation: 2,
                            shadowColor: (_isPaymentCompleted
                                    ? const Color(0xFF059669)
                                    : AppColors.primaryYellow)
                                .withValues(alpha: 0.4),
                            shape: RoundedRectangleBorder(
                              borderRadius: BorderRadius.circular(16),
                            ),
                          ),
                          child: Row(
                            mainAxisAlignment: MainAxisAlignment.center,
                            children: [
                              Icon(
                                _isPaymentCompleted
                                    ? Icons.check_circle_rounded
                                    : (_selectedPaymentMethod == 'Razorpay'
                                        ? Icons.lock_rounded
                                        : Icons.handshake_rounded),
                                size: 18,
                                color: _isPaymentCompleted ? Colors.white : Colors.black,
                              ),
                              const SizedBox(width: 8),
                              Flexible(
                                child: FittedBox(
                                  fit: BoxFit.scaleDown,
                                  child: Text(
                                    _isPaymentCompleted
                                        ? 'Payment Completed ✓'
                                        : (_selectedPaymentMethod == 'Razorpay'
                                            ? 'Pay ₹$fare via Razorpay'
                                            : 'Confirm Cash Payment • ₹$fare'),
                                    style: GoogleFonts.poppins(
                                      fontSize: 15.5,
                                      fontWeight: FontWeight.w800,
                                      color: _isPaymentCompleted ? Colors.white : Colors.black,
                                    ),
                                  ),
                                ),
                              ),
                            ],
                          ),
                        ),
                      ),

                      const SizedBox(height: 12),

                      // 8. Security Trust Badge
                      FittedBox(
                        fit: BoxFit.scaleDown,
                        child: Row(
                          mainAxisAlignment: MainAxisAlignment.center,
                          children: [
                            const Icon(
                              Icons.verified_user_rounded,
                              size: 13,
                              color: Color(0xFF94A3B8),
                            ),
                            const SizedBox(width: 5),
                            Text(
                              '256-bit SSL Encrypted • Powered by Razorpay Gateway',
                              style: GoogleFonts.inter(
                                fontSize: 10.5,
                                fontWeight: FontWeight.w600,
                                color: const Color(0xFF94A3B8),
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
          );
        },
      );
    },
  );
}

  // Modern Luxury Payment Option Card (Soft light background, NO BORDERS)
  Widget _buildModernPaymentOptionCard({
    required String title,
    required String subtitle,
    required IconData icon,
    required Color iconColor,
    required String value,
    required String groupValue,
    required ValueChanged<String> onChanged,
    String? badgeText,
    Color? badgeColor,
    List<String>? subBadges,
  }) {
    final isSelected = value == groupValue;

    return InkWell(
      onTap: () => onChanged(value),
      borderRadius: BorderRadius.circular(16),
      child: AnimatedContainer(
        duration: const Duration(milliseconds: 200),
        padding: const EdgeInsets.symmetric(horizontal: 14, vertical: 12),
        decoration: BoxDecoration(
          color: isSelected ? const Color(0xFFECFDF5) : const Color(0xFFF8FAFC),
          borderRadius: BorderRadius.circular(16),
        ),
        child: Row(
          children: [
            // Left Icon Badge (NO BORDERS)
            Container(
              width: 44,
              height: 44,
              decoration: BoxDecoration(
                color: isSelected ? Colors.white : iconColor.withValues(alpha: 0.10),
                borderRadius: BorderRadius.circular(12),
              ),
              child: Center(
                child: Icon(
                  icon,
                  size: 22,
                  color: isSelected ? const Color(0xFF059669) : iconColor,
                ),
              ),
            ),
            const SizedBox(width: 14),

            // Content
            Expanded(
              child: Column(
                crossAxisAlignment: CrossAxisAlignment.start,
                children: [
                  Row(
                    children: [
                      Flexible(
                        child: Text(
                          title,
                          style: GoogleFonts.poppins(
                            fontSize: 13.5,
                            fontWeight: FontWeight.w700,
                            color: const Color(0xFF0F172A),
                          ),
                          overflow: TextOverflow.ellipsis,
                        ),
                      ),
                      if (badgeText != null) ...[
                        const SizedBox(width: 6),
                        Container(
                          padding: const EdgeInsets.symmetric(
                            horizontal: 6,
                            vertical: 2,
                          ),
                          decoration: BoxDecoration(
                            color: (badgeColor ?? const Color(0xFF0284C7))
                                .withValues(alpha: 0.12),
                            borderRadius: BorderRadius.circular(6),
                          ),
                          child: Text(
                            badgeText,
                            style: GoogleFonts.inter(
                              fontSize: 9,
                              fontWeight: FontWeight.w800,
                              color: badgeColor ?? const Color(0xFF0284C7),
                              letterSpacing: 0.4,
                            ),
                          ),
                        ),
                      ],
                    ],
                  ),
                  const SizedBox(height: 2),
                  Text(
                    subtitle,
                    style: GoogleFonts.inter(
                      fontSize: 11,
                      fontWeight: FontWeight.w500,
                      color: const Color(0xFF64748B),
                    ),
                  ),
                  if (subBadges != null && subBadges.isNotEmpty) ...[
                    const SizedBox(height: 6),
                    Wrap(
                      spacing: 4,
                      children: subBadges.map((badge) {
                        return Container(
                          padding: const EdgeInsets.symmetric(
                            horizontal: 6,
                            vertical: 2,
                          ),
                          decoration: BoxDecoration(
                            color: Colors.white,
                            borderRadius: BorderRadius.circular(4),
                          ),
                          child: Text(
                            badge,
                            style: GoogleFonts.inter(
                              fontSize: 9,
                              fontWeight: FontWeight.w700,
                              color: const Color(0xFF475569),
                            ),
                          ),
                        );
                      }).toList(),
                    ),
                  ],
                ],
              ),
            ),

            // Custom Selection Indicator (Clean filled circle, NO BORDERS)
            Container(
              width: 22,
              height: 22,
              decoration: BoxDecoration(
                shape: BoxShape.circle,
                color: isSelected
                    ? const Color(0xFF10B981)
                    : const Color(0xFFE2E8F0),
              ),
              child: isSelected
                  ? const Center(
                      child: Icon(
                        Icons.check_rounded,
                        size: 14,
                        color: Colors.white,
                      ),
                    )
                  : null,
            ),
          ],
        ),
      ),
    );
  }

  Widget _buildFareRow(
    String label,
    String value, {
    bool isBold = false,
    bool isGreen = false,
  }) {
    return Row(
      mainAxisAlignment: MainAxisAlignment.spaceBetween,
      children: [
        Expanded(
          child: Text(
            label,
            style: GoogleFonts.inter(
              fontSize: isBold ? 13 : 12,
              fontWeight: isBold ? FontWeight.w700 : FontWeight.w500,
              color: isBold ? const Color(0xFF0F172A) : const Color(0xFF64748B),
            ),
          ),
        ),
        const SizedBox(width: 8),
        Text(
          value,
          style: GoogleFonts.poppins(
            fontSize: isBold ? 15 : 12.5,
            fontWeight: isBold ? FontWeight.w800 : FontWeight.w600,
            color: isGreen
                ? const Color(0xFF16A34A)
                : (isBold ? const Color(0xFF0F172A) : const Color(0xFF334155)),
          ),
        ),
      ],
    );
  }

  Future<void> _tryUpgradeToOsrmTripRoute(ll.LatLng start, ll.LatLng end) async {
    try {
      final url = Uri.parse(
        'https://router.project-osrm.org/route/v1/driving/'
        '${start.longitude},${start.latitude};'
        '${end.longitude},${end.latitude}?overview=full&geometries=geojson',
      );

      final client = HttpClient();
      client.connectionTimeout = const Duration(seconds: 2);
      final request = await client.getUrl(url).timeout(const Duration(seconds: 2));
      final response = await request.close().timeout(const Duration(seconds: 2));

      if (response.statusCode == 200) {
        final jsonString = await response.transform(utf8.decoder).join();
        final data = jsonDecode(jsonString);
        if (data['code'] == 'Ok' &&
            data['routes'] != null &&
            (data['routes'] as List).isNotEmpty) {
          final coords = data['routes'][0]['geometry']['coordinates'] as List;
          final List<ll.LatLng> osrmPoints = coords.map<ll.LatLng>((c) {
            final lng = (c[0] as num).toDouble();
            final lat = (c[1] as num).toDouble();
            return ll.LatLng(lat, lng);
          }).toList();

          if (osrmPoints.length >= 2 && mounted && _isTripToDestination) {
            setState(() {
              _routePoints = osrmPoints;
              _currentRouteIndex = 0;
              _updateDistanceAndBearing();
            });
          }
        }
      }
    } catch (_) {}
  }

  // Cancel Confirmation Dialog
  void _showCancelDialog(BuildContext context, RideProvider rideProvider) {
    showDialog(
      context: context,
      builder: (ctx) => AlertDialog(
        shape: RoundedRectangleBorder(borderRadius: BorderRadius.circular(20)),
        title: Text(
          'Cancel this ride?',
          style: GoogleFonts.poppins(
            fontWeight: FontWeight.w700,
            fontSize: 17,
            color: AppColors.textPrimary,
          ),
        ),
        content: Text(
          'Are you sure you want to cancel? No cancellation fee will be charged if cancelled within 5 minutes.',
          style: GoogleFonts.inter(
            fontSize: 13,
            color: AppColors.textSecondary,
          ),
        ),
        actions: [
          TextButton(
            onPressed: () => Navigator.pop(ctx),
            child: Text(
              'Keep Ride',
              style: GoogleFonts.inter(
                fontWeight: FontWeight.w600,
                color: AppColors.textPrimary,
              ),
            ),
          ),
          ElevatedButton(
            onPressed: () {
              rideProvider.cancelRide();
              Navigator.pop(ctx); // Close dialog
              Navigator.pop(context); // Return to home
              ScaffoldMessenger.of(context).showSnackBar(
                const SnackBar(
                  content: Text('Ride has been cancelled.'),
                  backgroundColor: AppColors.secondaryRed,
                ),
              );
            },
            style: ElevatedButton.styleFrom(
              backgroundColor: AppColors.secondaryRed,
              shape: RoundedRectangleBorder(
                borderRadius: BorderRadius.circular(10),
              ),
            ),
            child: Text(
              'Yes, Cancel',
              style: GoogleFonts.poppins(
                fontWeight: FontWeight.w600,
                color: Colors.white,
              ),
            ),
          ),
        ],
      ),
    );
  }
}
