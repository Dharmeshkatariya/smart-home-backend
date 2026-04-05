class ApiConfig {
  // For Android Emulator (your computer's localhost)
  static const String baseUrl = 'http://10.0.2.2:3000/api';

  // For iOS Simulator
  // static const String baseUrl = 'http://localhost:3000/api';

  // For Physical Device (replace with your computer's IP)
  // static const String baseUrl = 'http://192.168.1.100:3000/api';

  // For Production
  // static const String baseUrl = 'https://yourdomain.com/api';

  static const Duration timeout = Duration(seconds: 30);

  // Auth Endpoints
  static const String login = '/auth/login';
  static const String register = '/auth/register';
  static const String logout = '/auth/logout';
  static const String me = '/auth/me';
  static const String validate = '/auth/validate';
  static const String refresh = '/auth/refresh-token';
}