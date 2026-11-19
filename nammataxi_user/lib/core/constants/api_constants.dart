class ApiConstants {
  // ---------------------------------------------------------------------------
  // SERVER CONFIGURATION - DEDICATED SERVER ONLY
  // ---------------------------------------------------------------------------
  /// Public Live Server URL (All user requests route strictly through this server)
  static const String serverUrl = 'https://pettiness-launder-cattishly.ngrok-free.dev';

  /// Global Base URL for all APIs in Namma Taxi - Strictly Server
  static String get baseUrl {
    final clean = serverUrl.trim().replaceAll(RegExp(r'/+$'), '');
    return '$clean/api';
  }

  // ---------------------------------------------------------------------------
  // API ENDPOINTS
  // ---------------------------------------------------------------------------
  static const String register = '/register';
  static const String login = '/login';
  static const String profile = '/profile';
  static const String users = '/users';
  static const String check = '/check';

  // Live Ride Dispatch & Tracking Endpoints
  static const String bookRide = '/rides/book';
  static const String recordRide = '/rides/record';
  static const String rideStatusBase = '/rides';
  static const String rideHistory = '/rides/history';

  // ---------------------------------------------------------------------------
  // TIMEOUTS
  // ---------------------------------------------------------------------------
  static const Duration connectTimeout = Duration(seconds: 10);
  static const Duration receiveTimeout = Duration(seconds: 12);
}
