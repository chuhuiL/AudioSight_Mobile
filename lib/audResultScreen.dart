import 'dart:io';

import 'package:audiosight/services/auth_service.dart';
import 'package:audiosight/services/test_result_service_new.dart';
import 'package:audiosight/widgets/resultCard.dart';
import 'package:flutter/material.dart';
import 'package:path/path.dart' as Path;

class AudResultScreen extends StatefulWidget {
  const AudResultScreen(
      {super.key,
      required this.filePaths,
      required this.testId,
      required this.origin});

  final Map<String, List<String>> filePaths;
  final String testId;
  final String origin;

  @override
  State<AudResultScreen> createState() => _AudResultScreenState();
}

class _AudResultScreenState extends State<AudResultScreen> {
  bool _isUploading = false;
  double _videoProgress = 0.0;
  double _csvProgress = 0.0;
  double _questionsProgress = 0.0;
  String _statusMessage = '';
  String _currentFile = '';
  final _authService = AuthService();
  final TextEditingController _participantIdController = TextEditingController();

  @override
  void initState() {
    super.initState();
  }

  @override
  void dispose() {
    _participantIdController.dispose();
    super.dispose();
  }

  // Show participant ID dialog for admin users
  Future<String?> _showParticipantIdDialog() async {
    _participantIdController.clear();

    return showDialog<String>(
      context: context,
      barrierDismissible: false,
      builder: (BuildContext context) {
        return AlertDialog(
          title: Row(
            children: const [
              Icon(Icons.admin_panel_settings, color: Color(0xffEC5B0D)),
              SizedBox(width: 8),
              Text('Admin: Enter Participant ID'),
            ],
          ),
          content: Column(
            mainAxisSize: MainAxisSize.min,
            crossAxisAlignment: CrossAxisAlignment.start,
            children: [
              const Text(
                'Enter a participant ID for this test:',
                style: TextStyle(fontSize: 14),
              ),
              const SizedBox(height: 16),
              TextField(
                controller: _participantIdController,
                autofocus: true,
                decoration: InputDecoration(
                  labelText: 'Participant ID',
                  hintText: 'e.g., P001, STUDY-123',
                  border: OutlineInputBorder(
                    borderRadius: BorderRadius.circular(8),
                  ),
                  prefixIcon: const Icon(Icons.badge),
                ),
                textCapitalization: TextCapitalization.characters,
              ),
              const SizedBox(height: 8),
              Text(
                'Optional: Leave empty to upload without participant ID',
                style: TextStyle(fontSize: 12, color: Colors.grey[600]),
              ),
            ],
          ),
          actions: [
            TextButton(
              onPressed: () => Navigator.of(context).pop('__CANCELLED__'),
              child: const Text('Cancel'),
            ),
            TextButton(
              onPressed: () {
                final participantId = _participantIdController.text.trim();
                Navigator.of(context).pop(participantId.isEmpty ? null : participantId);
              },
              child: const Text('Continue'),
            ),
          ],
        );
      },
    );
  }

  void _showProgressDialog() {
    showDialog(
      context: context,
      barrierDismissible: false,
      builder: (BuildContext context) {
        return StatefulBuilder(
          builder: (context, setState) {
            return Dialog(
              child: Padding(
                padding: const EdgeInsets.all(20.0),
                child: Column(
                  mainAxisSize: MainAxisSize.min,
                  children: [
                    Text(
                      'Uploading Test Results',
                      style: TextStyle(
                        fontSize: 18,
                        fontWeight: FontWeight.bold,
                      ),
                    ),
                    SizedBox(height: 20),

                    // Overall status
                    Text(
                      _statusMessage,
                      style: TextStyle(fontSize: 14, color: Colors.grey[700]),
                      textAlign: TextAlign.center,
                    ),
                    SizedBox(height: 20),

                    // Video progress
                    if (_videoProgress > 0) ...[
                      _buildProgressIndicator('Video', _videoProgress, Icons.videocam),
                      SizedBox(height: 12),
                    ],

                    // CSV progress
                    if (_csvProgress > 0) ...[
                      _buildProgressIndicator('Sensor Data', _csvProgress, Icons.data_usage),
                      SizedBox(height: 12),
                    ],

                    // Questions progress
                    if (_questionsProgress > 0) ...[
                      _buildProgressIndicator('Questions', _questionsProgress, Icons.question_answer),
                      SizedBox(height: 12),
                    ],

                    SizedBox(height: 10),
                    LinearProgressIndicator(
                      value: _getOverallProgress(),
                      backgroundColor: Colors.grey[200],
                      valueColor: AlwaysStoppedAnimation<Color>(Color(0xff2B85FF)),
                    ),
                  ],
                ),
              ),
            );
          },
        );
      },
    );
  }

