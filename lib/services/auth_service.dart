import 'dart:convert';
import 'package:flutter_secure_storage/flutter_secure_storage.dart';
import '../config/api_config.dart';
import 'api_service.dart';

/// Authentication Service
class AuthService {
  static final AuthService _instance = AuthService._internal();
  factory AuthService() => _instance;

  AuthService._internal();

  final _apiService = ApiService();
  final _storage = const FlutterSecureStorage();

  Future<void> _storeRefreshToken(Map<String, String> headers) async {
    final setCookie = headers['set-cookie'];
    if (setCookie == null) {
      return;
    }

    final match = RegExp(r'refreshToken=([^;]+)').firstMatch(setCookie);
    final refreshToken = match?.group(1);
    if (refreshToken != null && refreshToken.isNotEmpty) {
      await _storage.write(
        key: ApiConfig.refreshTokenKey,
        value: refreshToken,
      );
    }
  }

  /// Login with email and password
  Future<LoginResult> login(String email, String password) async {
    try {
      final response = await _apiService.post(
        ApiConfig.loginEndpoint,
        body: {
          'email': email,
          'password': password,
        },
        includeAuth: false,
      );

      if (response.statusCode == 200) {
        final data = jsonDecode(response.body);
        final userData = data['data']['user'];
        final accessToken = data['data']['accessToken'];

        // Store tokens
        await _apiService.setAccessToken(accessToken);
        await _storeRefreshToken(response.headers);

        // Store user info
        await _storage.write(key: ApiConfig.userIdKey, value: userData['id']);
        await _storage.write(key: ApiConfig.userRoleKey, value: userData['role']);
        if (userData['patientId'] != null) {
          await _storage.write(
            key: ApiConfig.patientIdKey,
            value: userData['patientId'],
          );
        }

        return LoginResult(
          success: true,
          user: UserData(
            id: userData['id'],
            email: userData['email'],
            firstName: userData['firstName'],
            lastName: userData['lastName'],
            role: userData['role'],
            patientId: userData['patientId'],
          ),
        );
      } else {
        final error = jsonDecode(response.body);
        return LoginResult(
          success: false,
          error: error['message'] ?? 'Login failed',
        );
      }
    } catch (e) {
      return LoginResult(
        success: false,
        error: 'Network error: ${e.toString()}',
      );
    }
  }

  /// Register new patient account
  Future<RegisterResult> register({
    required String email,
    required String password,
    required String firstName,
    required String lastName,
    String? phone,
    String? dateOfBirth,
    String? gender,
  }) async {
    try {
      final response = await _apiService.post(
        ApiConfig.registerEndpoint,
        body: {
          'email': email,
          'password': password,
          'firstName': firstName,
          'lastName': lastName,
          if (phone != null) 'phone': phone,
          if (dateOfBirth != null) 'dateOfBirth': dateOfBirth,
          if (gender != null) 'gender': gender,
        },
        includeAuth: false,
      );

      if (response.statusCode == 201) {
        final data = jsonDecode(response.body);
        final userData = data['data']['user'];
        final accessToken = data['data']['accessToken'];

        // Store tokens
        await _apiService.setAccessToken(accessToken);
        await _storeRefreshToken(response.headers);

        // Store user info
        await _storage.write(key: ApiConfig.userIdKey, value: userData['id']);
        await _storage.write(key: ApiConfig.userRoleKey, value: userData['role']);
        if (userData['patientId'] != null) {
          await _storage.write(
            key: ApiConfig.patientIdKey,
            value: userData['patientId'],
          );
        }

        return RegisterResult(
          success: true,
          user: UserData(
            id: userData['id'],
            email: userData['email'],
            firstName: userData['firstName'],
            lastName: userData['lastName'],
            role: userData['role'],
            patientId: userData['patientId'],
          ),
        );
      } else {
        final error = jsonDecode(response.body);
        return RegisterResult(
          success: false,
          error: error['message'] ?? 'Registration failed',
        );
      }
    } catch (e) {
      return RegisterResult(
        success: false,
        error: 'Network error: ${e.toString()}',
      );
    }
  }

