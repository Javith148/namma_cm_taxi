import 'dart:async';
import 'dart:convert';
import 'dart:io';
import 'package:flutter/material.dart';
import 'package:latlong2/latlong.dart' as ll;
import '../core/services/api_service.dart';
import '../core/services/notification_service.dart';
import '../models/ride_request_model.dart';
import '../models/trip_model.dart';

class TripProvider with ChangeNotifier {
  final ApiService _apiService = ApiService();

  RideRequestModel? _currentRide;
  int _incomingCountdown = 25;
  Timer? _countdownTimer;
  Timer? _incomingPollTimer;
  bool _isPollingRequestInFlight = false;
  bool _isAccepting = false;
  bool _isVerifyingOtp = false;
  String _otpError = '';
  List<ll.LatLng> _routePoints = [];
  String? _lastNotifiedRideId;
  bool _wasRideCancelledByPassenger = false;

  final List<TripModel> _tripsHistory = [];

  RideRequestModel? get currentRide => _currentRide;
  RideStatus get rideStatus => _currentRide?.status ?? RideStatus.none;
  int get incomingCountdown => _incomingCountdown;
  bool get isAccepting => _isAccepting;
  bool get isVerifyingOtp => _isVerifyingOtp;
  String get otpError => _otpError;
  List<ll.LatLng> get routePoints => _routePoints;
  List<TripModel> get tripsHistory => _tripsHistory;
  bool get wasRideCancelledByPassenger => _wasRideCancelledByPassenger;

  void dismissCancelledByPassengerAlert() {
    _wasRideCancelledByPassenger = false;
    notifyListeners();
  }

  /// Start polling backend every 2.5 seconds for matching rides within 5km
  void startIncomingPolling({
    required bool Function() isOnlineCheck,
    required String? Function() phoneGetter,
    required ll.LatLng Function() driverPosGetter,
  }) {
    _incomingPollTimer?.cancel();
    _checkIncomingOnce(
      isOnlineCheck: isOnlineCheck,
      phoneGetter: phoneGetter,
      driverPosGetter: driverPosGetter,
    );

    _incomingPollTimer = Timer.periodic(const Duration(seconds: 3), (_) {
      _checkIncomingOnce(
        isOnlineCheck: isOnlineCheck,
        phoneGetter: phoneGetter,
        driverPosGetter: driverPosGetter,
      );
    });
  }

  void stopIncomingPolling() {
    _incomingPollTimer?.cancel();
    _incomingPollTimer = null;
  }

  Future<void> _checkIncomingOnce({
    required bool Function() isOnlineCheck,
    required String? Function() phoneGetter,
    required ll.LatLng Function() driverPosGetter,
  }) async {
    if (!isOnlineCheck() || _isPollingRequestInFlight) return;
    // Only poll for new offers when idle (or check if active ride was cancelled by user)
    _isPollingRequestInFlight = true;
    try {
      final res = await _apiService.pollIncomingRide(phone: phoneGetter());
      if (res != null) {
        if (res['account_deleted'] == true || res['account_status'] == 'deleted') {
          stopIncomingPolling();
          ApiService.handleAccountDeleted();
          return;
        }
        if (res['status'] == true) {
          final hasRide = res['has_ride'] == true;
          final rawData = res['data'];

          if (hasRide && rawData is Map) {
            final parsed = RideRequestModel.fromJson(Map<String, dynamic>.from(rawData));

            if (_currentRide == null) {
              if (parsed.status == RideStatus.incoming) {
                showIncomingRequest(parsed);
              } else if (parsed.status == RideStatus.inProgress) {
                // Only restore ongoing mid-trip ride if app crashed driving
                _currentRide = parsed;
                notifyListeners();
                fetchOsrmRoute(
                  ll.LatLng(parsed.pickupLat, parsed.pickupLng),
                  ll.LatLng(parsed.dropLat, parsed.dropLng),
                );
              }
            } else {
              // Live sync paymentMethod if passenger changed it
              if (parsed.paymentMethod.isNotEmpty && parsed.paymentMethod != _currentRide!.paymentMethod) {
                _currentRide = _currentRide!.copyWith(paymentMethod: parsed.paymentMethod);
                notifyListeners();
              }
            }
          } else if (!hasRide && _currentRide != null && _currentRide!.status != RideStatus.completed) {
            // If the user cancelled the ride while driver hadn't finished
            if (_currentRide!.id.startsWith('BK-')) {
              _countdownTimer?.cancel();
              _currentRide = null;
              _routePoints = [];
              _wasRideCancelledByPassenger = true;
              NotificationService.instance.showPushBanner(
                id: 3002,
                title: '⚠️ Ride Cancelled',
                body: 'Passenger has cancelled this ride request.',
              );
              notifyListeners();
            }
          }
        }
      }
    } catch (_) {
    } finally {
      _isPollingRequestInFlight = false;
    }
  }

