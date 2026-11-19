import 'dart:io' show Platform;
import 'package:flutter/foundation.dart' show kIsWeb;

class ApiConstants {
  // ---------------------------------------------------------------------------
  // SERVER CONFIGURATION - DEDICATED SERVER ONLY
  // ---------------------------------------------------------------------------
  /// Public Live Server URL (All driver requests route strictly through this server)
  static const String publicNgrok = 'https://pettiness-launder-cattishly.ngrok-free.dev';

  /// Candidate URLs strictly pointing to the dedicated server
  static List<String> get candidateUrls {
    final clean = publicNgrok.trim().replaceAll(RegExp(r'/+$'), '');
    return [
      if (clean.isNotEmpty) '$clean/api',
    ];
  }

  /// Primary server URL: uses active publicNgrok strictly
  static String get serverUrl {
    final clean = publicNgrok.trim().replaceAll(RegExp(r'/+$'), '');
    return clean;
  }

  /// Global Base URL for all APIs in Namma Driver - Strictly Server
  static String get baseUrl => '$serverUrl/api';

  // ---------------------------------------------------------------------------
  // TIMEOUTS
  // ---------------------------------------------------------------------------
  static const Duration connectTimeout = Duration(seconds: 6);
  static const Duration receiveTimeout = Duration(seconds: 8);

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
  static const String getRatings = '/driver/ratings';
  static const String getEarnings = '/driver/earnings';
  static const String withdrawWallet = '/driver/wallet/withdraw';
}
