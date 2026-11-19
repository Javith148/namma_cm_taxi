import 'dart:async';
import 'dart:convert';
import 'dart:io';
import 'dart:math' as math;

import 'package:flutter/material.dart';

import '../core/constants/app_config.dart';
import '../core/services/api_service.dart';
import '../core/services/location_service.dart';
import '../models/location_item.dart';
import '../models/vehicle_model.dart';

enum BookingState { idle, searching, confirmed, completed }

class RideProvider with ChangeNotifier {
  String _selectedCategory = 'Daily Ride';
  String _pickupLocation = '';
  String _dropLocation = '';

  double? _pickupLat;
  double? _pickupLng;
  double? _dropLat;
  double? _dropLng;
  double? _currentLat = AppConfig.defaultLatitude;
  double? _currentLng = AppConfig.defaultLongitude;
  String _currentCity = AppConfig.defaultCity;

  late VehicleModel _selectedVehicle;
  bool _hasSelectedVehicle = false;
  double? _routeDistanceKm;
  bool _isCalculatingRouteDistance = false;
  final List<VehicleModel> _vehicles = VehicleModel.dummyVehicles;

  static const String _googleMapsApiKey = AppConfig.googleMapsApiKey;

  String _paymentMethod = 'UPI (GPay / PhonePe)';
  BookingState _bookingState = BookingState.idle;

  // Driver details
  String _driverName = 'Suresh Kumar';
  String _driverRating = '4.9 ★';
  String? _driverPhoto;
  String _vehicleNumber = 'TN 09 BK 4521';
  String _carModel = 'White Maruti Suzuki Dzire';
  String _rideOtp = '7392';
  int _driverEta = 3;
  bool _isLocationPermissionGranted = false;
  bool _isDetectingLocation = false;
  String _driverPhone = '+919840123456';
  String _driverId = '';

  // Live backend ride dispatch state
  String? _activeBookingId;
  String _liveServerStatus = 'idle'; // searching, accepted, arrived, started, completed, cancelled
  bool _hasRealDriver = false;
  bool _driverFoundNearby = false;
  double? _liveDriverLat;
  double? _liveDriverLng;
  double _liveDriverHeading = 0.0;

  // Live Database Fares (Vehicle Tiers + Car Rental Daily Rates)
  final Map<String, Map<String, double>> _dbTierFares = {};
  final Map<String, int> _dbRentalDailyPrices = {};

  Map<String, int> get dbRentalDailyPrices => _dbRentalDailyPrices;

  RideProvider() {
    _selectedVehicle = _vehicles.first;
    fetchLiveFares();
  }

  Future<void> fetchLiveFares() async {
    try {
      final res = await ApiService.getLiveFares();
      if (res['status'] == true) {
        if (res['tiers'] is List) {
          for (final t in res['tiers'] as List) {
            if (t is Map) {
              final cat = (t['vehicle_category'] ?? '').toString().toLowerCase();
              final base = double.tryParse(t['base_fare']?.toString() ?? '') ?? 40.0;
              final perKm = double.tryParse(t['per_km_rate']?.toString() ?? '') ?? 15.0;
              final min = double.tryParse(t['min_fare']?.toString() ?? '') ?? base;
              _dbTierFares[cat] = {
                'base_fare': base,
                'per_km_rate': perKm,
                'min_fare': min,
              };
            }
          }
        }
        if (res['rental_cars'] is List) {
          for (final r in res['rental_cars'] as List) {
            if (r is Map) {
              final carId = (r['car_id'] ?? '').toString();
              final price = (double.tryParse(r['daily_price']?.toString() ?? '') ?? 1200.0).round();
              if (carId.isNotEmpty) {
                _dbRentalDailyPrices[carId] = price;
              }
            }
          }
        }
        notifyListeners();
      }
    } catch (e) {
      debugPrint('fetchLiveFares note: $e');
    }
  }

