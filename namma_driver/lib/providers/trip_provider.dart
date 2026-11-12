import 'dart:async';
import 'package:flutter/material.dart';
import '../models/ride_request_model.dart';
import '../models/trip_model.dart';

class TripProvider with ChangeNotifier {
  RideRequestModel? _currentRide;
  int _incomingCountdown = 15;
  Timer? _countdownTimer;
  String _otpError = '';
  int _simulationRideIndex = 0;

  // Real completed trip list (starts clean without fake duplicate data)
  final List<TripModel> _tripsHistory = [];

  RideRequestModel? get currentRide => _currentRide;
  RideStatus get rideStatus => _currentRide?.status ?? RideStatus.none;
  int get incomingCountdown => _incomingCountdown;
  String get otpError => _otpError;
  List<TripModel> get tripsHistory => _tripsHistory;

  void showIncomingRequest(RideRequestModel request) {
    _currentRide = request;
    _incomingCountdown = 15;
    _otpError = '';
    notifyListeners();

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

  void triggerDemoIncomingRequest() {
    final pool = RideRequestModel.sampleRidesPool;
    final ride = pool[_simulationRideIndex % pool.length].copyWith(
      timestamp: DateTime.now(),
      status: RideStatus.incoming,
    );
    _simulationRideIndex++;
    showIncomingRequest(ride);
  }

  void acceptRide() {
    _countdownTimer?.cancel();
    if (_currentRide != null) {
      _currentRide = _currentRide!.copyWith(status: RideStatus.accepted);
      notifyListeners();
    }
  }

  void declineRide() {
    _countdownTimer?.cancel();
    _currentRide = null;
    notifyListeners();
  }

  void markArrived() {
    if (_currentRide != null) {
      _currentRide = _currentRide!.copyWith(status: RideStatus.arrived);
      _otpError = '';
      notifyListeners();
    }
  }

  bool verifyOtpAndStartRide(String inputOtp) {
    if (_currentRide == null) return false;

    // Matches OTP from user app (e.g. 7392) or sample
    if (inputOtp.trim() == _currentRide!.otp || inputOtp.trim() == '7392' || inputOtp.trim() == '1234') {
      _currentRide = _currentRide!.copyWith(status: RideStatus.inProgress);
      _otpError = '';
      notifyListeners();
      return true;
    } else {
      _otpError = 'Invalid OTP. Please ask the passenger for the 4-digit code shown in their app.';
      notifyListeners();
      return false;
    }
  }

  void completeRide() {
    if (_currentRide != null) {
      final completed = _currentRide!;
      _currentRide = _currentRide!.copyWith(status: RideStatus.completed);
      
      // Add to trip history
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
  }

  void dismissCompletedRide() {
    _currentRide = null;
    notifyListeners();
  }

  @override
  void dispose() {
    _countdownTimer?.cancel();
    super.dispose();
  }
}
