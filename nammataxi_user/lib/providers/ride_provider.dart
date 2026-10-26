import 'dart:async';
import 'package:flutter/material.dart';
import '../models/vehicle_model.dart';

enum BookingState { idle, searching, confirmed, completed }

class RideProvider with ChangeNotifier {
  String _selectedCategory = 'Daily Ride';
  String _pickupLocation = '100 Feet Road, Vadapalani, Chennai';
  String _dropLocation = 'Express Avenue Mall, Royapettah';
  
  double? _pickupLat = 13.0524;
  double? _pickupLng = 80.2120;
  double? _dropLat = 13.0587;
  double? _dropLng = 80.2641;
  double? _currentLat = 13.0524;
  double? _currentLng = 80.2120;
  String _currentCity = 'Chennai';
  
  late VehicleModel _selectedVehicle;
  final List<VehicleModel> _vehicles = VehicleModel.dummyVehicles;
  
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
    if (city != null && city.trim().isNotEmpty) {
      _currentCity = city.trim();
    }
    notifyListeners();
  }
  
  String get driverName => _driverName;
  String get driverRating => _driverRating;
  String get vehicleNumber => _vehicleNumber;
  String get carModel => _carModel;
  String get rideOtp => _rideOtp;
  int get driverEta => _driverEta;

  void setCategory(String category) {
    _selectedCategory = category;
    notifyListeners();
  }

  void selectVehicle(VehicleModel vehicle) {
    _selectedVehicle = vehicle;
    notifyListeners();
  }

  void setPickup(String location, {double? lat, double? lng}) {
    _pickupLocation = location;
    if (lat != null && lng != null) {
      _pickupLat = lat;
      _pickupLng = lng;
    }
    notifyListeners();
  }

  void setDrop(String location, {double? lat, double? lng}) {
    _dropLocation = location;
    if (lat != null && lng != null) {
      _dropLat = lat;
      _dropLng = lng;
    }
    notifyListeners();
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
}