  // Getters
  String get selectedCategory => _selectedCategory;
  String get pickupLocation => _pickupLocation;
  String get dropLocation => _dropLocation;
  double? get pickupLat => _pickupLat;
  double? get pickupLng => _pickupLng;
  double? get dropLat => _dropLat;
  double? get dropLng => _dropLng;
  double? get currentLat => _currentLat;
  double? get currentLng => _currentLng;
  String get currentCity => _currentCity;
  bool get hasSelectedVehicle => _hasSelectedVehicle;

  VehicleModel get selectedVehicle {
    final all = vehicles;
    return all.firstWhere(
      (v) => v.id == _selectedVehicle.id,
      orElse: () => all.first,
    );
  }

  List<VehicleModel> get vehicles => VehicleModel.dummyVehicles;
  String get paymentMethod => _paymentMethod;
  BookingState get bookingState => _bookingState;
  bool get isLocationPermissionGranted => _isLocationPermissionGranted;
  bool get isDetectingLocation => _isDetectingLocation;
  bool get isCalculatingRouteDistance => _isCalculatingRouteDistance;

  // Calculates real road-trip distance using Google/OSRM route data.
  double get tripDistanceKm {
    if (_pickupLat == null ||
        _pickupLng == null ||
        _dropLat == null ||
        _dropLng == null) {
      return 0.0;
    }
    if (_routeDistanceKm != null) {
      return double.parse(_routeDistanceKm!.toStringAsFixed(1));
    }

    const double r = 6371.0;
    final double dLat = (_dropLat! - _pickupLat!) * math.pi / 180.0;
    final double dLon = (_dropLng! - _pickupLng!) * math.pi / 180.0;
    final double a =
        math.sin(dLat / 2) * math.sin(dLat / 2) +
        math.cos(_pickupLat! * math.pi / 180.0) *
            math.cos(_dropLat! * math.pi / 180.0) *
            math.sin(dLon / 2) *
            math.sin(dLon / 2);
    final double c = 2 * math.atan2(math.sqrt(a), math.sqrt(1 - a));
    // Road driving factor in city (approx 1.25x crow displacement)
    final double dist = (r * c) * 1.25;
    return dist < 0.5 ? 0.5 : double.parse(dist.toStringAsFixed(1));
  }

  int _rentalDays = 1;
  int get rentalDays => _rentalDays;

  void setRentalDays(int days) {
    _rentalDays = days.clamp(1, 30);
    notifyListeners();
  }

  // Exact custom pricing calculation:
  // Base <= 4 km:
  // - Bike: ₹25
  // - Auto: ₹35
  // - Cab: ₹50 (Sedan: ₹65, SUV: ₹80)
  //
  // Beyond 4 km (for every 100 meters):
  // - Bike: ₹1.0 per 100m
  // - Auto: ₹1.5 per 100m
  // - Cab: ₹3.0 per 100m (Sedan: ₹3.5, SUV: ₹4.0)
  //
  // Car Rental:
  // - ₹1,000 (1k) per day
  double calculateFareForVehicle(String vehicleId) {
    if (vehicleId == 'car_rental') {
      final daily = _dbRentalDailyPrices['rent_hatchback'] ?? 1200;
      return (_rentalDays * daily).toDouble();
    }

    final double dist = tripDistanceKm;
    final isAuto = vehicleId == 'auto' || vehicleId.contains('auto');
    final isBike = vehicleId == 'bike' || vehicleId.contains('bike');

    // 1. Live Dynamic Pricing from MySQL DB (Points 2 & 4)
    String lookupKey = 'mini';
    if (isAuto) lookupKey = 'auto';
    else if (vehicleId == 'prime_sedan') lookupKey = 'sedan';
    else if (vehicleId == 'suv_xl') lookupKey = 'suv';

    final dbTier = _dbTierFares[lookupKey];
    if (dbTier != null) {
      final base = dbTier['base_fare'] ?? 40.0;
      final perKm = dbTier['per_km_rate'] ?? 15.0;
      final minFare = dbTier['min_fare'] ?? base;

      if (dist <= 1.0) return minFare;
      final computed = base + (dist * perKm);
      return computed < minFare ? minFare : computed.roundToDouble();
    }

    // Fallback standard rates if offline
    if (isBike) {
      if (dist <= 4.0) return 25.0;
      final double extraDistanceKm = dist - 4.0;
      final double extraHundreds = extraDistanceKm * 10.0;
      return (25.0 + extraHundreds * 1.0).roundToDouble();
    } else if (isAuto) {
      if (dist <= 4.0) return 35.0;
      final double extraDistanceKm = dist - 4.0;
      final double extraHundreds = extraDistanceKm * 10.0;
      return (35.0 + extraHundreds * 1.5).roundToDouble();
    } else {
      double base = 50.0;
      double perHundred = 3.0;
      if (vehicleId == 'prime_sedan') {
        base = 65.0;
        perHundred = 3.5;
      } else if (vehicleId == 'suv_xl') {
        base = 80.0;
        perHundred = 4.0;
      }

      if (dist <= 4.0) return base;
      final double extraDistanceKm = dist - 4.0;
      final double extraHundreds = extraDistanceKm * 10.0;
      return (base + extraHundreds * perHundred).roundToDouble();
    }
  }

