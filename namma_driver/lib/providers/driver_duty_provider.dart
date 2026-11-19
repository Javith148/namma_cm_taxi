import 'dart:async';
import 'package:flutter/material.dart';
import 'package:geolocator/geolocator.dart';
import '../core/services/api_service.dart';
import '../core/services/location_service.dart';
import '../core/services/storage_service.dart';
import '../models/ride_request_model.dart';
import 'auth_provider.dart';
import 'trip_provider.dart';

class DriverDutyProvider with ChangeNotifier {
  final StorageService _storageService = StorageService();
  final ApiService _apiService = ApiService();

  bool _isOnline = false; // Start offline by default
  double _currentLat = 11.0168; // Coimbatore center default
  double _currentLng = 76.9558;
  double _currentHeading = 0.0;
  double _currentSpeed = 0.0;
  String _currentAddress = 'Gandhipuram, Coimbatore';
  String _currentCity = 'Coimbatore';
  String _currentArea = 'Gandhipuram';
  bool _isLoadingLocation = false;
  String _dutyBlockMessage = '';

  Timer? _locationPingTimer;

  bool get isOnline => _isOnline;
  double get currentLat => _currentLat;
  double get currentLng => _currentLng;
  double get currentHeading => _currentHeading;
  double get currentSpeed => _currentSpeed;
  String get currentAddress => _currentAddress;
  String get currentCity => _currentCity;
  String get currentArea => _currentArea;
  bool get isLoadingLocation => _isLoadingLocation;
  String get dutyBlockMessage => _dutyBlockMessage;

  DriverDutyProvider() {
    _initDuty();
  }

  Future<void> _initDuty() async {
    _isOnline = await _storageService.getDutyStatus();
    if (_isOnline) {
      try {
        final serviceEnabled = await Geolocator.isLocationServiceEnabled();
        if (!serviceEnabled) {
          _isOnline = false;
          await _storageService.setDutyStatus(false);
        }
      } catch (_) {}
    }
    notifyListeners();
  }

  Future<bool> toggleOnline({
    required bool online,
    required AuthProvider authProvider,
    required TripProvider tripProvider,
  }) async {
    _dutyBlockMessage = '';

    // Check Admin Approval requirement as requested by the user
    if (online && !authProvider.isApproved) {
      _dutyBlockMessage =
          'Admin approval is required to go Online. Please wait until your submitted documents are verified by the Admin.';
      _isOnline = false;
      _storageService.setDutyStatus(false);
      _stopLocationStream();
      notifyListeners();
      return false;
    }

    if (online) {
      // 1. Check if device location service (GPS) is turned ON
      bool serviceEnabled = false;
      try {
        serviceEnabled = await Geolocator.isLocationServiceEnabled();
      } catch (e) {
        debugPrint('Geolocator service check note: $e');
      }

      if (!serviceEnabled) {
        _dutyBlockMessage = 'Device location (GPS) is turned off. Please turn ON Location to go Online.';
        _isOnline = false;
        _storageService.setDutyStatus(false);
        _stopLocationStream();
        notifyListeners();
        try {
          await Geolocator.openLocationSettings();
        } catch (_) {}
        return false;
      }

      // 2. Check location permissions
      LocationPermission permission = await Geolocator.checkPermission();
      if (permission == LocationPermission.denied) {
        permission = await Geolocator.requestPermission();
      }
      if (permission == LocationPermission.denied || permission == LocationPermission.deniedForever) {
        _dutyBlockMessage = 'Location permission is required to detect your location and go Online.';
        _isOnline = false;
        _storageService.setDutyStatus(false);
        _stopLocationStream();
        notifyListeners();
        return false;
      }
    }

    _isOnline = online;
    _storageService.setDutyStatus(online);
    notifyListeners();

    if (_isOnline) {
      // Driver went online: Start streaming location every 5 seconds
      _startLocationStream(phone: authProvider.driverPhone);
    } else {
      // Driver went offline: Stop stream and notify API
      _stopLocationStream(phone: authProvider.driverPhone);
      if (tripProvider.rideStatus == RideStatus.incoming) {
        tripProvider.declineRide();
      }
    }
    return true;
  }

  /// Starts streaming driver's GPS location every 5 seconds to the API
  void _startLocationStream({String? phone}) {
    _stopLocationStream(phone: phone);

    // Initial immediate ping
    _sendLocationPing(phone: phone);

    // Repeat every 5 seconds as requested
    _locationPingTimer = Timer.periodic(const Duration(seconds: 5), (_) {
      if (!_isOnline) {
        _stopLocationStream(phone: phone);
        return;
      }
      _sendLocationPing(phone: phone);
    });
  }

  /// Stops periodic location timer and sends offline signal
  void _stopLocationStream({String? phone}) {
    _locationPingTimer?.cancel();
    _locationPingTimer = null;

    // Send duty offline update to server
    _apiService.toggleDutyOnline(
      isOnline: false,
      lat: _currentLat,
      lng: _currentLng,
      phone: phone,
    );
  }

  /// Fetches latest GPS position and broadcasts to /api/driver/location/update
  Future<void> _sendLocationPing({String? phone}) async {
    try {
      Position? position;
      try {
        final serviceEnabled = await Geolocator.isLocationServiceEnabled();
        if (serviceEnabled) {
          position = await Geolocator.getCurrentPosition(
            locationSettings: const LocationSettings(
              accuracy: LocationAccuracy.high,
              timeLimit: Duration(seconds: 4),
            ),
          );
        }
      } catch (_) {}

      // Fallback to last known position if current timed out
      position ??= LocationService.lastPosition;

      if (position != null) {
        _currentLat = position.latitude;
        _currentLng = position.longitude;
        _currentHeading = position.heading;
        _currentSpeed = position.speed;
      }

      await _apiService.updateDriverLocation(
        lat: _currentLat,
        lng: _currentLng,
        heading: _currentHeading,
        speed: _currentSpeed,
        isOnline: true,
        district: _currentCity,
        area: _currentArea,
        phone: phone,
      );
    } catch (e) {
      debugPrint('DriverDutyProvider._sendLocationPing error: $e');
    }
  }

  void setLocation({
    required double lat,
    required double lng,
    required String address,
    String? city,
    String? area,
  }) {
    _currentLat = lat;
    _currentLng = lng;
    _currentAddress = address;
    if (city != null && city.isNotEmpty) {
      _currentCity = city;
    }
    if (area != null && area.isNotEmpty) {
      _currentArea = area;
    }
    notifyListeners();
  }

  void setLoadingLocation(bool loading) {
    _isLoadingLocation = loading;
    notifyListeners();
  }

  @override
  void dispose() {
    _locationPingTimer?.cancel();
    super.dispose();
  }
}
