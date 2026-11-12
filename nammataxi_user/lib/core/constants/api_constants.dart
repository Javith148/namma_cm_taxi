class ApiConstants {
  // ---------------------------------------------------------------------------
  // SERVER CONFIGURATION
  // ---------------------------------------------------------------------------
  /// Public ngrok tunnel URL
  static const String serverUrl = 'https://c6ce-2406-7400-ff03-d80a-5407-db76-7b4-bc3.ngrok-free.app/';

  /// Global Base URL for all APIs in Namma Taxi
  static String get baseUrl => '$serverUrl/api';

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

  // ---------------------------------------------------------------------------
  // TIMEOUTS
  // ---------------------------------------------------------------------------
  static const Duration connectTimeout = Duration(seconds: 15);
  static const Duration receiveTimeout = Duration(seconds: 15);
}