  double get selectedVehicleFare => calculateFareForVehicle(selectedVehicle.id);

  void setLocationPermission(bool granted) {
    _isLocationPermissionGranted = granted;
    notifyListeners();
  }

  void setDetectingLocation(bool detecting) {
    _isDetectingLocation = detecting;
    notifyListeners();
  }

  void setCurrentCity(String city) {
    if (city.trim().isNotEmpty) {
      _currentCity = city.trim();
      notifyListeners();
    }
  }

  void setCurrentCoordinates(double lat, double lng, {String? city}) {
    _currentLat = lat;
    _currentLng = lng;
    final detected = LocationItem.getCityNameFromCoordinates(
      lat,
      lng,
      fallbackCity: (city != null && city.trim().isNotEmpty) ? city : _currentCity,
    );
    _currentCity = detected;
    notifyListeners();
  }

  String get driverName {
    if (_hasRealDriver) return _driverName;
    if (selectedVehicle.id == 'auto') return 'Suresh Kumar';
    if (selectedVehicle.id == 'bike') return 'Karthik Raja';
    if (selectedVehicle.id == 'suv_xl') return 'Anand Babu';
    return _driverName;
  }

  String get driverRating => _driverRating;
  String? get driverPhoto => _driverPhoto;

  String get vehicleNumber {
    if (_hasRealDriver) return _vehicleNumber;
    if (selectedVehicle.id == 'auto') return 'TN 09 BK 4521';
    if (selectedVehicle.id == 'bike') return 'TN 07 AQ 8832';
    if (selectedVehicle.id == 'suv_xl') return 'TN 14 EF 9021';
    return _vehicleNumber;
  }

  String get carModel {
    if (_hasRealDriver) return _carModel;
    if (selectedVehicle.id == 'auto') return 'Bajaj RE Auto - Chennai Yellow';
    if (selectedVehicle.id == 'bike') return 'Honda Activa 6G - Red';
    if (selectedVehicle.id == 'suv_xl') return 'Toyota Innova Crysta - Silver';
    if (selectedVehicle.id == 'mini_cab') return 'Maruti Suzuki WagonR - White';
    return _carModel;
  }

  String get rideOtp => _rideOtp;

  void setRideOtp(String otp) {
    _rideOtp = otp.trim();
    notifyListeners();
  }

  int get driverEta => _driverEta;
  String? get activeBookingId => _activeBookingId;
  String get liveServerStatus => _liveServerStatus;
  bool get hasRealDriver => _hasRealDriver;
  bool get driverFoundNearby => _driverFoundNearby;
  double? get liveDriverLat => _liveDriverLat;
  double? get liveDriverLng => _liveDriverLng;
  double get liveDriverHeading => _liveDriverHeading;

  void setCategory(String category) {
    _selectedCategory = category;
    notifyListeners();
  }

  void selectVehicle(VehicleModel vehicle) {
    _selectedVehicle = vehicle;
    _hasSelectedVehicle = true;
    notifyListeners();
  }