  void showIncomingRequest(RideRequestModel request) {
    _currentRide = request;
    _incomingCountdown = 25;
    _otpError = '';
    _routePoints = [];
    notifyListeners();

    // Trigger Push Notification banner for driver
    if (_lastNotifiedRideId != request.id) {
      _lastNotifiedRideId = request.id;
      NotificationService.instance.showPushBanner(
        id: 3001,
        title: '🚕 New Ride Request! ₹${request.fare.toStringAsFixed(0)}',
        body:
            'Pickup: ${request.pickupAddress} (${request.pickupDistanceKm} km away). Swipe left to accept!',
        payload: 'RIDE:${request.id}',
      );
    }

    _countdownTimer?.cancel();
    _countdownTimer = Timer.periodic(const Duration(seconds: 1), (timer) {
      if (_incomingCountdown > 1) {
        _incomingCountdown--;
        notifyListeners();
      } else {
        declineRide();
      }
    });
  }

  /// Driver Swiped Left to Accept -> Assigns in MySQL & Draws Route to User Pickup
  Future<bool> acceptRide({String? phone, ll.LatLng? driverPos}) async {
    if (_currentRide == null || _isAccepting) return false;
    _countdownTimer?.cancel();
    _isAccepting = true;
    notifyListeners();

    try {
      final ride = _currentRide!;
      if (ride.id.startsWith('BK-')) {
        final res = await _apiService.acceptRide(ride.id, phone: phone);
        if (res['status'] != true) {
          _currentRide = null;
          _routePoints = [];
          _isAccepting = false;
          notifyListeners();
          return false;
        }
      }

      _currentRide = ride.copyWith(status: RideStatus.accepted);
      _isAccepting = false;
      notifyListeners();

      // Immediately draw road route from Driver's current position -> User Pickup Location
      final start = driverPos ?? ll.LatLng(ride.pickupLat - 0.01, ride.pickupLng - 0.01);
      final end = ll.LatLng(ride.pickupLat, ride.pickupLng);
      await fetchOsrmRoute(start, end);
      return true;
    } catch (_) {
      _isAccepting = false;
      notifyListeners();
      return false;
    }
  }

  void resetCurrentRide() {
    _countdownTimer?.cancel();
    _currentRide = null;
    _routePoints = [];
    notifyListeners();
  }

  Future<void> declineRide({String? phone}) async {
    _countdownTimer?.cancel();
    final ride = _currentRide;
    _currentRide = null;
    _routePoints = [];
    notifyListeners();

    if (ride != null && ride.id.isNotEmpty) {
      await _apiService.declineRide(ride.id, phone: phone);
    }
  }

  /// Driver Arrived at User Pickup -> Updates Server & Opens OTP Drawer
  Future<void> markArrived({String? phone}) async {
    if (_currentRide == null) return;
    final ride = _currentRide!;
    _currentRide = ride.copyWith(status: RideStatus.arrived);
    _otpError = '';
    notifyListeners();

    if (ride.id.startsWith('BK-')) {
      await _apiService.markArrived(ride.id, phone: phone);
    }
  }