  Widget _buildProgressIndicator(String label, double progress, IconData icon) {
    final percentage = (progress * 100).toInt();
    return Row(
      children: [
        Icon(icon, size: 20, color: Color(0xff2B85FF)),
        SizedBox(width: 8),
        Expanded(
          child: Column(
            crossAxisAlignment: CrossAxisAlignment.start,
            children: [
              Row(
                mainAxisAlignment: MainAxisAlignment.spaceBetween,
                children: [
                  Text(label, style: TextStyle(fontSize: 13)),
                  Text('$percentage%',
                    style: TextStyle(
                      fontSize: 13,
                      fontWeight: FontWeight.bold,
                      color: Color(0xff2B85FF),
                    ),
                  ),
                ],
              ),
              SizedBox(height: 4),
              LinearProgressIndicator(
                value: progress,
                backgroundColor: Colors.grey[200],
                valueColor: AlwaysStoppedAnimation<Color>(Color(0xff2B85FF)),
              ),
            ],
          ),
        ),
      ],
    );
  }

  double _getOverallProgress() {
    int fileCount = 0;
    double totalProgress = 0.0;

    if (_videoProgress > 0) {
      fileCount++;
      totalProgress += _videoProgress;
    }
    if (_csvProgress > 0) {
      fileCount++;
      totalProgress += _csvProgress;
    }
    if (_questionsProgress > 0) {
      fileCount++;
      totalProgress += _questionsProgress;
    }

    return fileCount > 0 ? totalProgress / fileCount : 0.0;
  }

  // Future<void> uploadFiles() async {
  //   _showLoadingDialog();
  //   // var uri = Uri.parse('http://192.168.50.197:8000/upload');
  //   var uri = Uri.parse('http://128.205.217.95:4886/upload');

  //   // Prepare the files
  //   var request = http.MultipartRequest('POST', uri);

  //   // files to upload
  //   var file1 = await http.MultipartFile.fromPath('files', widget.csvPath,
  //       contentType: MediaType('text', 'csv'));
  //   var file2 = await http.MultipartFile.fromPath('files', widget.videoPath,
  //       contentType: MediaType('video', 'mp4'));

  //   // Add files to the request
  //   request.files.add(file1);
  //   request.files.add(file2);

  //   // Define the file types
  //   request.fields['file_types'] =
  //       json.encode(['csv', 'video']); // List of file types for each file

  //   // Add the metadata (JSON string)
  //   var metadata = {
  //     'uid': Provider.of<UserProvider>(context, listen:false).uid,
  //     'upload_id': uuid.v1(),
  //     'timestamp': DateTime.now().toIso8601String(),
  //   };
  //   request.fields['description'] = json.encode(metadata);

  //   // Send the request
  //   var response = await request.send();

  //   // Check the response
  //   if (response.statusCode == 200) {
  //     print('Upload successful');
  //     ScaffoldMessenger.of(context).showSnackBar(SnackBar(content: Text("Upload successful")));
  //   } else {
  //     print('Upload failed: ${response.statusCode}');
  //     ScaffoldMessenger.of(context).showSnackBar(SnackBar(content: Text("Upload failed")));
  //   }

  //   Navigator.of(context).pop();

  // }

  Future<void> uploadFiles() async {
    if (_isUploading) return;

    // Check if user is admin and show participant ID dialog
    String? participantId;
    final currentUser = await _authService.getCurrentUser();

    if (currentUser?.isAdmin ?? false) {
      participantId = await _showParticipantIdDialog();

      // If user cancelled the dialog, don't proceed with upload
      if (participantId == '__CANCELLED__') {
        return;
      }
    }

    setState(() {
      _isUploading = true;
      _videoProgress = 0.0;
      _csvProgress = 0.0;
      _questionsProgress = 0.0;
      _statusMessage = 'Preparing upload...';
    });

    _showProgressDialog();

    try {
      final service = TestResultService();

      // Get file paths from widget
      File? videoFile;
      File? csvFile;
      File? questionsFile;

      // Extract files from the filePaths map by extension so new formats (like JSON) are included.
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

      // Upload with progress tracking
      final result = await service.uploadTestResultWithPresignedUrl(
        testId: widget.testId,
        testType: 'AUDIOMETRY',
        testDate: DateTime.now(),
        videoFile: videoFile,
        csvFile: csvFile,
        questionsFile: questionsFile,
        participantId: participantId, // Pass participant ID if admin provided it
        metadata: {
          'origin': widget.origin,
          'device': 'mobile',
        },
        onProgress: (fileType, progress) {
          setState(() {
            if (fileType == 'video') {
              _videoProgress = progress;
              _statusMessage = 'Uploading video: ${(progress * 100).toInt()}%';
            } else if (fileType == 'csv') {
              _csvProgress = progress;
              _statusMessage = 'Uploading sensor data: ${(progress * 100).toInt()}%';
            } else if (fileType == 'questions') {
              _questionsProgress = progress;
              _statusMessage = 'Uploading JSON data: ${(progress * 100).toInt()}%';
            }
          });
        },
      );

      // Close progress dialog
      Navigator.of(context).pop();

      if (result.success) {
        setState(() {
          _statusMessage = 'Upload successful!';
        });

        ScaffoldMessenger.of(context).showSnackBar(
          SnackBar(
            content: Text('Upload Successful! Test ID: ${widget.testId}'),
            backgroundColor: Colors.green,
            duration: Duration(seconds: 3),
          ),
        );
      } else {
        ScaffoldMessenger.of(context).showSnackBar(
          SnackBar(
            content: Text('Upload Failed: ${result.error ?? "Unknown error"}'),
            backgroundColor: Colors.red,
            duration: Duration(seconds: 5),
          ),
        );
      }
    } catch (e) {
      // Close progress dialog if still open
      if (Navigator.canPop(context)) {
        Navigator.of(context).pop();
      }

      ScaffoldMessenger.of(context).showSnackBar(
        SnackBar(
          content: Text('Upload Error: ${e.toString()}'),
          backgroundColor: Colors.red,
          duration: Duration(seconds: 5),
        ),
      );
    } finally {
      setState(() {
        _isUploading = false;
      });
    }
  }

