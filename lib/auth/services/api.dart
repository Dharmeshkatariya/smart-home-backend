import 'dart:convert';
import 'package:http/http.dart' as http;
import 'package:flutter_secure_storage/flutter_secure_storage.dart';
import 'package:smart_home_v2/auth/models/auth_user.dart';
import 'package:smart_home_v2/auth/services/auth_service.dart';
import 'package:smart_home_v2/core/config/api_config.dart';

class ApiAuthService implements AuthService {
  static const String _tokenKey = 'auth_token';
  static const String _userKey = 'auth_user';
  static const String _refreshTokenKey = 'refresh_token';

  final FlutterSecureStorage _storage = const FlutterSecureStorage();
  String? _cachedToken;

  @override
  Future<AuthUser> login(String username, String password) async {
    try {
      print('🌐 Attempting login to: ${ApiConfig.baseUrl}${ApiConfig.login}');

      final response = await http.post(
        Uri.parse('${ApiConfig.baseUrl}${ApiConfig.login}'),
        headers: {'Content-Type': 'application/json'},
        body: jsonEncode({
          'username': username,
          'password': password,
        }),
      ).timeout(ApiConfig.timeout);

      print('📡 Response status: ${response.statusCode}');
      print('📡 Response body: ${response.body}');

      if (response.statusCode == 200 || response.statusCode == 201) {
        final Map<String, dynamic> data = jsonDecode(response.body);

        // Check if success is true
        if (data['success'] != true) {
          throw Exception(data['message'] ?? 'Login failed');
        }

        // Extract data from response
        final responseData = data['data'];

        // Get user info
        final Map<String, dynamic> userData = responseData['user'];
        final String token = responseData['accessToken'];

        // Create AuthUser object
        final authUser = AuthUser(
          id: userData['id'].toString(),
          email: userData['email'],
          username: userData['username'],
          fullName: userData['fullName'],
          role: userData['role'],
          token: token,
        );

        // Save auth data securely
        await _saveAuthData(token, authUser.toJson(), null);
        _cachedToken = token;

        print('✅ Login successful for user: ${authUser.email}');
        return authUser;
      } else if (response.statusCode == 401) {
        throw Exception('Invalid username or password');
      } else {
        final error = jsonDecode(response.body);
        throw Exception(error['message'] ?? 'Login failed');
      }
    } catch (e) {
      print('❌ Login error: $e');
      throw Exception('Login error: ${e.toString()}');
    }
  }

  @override
  Future<void> logout() async {
    try {
      final token = await _getToken();
      if (token != null) {
        await http.post(
          Uri.parse('${ApiConfig.baseUrl}${ApiConfig.logout}'),
          headers: {
            'Content-Type': 'application/json',
            'Authorization': 'Bearer $token',
          },
        ).timeout(ApiConfig.timeout);
      }
    } catch (e) {
      print('Logout API error: $e');
    } finally {
      // Always clear local data
      await _clearAuthData();
      _cachedToken = null;
      print('🔓 User logged out');
    }
  }

  @override
  Future<AuthUser?> getCurrentUser() async {
    try {
      final token = await _storage.read(key: _tokenKey);
      if (token == null) return null;

      // Try to validate token with backend
      final response = await http.get(
        Uri.parse('${ApiConfig.baseUrl}${ApiConfig.validate}'),
        headers: {
          'Authorization': 'Bearer $token',
        },
      ).timeout(ApiConfig.timeout);

      if (response.statusCode == 200) {
        final userJson = await _storage.read(key: _userKey);
        if (userJson != null) {
          _cachedToken = token;
          return AuthUser.fromJson(jsonDecode(userJson));
        }
      } else if (response.statusCode == 401) {
        // Token expired, clear it
        await _clearAuthData();
        _cachedToken = null;
      }
    } catch (e) {
      print('Token validation error: $e');
      // If can't validate, return cached user if exists
      final userJson = await _storage.read(key: _userKey);
      if (userJson != null && _cachedToken != null) {
        return AuthUser.fromJson(jsonDecode(userJson));
      }
    }
    return null;
  }

  Future<String?> _refreshToken() async {
    try {
      final refreshToken = await _storage.read(key: _refreshTokenKey);
      if (refreshToken == null) return null;

      final response = await http.post(
        Uri.parse('${ApiConfig.baseUrl}${ApiConfig.refresh}'),
        headers: {'Content-Type': 'application/json'},
        body: jsonEncode({'refreshToken': refreshToken}),
      ).timeout(ApiConfig.timeout);

      if (response.statusCode == 200) {
        final data = jsonDecode(response.body);
        final newToken = data['token'] ?? data['accessToken'];
        await _storage.write(key: _tokenKey, value: newToken);
        return newToken;
      }
    } catch (e) {
      print('Token refresh error: $e');
    }
    return null;
  }

  // Register new user
  Future<AuthUser> register({
    required String username,
    required String email,
    required String password,
    String? fullName,
  }) async {
    try {
      print('📝 Registering user: $email');

      final response = await http.post(
        Uri.parse('${ApiConfig.baseUrl}${ApiConfig.register}'),
        headers: {'Content-Type': 'application/json'},
        body: jsonEncode({
          'username': username,
          'email': email,
          'password': password,
          'fullName': fullName,
        }),
      ).timeout(ApiConfig.timeout);

      print('📡 Response status: ${response.statusCode}');
      print('📡 Response body: ${response.body}');

      if (response.statusCode == 201 || response.statusCode == 200) {
        final Map<String, dynamic> data = jsonDecode(response.body);

        if (data['success'] != true) {
          throw Exception(data['message'] ?? 'Registration failed');
        }

        final responseData = data['data'];
        final userData = responseData['user'];
        final token = responseData['accessToken'];

        final authUser = AuthUser(
          id: userData['id'].toString(),
          email: userData['email'],
          username: userData['username'],
          fullName: userData['fullName'],
          role: userData['role'],
          token: token,
        );

        await _saveAuthData(token, authUser.toJson(), null);
        _cachedToken = token;

        print('✅ Registration successful for: $email');
        return authUser;
      } else {
        final error = jsonDecode(response.body);
        throw Exception(error['message'] ?? 'Registration failed');
      }
    } catch (e) {
      print('❌ Registration error: $e');
      throw Exception('Registration error: ${e.toString()}');
    }
  }

  Future<void> _saveAuthData(String token, Map<String, dynamic> user, String? refreshToken) async {
    await _storage.write(key: _tokenKey, value: token);
    await _storage.write(key: _userKey, value: jsonEncode(user));
    if (refreshToken != null) {
      await _storage.write(key: _refreshTokenKey, value: refreshToken);
    }
  }

  Future<void> _clearAuthData() async {
    await _storage.delete(key: _tokenKey);
    await _storage.delete(key: _userKey);
    await _storage.delete(key: _refreshTokenKey);
  }

  Future<String?> _getToken() async {
    if (_cachedToken != null) return _cachedToken;
    return await _storage.read(key: _tokenKey);
  }
}