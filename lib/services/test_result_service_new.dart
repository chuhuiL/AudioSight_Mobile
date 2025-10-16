import 'dart:io';
import 'dart:convert';
import 'package:http/http.dart' as http;
import '../config/api_config.dart';
import 'api_service.dart';

/// Test Result Service with S3 Presigned URL Upload (Fast & Reliable)
class TestResultService {
  static final TestResultService _instance = TestResultService._internal();
  factory TestResultService() => _instance;

  TestResultService._internal();

  final _apiService = ApiService();

  /// Upload test result using presigned URLs (RECOMMENDED - Fast direct to S3)
  ///
  /// This method uploads files directly to S3 using presigned URLs, which is:
  /// - 10-50x faster than uploading through backend
  /// - More reliable on mobile networks
  /// - Provides upload progress tracking
  /// - No backend bandwidth usage
  ///
  /// [participantId] is optional and only used by admin users for research studies
  Future<UploadResult> uploadTestResultWithPresignedUrl({
    required String testId,
    required String testType,
    required DateTime testDate,
    File? videoFile,
    File? csvFile,
    File? questionsFile,
    Map<String, dynamic>? metadata,
    String? participantId,
    Function(String fileType, double progress)? onProgress,
  }) async {
    try {
      final normalizedTestType = _normalizeTestType(testType);

      // Step 1: Request presigned URLs from backend
      final files = <Map<String, dynamic>>[];

      if (videoFile != null) {
        files.add({
          'fileType': 'video',
          'contentType': 'video/mp4',
          'fileName': videoFile.path.split('/').last,
        });
      }

      if (csvFile != null) {
        files.add({
          'fileType': 'csv',
          'contentType': 'text/csv',
          'fileName': csvFile.path.split('/').last,
        });
      }

      if (questionsFile != null) {
        files.add({
          'fileType': 'questions',
          'contentType': 'application/json',
          'fileName': questionsFile.path.split('/').last,
        });
      }

      final presignedResponse = await _apiService.post(
        ApiConfig.getPresignedUploadUrlEndpoint,
        body: {
          'testId': testId,
          'testType': normalizedTestType,
          'files': files,
        },
      );

      if (presignedResponse.statusCode != 200) {
        final error = jsonDecode(presignedResponse.body);
        return UploadResult(
          success: false,
          error: error['message'] ?? 'Failed to get upload URLs',
        );
      }

      final presignedData = jsonDecode(presignedResponse.body);
      final uploadUrls = presignedData['data']['uploadUrls'];

      // Step 2: Upload files directly to S3 with progress tracking
      final uploadedFiles = <String, dynamic>{};

      for (final fileType in ['video', 'csv', 'questions']) {
        if (uploadUrls[fileType] == null) continue;

        File? file;
        if (fileType == 'video') file = videoFile;
        else if (fileType == 'csv') file = csvFile;
        else if (fileType == 'questions') file = questionsFile;

        if (file == null) continue;

        final uploadUrl = uploadUrls[fileType]['uploadUrl'];
        final key = uploadUrls[fileType]['key'];
        final contentType = uploadUrls[fileType]['fileType'] == 'video'
            ? 'video/mp4'
            : uploadUrls[fileType]['fileType'] == 'csv'
                ? 'text/csv'
                : 'application/json';

        // Upload to S3 with progress
        final s3UploadSuccess = await _uploadToS3WithProgress(
          uploadUrl: uploadUrl,
          file: file,
          contentType: contentType,
          onProgress: (progress) {
            if (onProgress != null) {
              onProgress(fileType, progress);
            }
          },
        );

        if (!s3UploadSuccess) {
          return UploadResult(
            success: false,
            error: 'Failed to upload $fileType to S3',
          );
        }

        uploadedFiles[fileType] = {'key': key};
      }

      // Step 3: Confirm upload and create database record
      final confirmResponse = await _apiService.post(
        ApiConfig.confirmUploadEndpoint,
        body: {
          'testId': testId,
          'testType': normalizedTestType,
          'testDate': testDate.toIso8601String(),
          'metadata': metadata,
          'uploadedFiles': uploadedFiles,
          if (participantId != null && participantId.isNotEmpty)
            'participantId': participantId,
        },
      );

      if (confirmResponse.statusCode == 201) {
        final data = jsonDecode(confirmResponse.body);
        return UploadResult(
          success: true,
          testResultId: data['data']['testResult']['id'],
        );
      } else {
        final error = jsonDecode(confirmResponse.body);
        return UploadResult(
          success: false,
          error: error['message'] ?? 'Failed to confirm upload',
        );
      }
    } catch (e) {
      return UploadResult(
        success: false,
        error: 'Upload error: ${e.toString()}',
      );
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

  /// Upload file directly to S3 using presigned URL with progress tracking
  Future<bool> _uploadToS3WithProgress({
    required String uploadUrl,
    required File file,
    required String contentType,
    required Function(double) onProgress,
  }) async {
    try {
      final fileBytes = await file.readAsBytes();
      final fileLength = fileBytes.length;

      final request = http.StreamedRequest('PUT', Uri.parse(uploadUrl));
      request.headers['Content-Type'] = contentType;
      request.headers['Content-Length'] = fileLength.toString();

      // Stream file with progress tracking
      int bytesSent = 0;
      final stream = Stream.fromIterable(
        List.generate(
          (fileLength / 8192).ceil(),
          (index) {
            final start = index * 8192;
            final end = (start + 8192 < fileLength) ? start + 8192 : fileLength;
            return fileBytes.sublist(start, end);
          },
        ),
      );

      stream.listen(
        (chunk) {
          request.sink.add(chunk);
          bytesSent += chunk.length;
          final progress = bytesSent / fileLength;
          onProgress(progress);
        },
        onDone: () {
          request.sink.close();
        },
        onError: (error) {
          request.sink.addError(error);
          request.sink.close();
        },
      );

      final response = await request.send();
      return response.statusCode == 200;
    } catch (e) {
      print('S3 upload error: $e');
      return false;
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
        if (testType != null) 'testType': testType,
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