  @override
  Widget build(BuildContext context) {
    return Scaffold(
        appBar: AppBar(
          title: Text(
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
              Padding(
                padding: const EdgeInsets.fromLTRB(12, 20, 0, 10),
                child: Row(
                  children: [
                    Text(
                      "Suggestion",
                      style: TextStyle(fontSize: 20),
                    ),
                  ],
                ),
              ),
              // Text(
              //   "Files saved successfully",
              //   style: TextStyle(fontWeight: FontWeight.bold),
              // ),
              ResultCard(
                title: "Light Test",
                resultNormal: false,
                details: 'You response to light is slow.',
              ),
              SizedBox(
                height: 10,
              ),
              ResultCard(
                title: "Loudness",
                resultNormal: true,
                details: 'No hearing loss detected.',
              ),
              SizedBox(
                height: 10,
              ),
              ResultCard(
                title: "Listening Effort",
                resultNormal: true,
                details: 'Normal listening effort.',
              ),
              SizedBox(
                height: 10,
              ),
              ResultCard(
                title: "Aversion",
                resultNormal: false,
                details: 'Sensitive reaction detected to sound.',
              ),
              // Padding(
              //   padding: const EdgeInsets.symmetric(horizontal: 10),
              //   child: Row(
              //     children: [
              //       Icon(Icons.dataset_outlined),
              //       Text(Path.basename(widget.csvPath)),
              //       IconButton(
              //           onPressed: () async {
              //             final result = await OpenFilex.open(widget.csvPath);
              //             print(result.message);
              //             print(result.type);
              //           },
              //           icon: Icon(Icons.open_in_new_outlined))
              //     ],
              //   ),
              // ),
              SizedBox(
                height: 15,
              ),
              // Padding(
              //   padding: const EdgeInsets.symmetric(horizontal: 10),
              //   child: Row(
              //     children: [
              //       Icon(Icons.video_collection_outlined),
              //       Expanded(
              //           child: Text(
              //         Path.basename(widget.videoPath),
              //         overflow: TextOverflow.ellipsis,
              //       )),
              //       IconButton(
              //           onPressed: () async {
              //             final result = await OpenFilex.open(widget.videoPath);
              //             print(result.message);
              //             print(result.type);
              //           },
              //           icon: Icon(Icons.open_in_new_outlined))
              //     ],
              //   ),
              // ),
              Padding(
                padding: const EdgeInsets.all(8.0),
                child: Container(
                  width: double.infinity,
                  decoration: BoxDecoration(
                      color: const Color(0xffEFF6FF),
                      borderRadius: BorderRadius.circular(7),
                      shape: BoxShape.rectangle,
                      border: BoxBorder.all(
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
                                "You might have Hyperacusis",
                                style: TextStyle(
                                    color: Color(0xff2563EB), fontSize: 20),
                              ),
                              SizedBox(
                                height: 10,
                              ),
                              Text(
                                "Based on your test results, you may experience sounds other people consider normal as uncomfortable, unbearably loud, painful or even frightening.",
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
              Padding(
                padding: const EdgeInsets.symmetric(horizontal: 20, vertical: 10),
                child: SizedBox(
                  width: double.infinity,
                  child: ElevatedButton.icon(
                    onPressed: _isUploading ? null : uploadFiles,
                    icon: _isUploading
                        ? SizedBox(
                            width: 20,
                            height: 20,
                            child: CircularProgressIndicator(
                              strokeWidth: 2,
                              valueColor: AlwaysStoppedAnimation<Color>(Colors.white),
                            ),
                          )
                        : Icon(Icons.cloud_upload, color: Colors.white),
                    label: Text(
                      _isUploading ? 'Uploading...' : 'Upload to Cloud',
                      style: TextStyle(
                        fontSize: 16,
                        fontWeight: FontWeight.bold,
                        color: Colors.white,
                      ),
                    ),
                    style: ElevatedButton.styleFrom(
                      backgroundColor: Color(0xff2B85FF),
                      padding: EdgeInsets.symmetric(vertical: 15),
                      shape: RoundedRectangleBorder(
                        borderRadius: BorderRadius.circular(8),
                      ),
                    ),
                  ),
                ),
              )
            ],
          ),
        ));
  }
}
