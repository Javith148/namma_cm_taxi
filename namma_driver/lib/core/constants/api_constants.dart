import 'dart:io' show Platform;
import 'package:flutter/foundation.dart' show kIsWeb;

class ApiConstants {
  // ---------------------------------------------------------------------------
  // SERVER CONFIGURATION
  // ---------------------------------------------------------------------------
  /// Public ngrok tunnel URL specified for Namma Driver
  static const String publicNgrok = 'https://c6ce-2406-7400-ff03-d80a-5407-db76-7b4-bc3.ngrok-free.app';

  // Local fallback hosts
  static const String pcHost = '127.0.0.1';
  static const String androidEmulatorHost = '10.0.2.2';
  static const String lanHost = '192.168.0.5';
  static const int port = 8000;

  /// Candidate URLs for automatic discovery across emulator, physical phone LAN, and desktop
  static List<String> get candidateUrls {
    if (kIsWeb) return ['http://$pcHost:$port/api'];
    try {
      if (Platform.isAndroid) {
        return [
          'http://$androidEmulatorHost:$port/api',
          'http://$lanHost:$port/api',
          'http://$pcHost:$port/api',
        ];
      }
    } catch (_) {}
    return [
      'http://$pcHost:$port/api',
      'http://$lanHost:$port/api',
      'http://$androidEmulatorHost:$port/api',
    ];
  }

  /// Dynamic server URL:
  /// Uses Android emulator 10.0.2.2 on Android, 127.0.0.1 on Windows/Web
  static String get serverUrl {
    if (kIsWeb) return 'http://$pcHost:$port';
    try {
      if (Platform.isAndroid) {
        return 'http://$androidEmulatorHost:$port';
      }
      if (Platform.isWindows || Platform.isLinux || Platform.isMacOS) {
        return 'http://$pcHost:$port';
      }
    } catch (_) {}
    return 'http://$pcHost:$port';
  }

  /// Global Base URL for all APIs in Namma Driver
  static String get baseUrl => '$serverUrl/api';

  // ---------------------------------------------------------------------------
  // TIMEOUTS
  // ---------------------------------------------------------------------------
  static const Duration connectTimeout = Duration(seconds: 15);
  static const Duration receiveTimeout = Duration(seconds: 15);

  // ---------------------------------------------------------------------------
  // DRIVER AUTHENTICATION & KYC ENDPOINTS
  // ---------------------------------------------------------------------------
  static const String check = '/check';
  static const String driverLogin = '/driver/login';
  static const String verifyOtp = '/driver/verify-otp';
  static const String driverRegister = '/driver/register';
  static const String checkDuplicates = '/driver/check-duplicates';
  static const String coimbatoreAreas = '/locations/coimbatore-areas';
  static const String uploadDocuments = '/driver/documents/upload';
  static const String checkApprovalStatus = '/driver/approval-status';
  static const String getProfile = '/driver/profile';
  static const String updateProfile = '/driver/profile';

  // ---------------------------------------------------------------------------
  // BANK & PAYOUT ENDPOINTS
  // ---------------------------------------------------------------------------
  static const String updateBankDetails = '/driver/bank/update';
  static const String uploadPassbook = '/driver/bank/upload-passbook';
  static const String getBankDetails = '/driver/bank/details';
  static const String requestPayout = '/driver/wallet/payout';
  static const String getWalletTransactions = '/driver/wallet/transactions';

  // ---------------------------------------------------------------------------
  // DUTY & LOCATION ENDPOINTS
  // ---------------------------------------------------------------------------
  static const String updateLocation = '/driver/location/update';
  static const String toggleDuty = '/driver/duty/toggle';

  // ---------------------------------------------------------------------------
  // RIDE & TRIP ENDPOINTS
  // ---------------------------------------------------------------------------
  static const String pollIncomingRides = '/driver/rides/incoming';
  static const String acceptRide = '/driver/rides/accept';
  static const String declineRide = '/driver/rides/decline';
  static const String arrivedAtPickup = '/driver/rides/arrived';
  static const String verifyRideOtp = '/driver/rides/verify-otp';
  static const String completeRide = '/driver/rides/complete';
  static const String getTripHistory = '/driver/trips/history';
  static const String getTripDetails = '/driver/trips/details';
}