  /// Verify User OTP via Backend API -> Draws Route to Drop Location
  Future<bool> verifyOtpAndStartRide(String inputOtp, {String? phone}) async {
    if (_currentRide == null) return false;
    final cleanOtp = inputOtp.trim();
    if (cleanOtp.length < 4) {
      _otpError = 'Please enter the 4-digit OTP from passenger.';
      notifyListeners();
      return false;
    }

    final ride = _currentRide!;
    _isVerifyingOtp = true;
    _otpError = '';
    notifyListeners();

    try {
      bool verified = false;
      final res = await _apiService.verifyRideOtp(ride.id, cleanOtp, phone: phone);
      if (res['status'] == true) {
        verified = true;
      } else {
        _otpError = (res['message'] ?? 'Invalid OTP. Please ask the passenger again.').toString();
      }

      if (verified) {
        _currentRide = ride.copyWith(status: RideStatus.inProgress);
        _otpError = '';
        _isVerifyingOtp = false;
        notifyListeners();

        // Draw road route from Pickup -> Drop Location
        await fetchOsrmRoute(
          ll.LatLng(ride.pickupLat, ride.pickupLng),
          ll.LatLng(ride.dropLat, ride.dropLng),
        );
        return true;
      }
    } finally {
      _isVerifyingOtp = false;
      notifyListeners();
    }
    return false;
  }

  /// Complete Ride -> Updates Server DB & Adds to History
  Future<void> completeRide({String? phone, String? paymentMethod}) async {
    if (_currentRide == null) return;
    var completed = _currentRide!;
    if (paymentMethod != null && paymentMethod.isNotEmpty) {
      completed = completed.copyWith(paymentMethod: paymentMethod);
    }

    if (completed.id.startsWith('BK-')) {
      await _apiService.completeRide(
        completed.id,
        phone: phone,
        paymentMethod: paymentMethod ?? completed.paymentMethod,
      );
    }

    _currentRide = completed.copyWith(status: RideStatus.completed);
    _routePoints = [];

    _tripsHistory.insert(
      0,
      TripModel(
        id: completed.id,
        passengerName: completed.passengerName,
        passengerPhone: completed.passengerPhone,
        pickupAddress: completed.pickupAddress,
        dropAddress: completed.dropAddress,
        fare: completed.fare,
        distanceKm: completed.distanceKm,
        durationMins: 18,
        paymentMode: completed.paymentMethod,
        dateTime: DateTime.now(),
        status: 'Completed',
        rating: 5.0,
      ),
    );

    notifyListeners();
  }

  void clearTrips() {
    _tripsHistory.clear();
    _currentRide = null;
    _routePoints = [];
    notifyListeners();
  }

  void dismissCompletedRide() {
    _currentRide = null;
    _routePoints = [];
    notifyListeners();
  }

  /// Fetches real driving route polyline from OSRM with instant straight-path fallback
  Future<void> fetchOsrmRoute(ll.LatLng start, ll.LatLng end) async {
    // Immediate fallback route so map shows line immediately
    _routePoints = [start, end];
    notifyListeners();

    try {
      final uri = Uri.parse(
        'https://router.project-osrm.org/route/v1/driving/'
        '${start.longitude},${start.latitude};'
        '${end.longitude},${end.latitude}?overview=full&geometries=geojson',
      );
      final client = HttpClient();
      client.connectionTimeout = const Duration(seconds: 4);
      final req = await client.getUrl(uri).timeout(const Duration(seconds: 4));
      final res = await req.close().timeout(const Duration(seconds: 4));
      if (res.statusCode == 200) {
        final body = await res.transform(utf8.decoder).join();
        final data = jsonDecode(body);
        if (data['code'] == 'Ok' &&
            data['routes'] != null &&
            (data['routes'] as List).isNotEmpty) {
          final coords = data['routes'][0]['geometry']['coordinates'] as List;
          final pts = coords
              .map<ll.LatLng>((c) => ll.LatLng((c[1] as num).toDouble(), (c[0] as num).toDouble()))
              .toList();
          if (pts.length >= 2) {
            _routePoints = pts;
            notifyListeners();
          }
        }
      }
      client.close(force: true);
    } catch (_) {}
  }

  @override
  void dispose() {
    _countdownTimer?.cancel();
    _incomingPollTimer?.cancel();
    super.dispose();
  }
}