  void setPickup(String location, {double? lat, double? lng}) {
    _pickupLocation = location;
    if (lat != null && lng != null) {
      _pickupLat = lat;
      _pickupLng = lng;
      _currentLat = lat;
      _currentLng = lng;
      final detected = LocationItem.getCityNameFromCoordinates(
        lat,
        lng,
        fallbackCity: _currentCity,
      );
      if (detected.isNotEmpty) {
        _currentCity = detected;
      }
    } else if (location.isNotEmpty) {
      final detected = LocationService.extractCityFromAddress(location);
      if (detected.isNotEmpty) {
        _currentCity = detected;
      }
    }
    notifyListeners();
    _refreshRouteDistance();
  }

  void setDrop(String location, {double? lat, double? lng}) {
    _dropLocation = location;
    if (lat != null && lng != null) {
      _dropLat = lat;
      _dropLng = lng;
    } else {
      _dropLat = null;
      _dropLng = null;
    }
    _routeDistanceKm = null;
    notifyListeners();
    _refreshRouteDistance();
  }

  Future<void> _refreshRouteDistance() async {
    if (_pickupLat == null ||
        _pickupLng == null ||
        _dropLat == null ||
        _dropLng == null) {
      return;
    }

    _isCalculatingRouteDistance = true;
    notifyListeners();

    double? routeDistance;

    if (!_googleMapsApiKey.contains('DemoMapsPlatformKey')) {
      try {
        final uri = Uri.parse(
          'https://maps.googleapis.com/maps/api/directions/json'
          '?origin=$_pickupLat,$_pickupLng'
          '&destination=$_dropLat,$_dropLng'
          '&mode=driving&key=$_googleMapsApiKey',
        );
        final response = await _getJson(uri);
        final routes = response['routes'] as List<dynamic>?;
        if (routes != null && routes.isNotEmpty) {
          final legs = routes.first['legs'] as List<dynamic>?;
          final meters = legs?.first['distance']?['value'];
          if (meters is num) routeDistance = meters / 1000;
        }
      } catch (_) {
        routeDistance = null;
      }
    }

    if (routeDistance == null) {
      try {
        final uri = Uri.parse(
          'https://router.project-osrm.org/route/v1/driving/'
          '$_pickupLng,$_pickupLat;$_dropLng,$_dropLat'
          '?overview=false&steps=false',
        );
        final response = await _getJson(uri);
        final routes = response['routes'] as List<dynamic>?;
        final meters = routes != null && routes.isNotEmpty
            ? routes.first['distance']
            : null;
        if (meters is num) routeDistance = meters / 1000;
      } catch (_) {
        routeDistance = null;
      }
    }

    if (routeDistance != null) {
      _routeDistanceKm = routeDistance;
    }
    _isCalculatingRouteDistance = false;
    notifyListeners();
  }

  Future<Map<String, dynamic>> _getJson(Uri uri) async {
    final client = HttpClient();
    client.connectionTimeout = const Duration(seconds: 8);
    final request = await client.getUrl(uri);
    final response = await request.close().timeout(const Duration(seconds: 10));
    final body = await response.transform(utf8.decoder).join();
    client.close(force: true);
    if (response.statusCode != 200) {
      throw Exception('Route request failed: ${response.statusCode}');
    }
    return jsonDecode(body) as Map<String, dynamic>;
  }

  void setPaymentMethod(String method) {
    _paymentMethod = method;
    notifyListeners();
  }

