import 'dart:async';
import 'package:flutter/material.dart';
import '../models/vehicle_model.dart';

enum BookingState { idle, searching, confirmed, completed }

class RideProvider with ChangeNotifier {
  String _selectedCategory = 'Daily Ride';
  String _pickupLocation = '100 Feet Road, Vadapalani, Chennai';
  String _dropLocation = 'Express Avenue Mall, Royapettah';
  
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
  VehicleModel get selectedVehicle => _selectedVehicle;
  List<VehicleModel> get vehicles => _vehicles;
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

  void setPickup(String location) {
    _pickupLocation = location;
    notifyListeners();
  }

  void setDrop(String location) {
    _dropLocation = location;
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
