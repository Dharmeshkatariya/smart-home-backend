// lib/core/config/api_config.dart
class ApiConfig {
  // Production API on Render (deployed)
  static const String baseUrl = 'https://smart-home-api-yaj7.onrender.com/api';

  // For local testing (Android Emulator)
  // static const String baseUrl = 'http://10.0.2.2:3000/api';

  // For local testing (iOS Simulator)
  // static const String baseUrl = 'http://localhost:3000/api';

  static const Duration timeout = Duration(seconds: 30);

  // Auth Endpoints
  static const String login = '/auth/login';
  static const String register = '/auth/register';
  static const String logout = '/auth/logout';
  static const String me = '/auth/me';
  static const String validate = '/auth/validate';
  static const String refresh = '/auth/refresh-token';
}