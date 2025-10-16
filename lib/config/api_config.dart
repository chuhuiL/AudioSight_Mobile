/// API Configuration for AudioSight Backend
class ApiConfig {
  // Base URL - Change this based on environment
  // IMPORTANT: Use your computer's IP address, NOT localhost
  // Find your IP: ifconfig (Mac/Linux) or ipconfig (Windows)
  static const String baseUrl = 'http://192.168.50.59:5001'; // Development - Your machine's IP
  // static const String baseUrl = 'http://localhost:5001'; // Only works in iOS Simulator
  // static const String baseUrl = 'https://api.audiosight.com'; // Production

  // API Endpoints
  static const String loginEndpoint = '/api/auth/login';
  static const String registerEndpoint = '/api/auth/register';
  static const String refreshEndpoint = '/api/auth/refresh';
  static const String logoutEndpoint = '/api/auth/logout';
  static const String getMeEndpoint = '/api/auth/me';
  static const String forgotPasswordEndpoint = '/api/auth/forgot-password';
  static const String resetPasswordEndpoint = '/api/auth/reset-password';

  // Mobile endpoints
  static const String uploadTestResultEndpoint = '/api/mobile/test-results';
  static const String getTestResultsEndpoint = '/api/mobile/test-results';

  // Presigned URL Upload Endpoints (NEW - Recommended for better performance)
  static const String getPresignedUploadUrlEndpoint = '/api/mobile/test-results/presigned-upload';
  static const String confirmUploadEndpoint = '/api/mobile/test-results/confirm-upload';

  // Timeout settings
  static const Duration connectionTimeout = Duration(seconds: 30);
  static const Duration receiveTimeout = Duration(minutes: 5); // For file uploads

  // Token storage keys
  static const String accessTokenKey = 'access_token';
  static const String refreshTokenKey = 'refresh_token';
  static const String userRoleKey = 'user_role';
  static const String userIdKey = 'user_id';
  static const String patientIdKey = 'patient_id';
}
