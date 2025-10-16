import 'dart:io';
import 'dart:convert';
import 'package:http/http.dart' as http;
import '../config/api_config.dart';
import 'api_service.dart';

/// Test Result Service for uploading and managing test results
class TestResultService {
  static final TestResultService _instance = TestResultService._internal();
  factory TestResultService() => _instance;

  TestResultService._internal();

  final _apiService = ApiService();

  /// Upload test result with files
  Future<UploadResult> uploadTestResult({
    required String testId,
    required String testType,
    required DateTime testDate,
    File? videoFile,
    File? csvFile,
    File? questionsFile,
    Map<String, dynamic>? metadata,
  }) async {
    try {
      final normalizedTestType = _normalizeTestType(testType);

      final fields = <String, String>{
        'testId': testId,
        'testType': normalizedTestType,
        'testDate': testDate.toIso8601String(),
        if (metadata != null) 'metadata': jsonEncode(metadata),
      };

      final files = <String, File>{};
      if (videoFile != null) files['video'] = videoFile;
      if (csvFile != null) files['csv'] = csvFile;
      if (questionsFile != null) files['questions'] = questionsFile;

      final response = await _apiService.uploadMultipart(
        endpoint: ApiConfig.uploadTestResultEndpoint,
        fields: fields,
        files: files,
      );

      final responseBody = await response.stream.bytesToString();

      if (response.statusCode == 201) {
        final data = jsonDecode(responseBody);
        return UploadResult(
          success: true,
          testResultId: data['data']['testResult']['id'],
        );
      } else {
        final error = jsonDecode(responseBody);
        return UploadResult(
          success: false,
          error: error['message'] ?? 'Upload failed',
        );
      }
    } catch (e) {
      return UploadResult(
        success: false,
        error: 'Upload error: ${e.toString()}',
      );
    }
  }

  /// Get test results for current patient
  Future<List<TestResult>> getTestResults({
    String? testType,
    int limit = 10,
    int offset = 0,
  }) async {
    try {
      final queryParams = <String, String>{
        'limit': limit.toString(),
        'offset': offset.toString(),
        if (testType != null) 'testType': _normalizeTestType(testType),
      };

      final response = await _apiService.get(
        ApiConfig.getTestResultsEndpoint,
        queryParams: queryParams,
      );

      if (response.statusCode == 200) {
        final data = jsonDecode(response.body);
        final results = data['data']['testResults'] as List;
        return results.map((json) => TestResult.fromJson(json)).toList();
      }

      return [];
    } catch (e) {
      print('Error fetching test results: $e');
      return [];
    }
  }

  String _normalizeTestType(String testType) {
    switch (testType.toUpperCase()) {
      case 'AUD':
      case 'AUDIOMETRY':
        return 'AUDIOMETRY';
      case 'BPPV':
        return 'BPPV';
      case 'LOUDNESS':
        return 'LOUDNESS';
      case 'SPEECH_IN_NOISE':
      case 'SPEECH-IN-NOISE':
      case 'SPEECHINOISE':
        return 'SPEECH_IN_NOISE';
      default:
        return testType;
    }
  }

  /// Get test result by ID
  Future<TestResult?> getTestResultById(String id) async {
    try {
      final response = await _apiService.get('${ApiConfig.getTestResultsEndpoint}/$id');

      if (response.statusCode == 200) {
        final data = jsonDecode(response.body);
        return TestResult.fromJson(data['data']['testResult']);
      }

      return null;
    } catch (e) {
      print('Error fetching test result: $e');
      return null;
    }
  }

  /// Delete test result
  Future<bool> deleteTestResult(String id) async {
    try {
      final response = await _apiService.delete('${ApiConfig.getTestResultsEndpoint}/$id');
      return response.statusCode == 200;
    } catch (e) {
      print('Error deleting test result: $e');
      return false;
    }
  }

  /// Get download URL for test file
  Future<String?> getDownloadUrl(String testResultId, String fileType) async {
    try {
      final response = await _apiService.get(
        '${ApiConfig.getTestResultsEndpoint}/$testResultId/download/$fileType',
      );

      if (response.statusCode == 200) {
        final data = jsonDecode(response.body);
        return data['data']['downloadUrl'];
      }

      return null;
    } catch (e) {
      print('Error getting download URL: $e');
      return null;
    }
  }
}

/// Upload Result
class UploadResult {
  final bool success;
  final String? testResultId;
  final String? error;

  UploadResult({
    required this.success,
    this.testResultId,
    this.error,
  });
}

/// Test Result Model
class TestResult {
  final String id;
  final String patientId;
  final String testId;
  final String testType;
  final DateTime testDate;
  final String? videoUrl;
  final String? csvUrl;
  final String? questionsUrl;
  final Map<String, dynamic>? metadata;
  final Map<String, dynamic>? analysis;
  final String? summary;
  final DateTime createdAt;

  TestResult({
    required this.id,
    required this.patientId,
    required this.testId,
    required this.testType,
    required this.testDate,
    this.videoUrl,
    this.csvUrl,
    this.questionsUrl,
    this.metadata,
    this.analysis,
    this.summary,
    required this.createdAt,
  });

  factory TestResult.fromJson(Map<String, dynamic> json) {
    return TestResult(
      id: json['id'],
      patientId: json['patientId'],
      testId: json['testId'],
      testType: json['testType'],
      testDate: DateTime.parse(json['testDate']),
      videoUrl: json['videoUrl'],
      csvUrl: json['csvUrl'],
      questionsUrl: json['questionsUrl'],
      metadata: json['metadata'],
      analysis: json['analysis'],
      summary: json['summary'],
      createdAt: DateTime.parse(json['createdAt']),
    );
  }

  bool get hasVideo => videoUrl != null;
  bool get hasCsv => csvUrl != null;
  bool get hasQuestions => questionsUrl != null;
}
