class ApiConstants {
  // ---------------------------------------------------------------------------
  // SERVER CONFIGURATION
  // ---------------------------------------------------------------------------
  /// Public ngrok tunnel URL
  static const String serverUrl = 'https://7de4-2406-7400-ff03-c88a-7116-77b5-f2af-22c1.ngrok-free.app/';

  /// Global Base URL for all APIs in Namma Taxi
  static String get baseUrl {
    final clean = serverUrl.endsWith('/')
        ? serverUrl.substring(0, serverUrl.length - 1)
        : serverUrl;
    return '$clean/api';
  }

  // Local fallback hosts
  static const String pcHost = '127.0.0.1';
  static const String androidEmulatorHost = '10.0.2.2';
  static const int port = 8000;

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
  static const String rideStatusBase = '/rides';
  static const String rideHistory = '/rides/history';

  // ---------------------------------------------------------------------------
  // TIMEOUTS
  // ---------------------------------------------------------------------------
  static const Duration connectTimeout = Duration(seconds: 6);
  static const Duration receiveTimeout = Duration(seconds: 8);
}
