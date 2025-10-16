// ignore_for_file: avoid_unnecessary_containers

import 'dart:io';

import 'package:audiosight/services/test_result_service.dart';
import 'package:audiosight/widgets/resultCard.dart';
import 'package:flutter/material.dart';
import 'package:open_filex/open_filex.dart';
import 'package:path/path.dart' as Path;
import 'package:provider/provider.dart';

class ResultscreenNew extends StatefulWidget {
  const ResultscreenNew(
      {super.key,
      required this.filePaths,
      required this.testId,
      required this.origin});

  final Map<String, List<String>> filePaths;
  final String testId;
  final String origin;

  @override
  State<ResultscreenNew> createState() => _ResultscreenNewState();
}

class _ResultscreenNewState extends State<ResultscreenNew> {
  final _testResultService = TestResultService();

  @override
  void initState() {
    super.initState();
  }

  void _showLoadingDialog() {
    showAdaptiveDialog(
      useRootNavigator: false,
      context: context,
      barrierDismissible: false,
      builder: (BuildContext context) {
        return const Dialog(
          child: Padding(
            padding: EdgeInsets.all(16.0),
            child: Row(
              mainAxisSize: MainAxisSize.min,
              children: [
                CircularProgressIndicator(),
                SizedBox(width: 16.0),
                Text("Uploading..."),
              ],
            ),
          ),
        );
      },
    );
  }

  /// Upload test results using the new backend API
  Future<void> uploadFiles() async {
    _showLoadingDialog();

    try {
      // Determine test type based on filePaths keys
      String testType = 'OTHER';
      if (widget.filePaths.containsKey('Left Dix-Hallpike') ||
          widget.filePaths.containsKey('Right Dix-Hallpike')) {
        testType = 'BPPV';
      } else if (widget.filePaths.containsKey('audiometry')) {
        testType = 'AUDIOMETRY';
      } else if (widget.filePaths.containsKey('loudness')) {
        testType = 'LOUDNESS';
      } else if (widget.filePaths.containsKey('SNR')) {
        testType = 'SPEECH_IN_NOISE';
      }

      // Collect all files
      File? videoFile;
      File? csvFile;
      File? questionsFile;

      // Find files from the map
      for (final paths in widget.filePaths.values) {
        for (final path in paths) {
          final lowerPath = path.toLowerCase();

          if ((lowerPath.endsWith('.mp4') || lowerPath.endsWith('.mov')) && videoFile == null) {
            videoFile = File(path);
          } else if (lowerPath.endsWith('.csv') && csvFile == null) {
            csvFile = File(path);
          } else if (lowerPath.endsWith('.json') && questionsFile == null) {
            questionsFile = File(path);
          }
        }
      }

      // Create metadata
      final metadata = {
        'origin': widget.origin,
        'testDetails': widget.filePaths.keys.toList(),
        'deviceInfo': 'Flutter Mobile App',
      };

      // Upload using new API
      final result = await _testResultService.uploadTestResult(
        testId: widget.testId,
        testType: testType,
        testDate: DateTime.now(),
        videoFile: videoFile,
        csvFile: csvFile,
        questionsFile: questionsFile,
        metadata: metadata,
      );

      Navigator.of(context).pop(); // Close loading dialog

      if (result.success) {
        ScaffoldMessenger.of(context).showSnackBar(
          const SnackBar(
            content: Text('Upload Successful!'),
            backgroundColor: Colors.green,
          ),
        );
      } else {
        ScaffoldMessenger.of(context).showSnackBar(
          SnackBar(
            content: Text('Upload Failed: ${result.error}'),
            backgroundColor: Colors.red,
          ),
        );
      }
    } catch (e) {
      Navigator.of(context).pop(); // Close loading dialog
      ScaffoldMessenger.of(context).showSnackBar(
        SnackBar(
          content: Text('Upload Error: ${e.toString()}'),
          backgroundColor: Colors.red,
        ),
      );
    }
  }

  @override
  Widget build(BuildContext context) {
    return Scaffold(
        appBar: AppBar(
          title: const Text(
            "Result",
            style: TextStyle(
                color: Color(0xff2B85FF), fontWeight: FontWeight.bold),
          ),
          centerTitle: true,
          backgroundColor: Colors.white,
          surfaceTintColor: Colors.transparent,
          shadowColor: Colors.grey[300],
          elevation: 1,
        ),
        body: SingleChildScrollView(
          child: Column(
            children: [
              const Padding(
                padding: EdgeInsets.fromLTRB(12, 20, 0, 10),
                child: Row(
                  children: [
                    Text(
                      "Suggestion",
                      style: TextStyle(fontSize: 20),
                    ),
                  ],
                ),
              ),
              ResultCard(
                title: "Left Dix-Hallpike",
                resultNormal: false,
                details:
                    "Abnormal test result - patients loses focus with quick head movement indication VOR is not intact",
              ),
              const SizedBox(
                height: 10,
              ),
              ResultCard(
                title: "Nystagmus",
                resultNormal: false,
                details: "Bidirectional or vertical nystagmus detected",
              ),
              const SizedBox(
                height: 10,
              ),
              ResultCard(
                title: "Skew Test",
                resultNormal: true,
                details: "Normal, no skew",
              ),
              const SizedBox(
                height: 15,
              ),
              Padding(
                padding: const EdgeInsets.all(8.0),
                child: Container(
                  width: double.infinity,
                  decoration: BoxDecoration(
                      color: const Color(0xffEFF6FF),
                      borderRadius: BorderRadius.circular(7),
                      shape: BoxShape.rectangle,
                      border: Border.all(
                        color: const Color(0xff2563EB),
                        width: 2,
                      )),
                  child: const Padding(
                    padding: EdgeInsets.all(8.0),
                    child: Row(
                      mainAxisAlignment: MainAxisAlignment.start,
                      crossAxisAlignment: CrossAxisAlignment.start,
                      children: [
                        Icon(
                          Icons.info_outline,
                          color: Color(0xff2563EB),
                        ),
                        SizedBox(
                          width: 10,
                        ),
                        Expanded(
                          child: Column(
                            mainAxisAlignment: MainAxisAlignment.start,
                            crossAxisAlignment: CrossAxisAlignment.start,
                            children: [
                              Text(
                                "You might have Vestibular neuritis",
                                style: TextStyle(
                                    color: Color(0xff2563EB), fontSize: 20),
                              ),
                              SizedBox(
                                height: 10,
                              ),
                              Text(
                                "Based on your test results, this condition affects the inner ear and can cause dizziness and balance issues.",
                                style: TextStyle(
                                    color: Color(0xff2563EB), fontSize: 16),
                              )
                            ],
                          ),
                        ),
                      ],
                    ),
                  ),
                ),
              ),
              const SizedBox(height: 20),
              ElevatedButton(
                onPressed: () => uploadFiles(),
                style: ElevatedButton.styleFrom(
                  backgroundColor: const Color(0xff2B85FF),
                  foregroundColor: Colors.white,
                  padding: const EdgeInsets.symmetric(
                    horizontal: 32,
                    vertical: 16,
                  ),
                ),
                child: const Text(
                  "Upload to Cloud",
                  style: TextStyle(fontSize: 16),
                ),
              ),
              const SizedBox(height: 20),
            ],
          ),
        ));
  }
}