  /// Submit real Ride Booking Request to Laravel Server (5km + vehicle matching)
  Future<Map<String, dynamic>> startBooking({
    String? userName,
    String? userPhone,
  }) async {
    _bookingState = BookingState.searching;
    _liveServerStatus = 'searching';
    _hasRealDriver = false;
    _driverFoundNearby = false;
    _activeBookingId = null;
    _liveDriverLat = null;
    _liveDriverLng = null;
    notifyListeners();

    final pLat = _pickupLat ?? _currentLat ?? AppConfig.defaultLatitude;
    final pLng = _pickupLng ?? _currentLng ?? AppConfig.defaultLongitude;
    final dLat = _dropLat ?? (pLat + 0.02);
    final dLng = _dropLng ?? (pLng + 0.02);

    final res = await ApiService.bookRide({
      'pickup_address': _pickupLocation.isNotEmpty ? _pickupLocation : 'Current Location',
      'drop_address': _dropLocation.isNotEmpty ? _dropLocation : 'Destination',
      'pickup_lat': pLat,
      'pickup_lng': pLng,
      'drop_lat': dLat,
      'drop_lng': dLng,
      'vehicle_category': selectedVehicle.name,
      'vehicle_id': selectedVehicle.id,
      'fare_amount': selectedVehicleFare,
      'distance_km': tripDistanceKm,
      'payment_method': _paymentMethod,
      if (userName != null && userName.isNotEmpty) 'user_name': userName,
      if (userPhone != null && userPhone.isNotEmpty) 'user_phone': userPhone,
    });

    if (res['status'] == true && res['data'] is Map) {
      final rideData = Map<String, dynamic>.from(res['data'] as Map);
      _activeBookingId = rideData['booking_id']?.toString();
      if (rideData['otp'] != null) {
        _rideOtp = rideData['otp'].toString();
      }
      _driverFoundNearby = res['driver_found_nearby'] == true;
      notifyListeners();
    }
    return res;
  }

  /// Apply polled live status & driver coordinates from GET /api/rides/{id}/status
  void applyLiveRideStatus(Map<String, dynamic> data) {
    _liveServerStatus = (data['status'] ?? 'searching').toString();
    if (data['otp'] != null && data['otp'].toString().isNotEmpty) {
      _rideOtp = data['otp'].toString();
    }

    if (data['driver'] is Map) {
      final drv = Map<String, dynamic>.from(data['driver'] as Map);
      _hasRealDriver = true;
      _driverName = (drv['name'] ?? _driverName).toString();
      _driverPhone = (drv['phone'] ?? _driverPhone).toString();
      _driverId = (drv['driver_id'] ?? drv['id'] ?? _driverId).toString();
      _vehicleNumber = (drv['vehicle_number'] ?? _vehicleNumber).toString();
      _carModel = (drv['vehicle_model'] ?? drv['vehicle_category'] ?? _carModel).toString();
      final photo = drv['profile_photo'] ?? drv['photo'];
      if (photo != null && photo.toString().trim().isNotEmpty) {
        _driverPhoto = photo.toString().trim();
      }
      final r = double.tryParse(drv['rating']?.toString() ?? '');
      if (r != null) _driverRating = '${r.toStringAsFixed(1)} ★';
      _liveDriverLat = double.tryParse(drv['current_lat']?.toString() ?? '');
      _liveDriverLng = double.tryParse(drv['current_lng']?.toString() ?? '');
      _liveDriverHeading = double.tryParse(drv['heading']?.toString() ?? '') ?? 0.0;
    }

    if (_liveServerStatus == 'accepted' ||
        _liveServerStatus == 'arrived' ||
        _liveServerStatus == 'started') {
      _bookingState = BookingState.confirmed;
    } else if (_liveServerStatus == 'completed') {
      _bookingState = BookingState.completed;
    } else if (_liveServerStatus == 'cancelled') {
      _bookingState = BookingState.idle;
    }
    notifyListeners();
  }

  void cancelRide() {
    if (_activeBookingId != null) {
      ApiService.cancelRideRequest(_activeBookingId!);
    }
    _bookingState = BookingState.idle;
    _liveServerStatus = 'cancelled';
    _hasRealDriver = false;
    _driverPhoto = null;
    _activeBookingId = null;
    _driverId = '';
    notifyListeners();
  }

  void completeRide() {
    _bookingState = BookingState.completed;
    _liveServerStatus = 'completed';
    notifyListeners();
    Timer(const Duration(seconds: 2), () {
      _bookingState = BookingState.idle;
      _hasRealDriver = false;
      _activeBookingId = null;
      _driverId = '';
      notifyListeners();
    });
  }

  String get driverId => _driverId;

  String get driverPhone {
    if (_hasRealDriver) return _driverPhone;
    if (selectedVehicle.id == 'auto') return '+919840123456';
    if (selectedVehicle.id == 'bike') return '+919840123457';
    if (selectedVehicle.id == 'suv_xl') return '+919840123458';
    return _driverPhone;
  }
}