  /// Logout
  Future<void> logout() async {
    try {
      await _apiService.post(ApiConfig.logoutEndpoint);
    } catch (e) {
      // Ignore logout errors
    }

    // Clear all stored data
    await _apiService.clearAccessToken();
    await _storage.delete(key: ApiConfig.refreshTokenKey);
    await _storage.delete(key: ApiConfig.userIdKey);
    await _storage.delete(key: ApiConfig.userRoleKey);
    await _storage.delete(key: ApiConfig.patientIdKey);
  }

  /// Check if user is logged in
  Future<bool> isLoggedIn() async {
    final token = await _apiService.getAccessToken();
    return token != null;
  }

  /// Get current user data
  Future<UserData?> getCurrentUser() async {
    try {
      final userId = await _storage.read(key: ApiConfig.userIdKey);
      final role = await _storage.read(key: ApiConfig.userRoleKey);
      final patientId = await _storage.read(key: ApiConfig.patientIdKey);

      if (userId != null && role != null) {
        // Fetch fresh user data from API
        final response = await _apiService.get(ApiConfig.getMeEndpoint);

        if (response.statusCode == 200) {
          final data = jsonDecode(response.body);
          final userData = data['data']['user'];

          return UserData(
            id: userData['id'],
            email: userData['email'],
            firstName: userData['firstName'],
            lastName: userData['lastName'],
            role: userData['role'],
            patientId: userData['patient']?['id'],
          );
        }
      }

      return null;
    } catch (e) {
      return null;
    }
  }

  /// Get user role
  Future<String?> getUserRole() async {
    return await _storage.read(key: ApiConfig.userRoleKey);
  }

  /// Get patient ID
  Future<String?> getPatientId() async {
    return await _storage.read(key: ApiConfig.patientIdKey);
  }

  /// Request password reset
  Future<PasswordResetResult> forgotPassword(String email) async {
    try {
      final response = await _apiService.post(
        ApiConfig.forgotPasswordEndpoint,
        body: {'email': email},
        includeAuth: false,
      );

      if (response.statusCode == 200) {
        final data = jsonDecode(response.body);
        return PasswordResetResult(
          success: true,
          message: data['message'] ?? 'Password reset email sent',
        );
      } else {
        final error = jsonDecode(response.body);
        return PasswordResetResult(
          success: false,
          error: error['message'] ?? 'Failed to send reset email',
        );
      }
    } catch (e) {
      return PasswordResetResult(
        success: false,
        error: 'Error: ${e.toString()}',
      );
    }
  }

  /// Reset password with token
  Future<PasswordResetResult> resetPassword(String token, String password) async {
    try {
      final response = await _apiService.post(
        ApiConfig.resetPasswordEndpoint,
        body: {
          'token': token,
          'password': password,
        },
        includeAuth: false,
      );

      if (response.statusCode == 200) {
        final data = jsonDecode(response.body);
        return PasswordResetResult(
          success: true,
          message: data['message'] ?? 'Password reset successful',
        );
      } else {
        final error = jsonDecode(response.body);
        return PasswordResetResult(
          success: false,
          error: error['message'] ?? 'Failed to reset password',
        );
      }
    } catch (e) {
      return PasswordResetResult(
        success: false,
        error: 'Error: ${e.toString()}',
      );
    }
  }
}

/// User Data Model
class UserData {
  final String id;
  final String email;
  final String firstName;
  final String lastName;
  final String role;
  final String? patientId;

  UserData({
    required this.id,
    required this.email,
    required this.firstName,
    required this.lastName,
    required this.role,
    this.patientId,
  });

  String get displayName => '$firstName $lastName';
  bool get isAdmin => role == 'ADMIN';
  bool get isPatient => role == 'PATIENT';
}

/// Login Result
class LoginResult {
  final bool success;
  final UserData? user;
  final String? error;

  LoginResult({
    required this.success,
    this.user,
    this.error,
  });
}

/// Register Result
class RegisterResult {
  final bool success;
  final UserData? user;
  final String? error;

  RegisterResult({
    required this.success,
    this.user,
    this.error,
  });
}

/// Password Reset Result
class PasswordResetResult {
  final bool success;
  final String? message;
  final String? error;

  PasswordResetResult({
    required this.success,
    this.message,
    this.error,
  });
}
