import 'dart:async';
import 'dart:convert';
import 'dart:io';
import 'dart:math' as math;

import 'package:flutter/material.dart';

import '../core/constants/app_config.dart';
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
  String _vehicleNumber = 'TN 09 BK 4521';
  String _carModel = 'White Maruti Suzuki Dzire';
  String _rideOtp = '7392';
  int _driverEta = 3;
  bool _isLocationPermissionGranted = false;
  bool _isDetectingLocation = false;
  String _driverPhone = '+919840123456';

  RideProvider() {
    _selectedVehicle = _vehicles.first;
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
      return (_rentalDays * 1000.0);
    }

    final double dist = tripDistanceKm;
    final isAuto = vehicleId == 'auto' || vehicleId.contains('auto');
    final isBike = vehicleId == 'bike' || vehicleId.contains('bike');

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
    if (selectedVehicle.id == 'auto') return 'Suresh Kumar';
    if (selectedVehicle.id == 'bike') return 'Karthik Raja';
    if (selectedVehicle.id == 'suv_xl') return 'Anand Babu';
    return _driverName;
  }

  String get driverRating => _driverRating;

  String get vehicleNumber {
    if (selectedVehicle.id == 'auto') return 'TN 09 BK 4521';
    if (selectedVehicle.id == 'bike') return 'TN 07 AQ 8832';
    if (selectedVehicle.id == 'suv_xl') return 'TN 14 EF 9021';
    return _vehicleNumber;
  }

  String get carModel {
    if (selectedVehicle.id == 'auto') return 'Bajaj RE Auto - Chennai Yellow';
    if (selectedVehicle.id == 'bike') return 'Honda Activa 6G - Red';
    if (selectedVehicle.id == 'suv_xl') return 'Toyota Innova Crysta - Silver';
    if (selectedVehicle.id == 'mini_cab') return 'Maruti Suzuki WagonR - White';
    return _carModel;
  }

  String get rideOtp => _rideOtp;
  int get driverEta => _driverEta;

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

  void startBooking() {
    _bookingState = BookingState.searching;
    notifyListeners();

    // Simulate driver matching after 3 seconds
    Timer(const Duration(seconds: 3), () {
      if (_bookingState == BookingState.searching) {
        _bookingState = BookingState.confirmed;
        notifyListeners();
      }
    });
  }

  void cancelRide() {
    _bookingState = BookingState.idle;
    notifyListeners();
  }

  void completeRide() {
    _bookingState = BookingState.completed;
    notifyListeners();
    Timer(const Duration(seconds: 2), () {
      _bookingState = BookingState.idle;
      notifyListeners();
    });
  }

  String get driverPhone {
    if (selectedVehicle.id == 'auto') return '+919840123456';
    if (selectedVehicle.id == 'bike') return '+919840123457';
    if (selectedVehicle.id == 'suv_xl') return '+919840123458';
    return _driverPhone;
  }
}
