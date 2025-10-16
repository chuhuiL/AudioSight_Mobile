import 'dart:io';
import 'package:http/http.dart' as http;
import 'package:http_parser/http_parser.dart';
import 'dart:convert';
import 'package:flutter_secure_storage/flutter_secure_storage.dart';
import '../config/api_config.dart';

/// API Service for making HTTP requests to AudioSight backend
class ApiService {
  static final ApiService _instance = ApiService._internal();
  factory ApiService() => _instance;

  ApiService._internal();

  final _storage = const FlutterSecureStorage();
  String? _accessToken;

  /// Initialize access token from secure storage
  Future<void> init() async {
    _accessToken = await _storage.read(key: ApiConfig.accessTokenKey);
  }

  /// Get current access token
  Future<String?> getAccessToken() async {
    _accessToken ??= await _storage.read(key: ApiConfig.accessTokenKey);
    return _accessToken;
  }

  /// Set access token
  Future<void> setAccessToken(String token) async {
    _accessToken = token;
    await _storage.write(key: ApiConfig.accessTokenKey, value: token);
  }

  /// Clear access token
  Future<void> clearAccessToken() async {
    _accessToken = null;
    await _storage.delete(key: ApiConfig.accessTokenKey);
  }

  /// Get authorization headers
  Future<Map<String, String>> _getHeaders({bool includeAuth = true}) async {
    final headers = {
      'Content-Type': 'application/json',
      'Accept': 'application/json',
    };

    if (includeAuth) {
      final token = await getAccessToken();
      if (token != null) {
        headers['Authorization'] = 'Bearer $token';
      }
    }

    return headers;
  }

  /// POST request
  Future<http.Response> post(
    String endpoint, {
    Map<String, dynamic>? body,
    bool includeAuth = true,
  }) async {
    final url = Uri.parse('${ApiConfig.baseUrl}$endpoint');
    final headers = await _getHeaders(includeAuth: includeAuth);

    try {
      final response = await http
          .post(
            url,
            headers: headers,
            body: body != null ? jsonEncode(body) : null,
          )
          .timeout(ApiConfig.connectionTimeout);

      // Handle 401 - token expired, try to refresh
      if (response.statusCode == 401 && includeAuth) {
        final refreshed = await _refreshToken();
        if (refreshed) {
          // Retry request with new token
          return post(endpoint, body: body, includeAuth: includeAuth);
        }
      }

      return response;
    } catch (e) {
      rethrow;
    }
  }

  /// GET request
  Future<http.Response> get(
    String endpoint, {
    Map<String, String>? queryParams,
    bool includeAuth = true,
  }) async {
    var url = Uri.parse('${ApiConfig.baseUrl}$endpoint');
    if (queryParams != null && queryParams.isNotEmpty) {
      url = url.replace(queryParameters: queryParams);
    }

    final headers = await _getHeaders(includeAuth: includeAuth);

    try {
      final response = await http
          .get(url, headers: headers)
          .timeout(ApiConfig.connectionTimeout);

      // Handle 401 - token expired
      if (response.statusCode == 401 && includeAuth) {
        final refreshed = await _refreshToken();
        if (refreshed) {
          return get(endpoint, queryParams: queryParams, includeAuth: includeAuth);
        }
      }

      return response;
    } catch (e) {
      rethrow;
    }
  }

  /// DELETE request
  Future<http.Response> delete(
    String endpoint, {
    bool includeAuth = true,
  }) async {
    final url = Uri.parse('${ApiConfig.baseUrl}$endpoint');
    final headers = await _getHeaders(includeAuth: includeAuth);

    try {
      final response = await http
          .delete(url, headers: headers)
          .timeout(ApiConfig.connectionTimeout);

      // Handle 401
      if (response.statusCode == 401 && includeAuth) {
        final refreshed = await _refreshToken();
        if (refreshed) {
          return delete(endpoint, includeAuth: includeAuth);
        }
      }

      return response;
    } catch (e) {
      rethrow;
    }
  }

  /// Upload multipart file
  Future<http.StreamedResponse> uploadMultipart({
    required String endpoint,
    required Map<String, String> fields,
    required Map<String, File> files,
    bool includeAuth = true,
  }) async {
    final url = Uri.parse('${ApiConfig.baseUrl}$endpoint');
    final request = http.MultipartRequest('POST', url);

    // Add authorization header
    if (includeAuth) {
      final token = await getAccessToken();
      if (token != null) {
        request.headers['Authorization'] = 'Bearer $token';
      }
    }

    // Add fields
    request.fields.addAll(fields);

    // Add files
    for (final entry in files.entries) {
      final file = entry.value;
      final filename = file.path.split('/').last;

      // Determine content type based on file extension
      MediaType? contentType;
      if (filename.endsWith('.mp4')) {
        contentType = MediaType('video', 'mp4');
      } else if (filename.endsWith('.csv')) {
        contentType = MediaType('text', 'csv');
      } else if (filename.endsWith('.json')) {
        contentType = MediaType('application', 'json');
      }

      request.files.add(
        await http.MultipartFile.fromPath(
          entry.key,
          file.path,
          contentType: contentType,
        ),
      );
    }

    try {
      final response = await request.send().timeout(ApiConfig.receiveTimeout);

      // Handle 401
      if (response.statusCode == 401 && includeAuth) {
        final refreshed = await _refreshToken();
        if (refreshed) {
          return uploadMultipart(
            endpoint: endpoint,
            fields: fields,
            files: files,
            includeAuth: includeAuth,
          );
        }
      }

      return response;
    } catch (e) {
      rethrow;
    }
  }

  /// Refresh access token
  Future<bool> _refreshToken() async {
    try {
      final refreshToken = await _storage.read(key: ApiConfig.refreshTokenKey);
      if (refreshToken == null) {
        return false;
      }

      final response = await http.post(
        Uri.parse('${ApiConfig.baseUrl}${ApiConfig.refreshEndpoint}'),
        headers: {
          'Content-Type': 'application/json',
          'Cookie': 'refreshToken=$refreshToken',
        },
      );

      if (response.statusCode == 200) {
        final data = jsonDecode(response.body);
        final newAccessToken = data['data']['accessToken'];
        await setAccessToken(newAccessToken);
        return true;
      }

      // Refresh failed, clear tokens
      await clearAccessToken();
      await _storage.delete(key: ApiConfig.refreshTokenKey);
      return false;
    } catch (e) {
      return false;
    }
  }

  /// Parse JSON response
  Map<String, dynamic> parseResponse(http.Response response) {
    if (response.statusCode >= 200 && response.statusCode < 300) {
      return jsonDecode(response.body);
    } else {
      final error = jsonDecode(response.body);
      throw ApiException(
        statusCode: response.statusCode,
        message: error['message'] ?? 'Unknown error occurred',
      );
    }
  }
}

/// API Exception
class ApiException implements Exception {
  final int statusCode;
  final String message;

  ApiException({required this.statusCode, required this.message});

  @override
  String toString() => 'ApiException($statusCode): $message';
}
