// ignore_for_file: avoid_unnecessary_containers

import 'dart:io';

import 'package:amplify_auth_cognito/amplify_auth_cognito.dart';
import 'package:amplify_flutter/amplify_flutter.dart';
import 'package:audiosight/widgets/resultCard.dart';
import 'package:flutter/material.dart';
import 'package:http/http.dart' as http;
import 'package:http_parser/http_parser.dart';
import 'package:open_filex/open_filex.dart';
import 'package:path/path.dart' as Path;
import 'package:provider/provider.dart';
import 'dart:convert';
import 'package:uuid/uuid.dart';

class Resultscreen extends StatefulWidget {
  const Resultscreen(
      {super.key,
      required this.filePaths,
      required this.testId,
      required this.origin});

  final Map<String, List<String>> filePaths;
  final String testId;
  final String origin;

  @override
  State<Resultscreen> createState() => _ResultscreenState();
}

class _ResultscreenState extends State<Resultscreen> {
  var uuid = const Uuid();
  @override
  void initState() {
    // TODO: implement initState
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
    _showLoadingDialog();
    try {
      // Get patient_id (Cognito user sub)
      AuthUser user = await Amplify.Auth.getCurrentUser();
      String patientId = user.userId;
      // final atts = await Amplify.Auth.fetchUserAttributes();
      // final attributesMap = {
      //   for (var attr in atts) attr.userAttributeKey.key: attr.value,
      // };
      // final testID =
      // "${attributesMap["family_name"]}_${attributesMap["given_name"]}_${DateTime.now()}";

      for (final entry in widget.filePaths.entries) {
        final k = entry.key;
        final v = entry.value;
        if (k == 'question') {
          final result = await Amplify.Storage.uploadFile(
            localFile: AWSFile.fromPath(v[0]),
            path: StoragePath.fromString(
              'uploads/$patientId/${widget.testId}/${Path.basename(v[0])}',
            ),
          ).result;
          safePrint('Uploaded file: ${result.uploadedItem.path}');
        } else {
          for (final path in v) {
            final result = await Amplify.Storage.uploadFile(
              localFile: AWSFile.fromPath(path),
              path: StoragePath.fromString(
                'uploads/$patientId/${widget.testId}/$k/raw/${Path.basename(path)}',
              ),
            ).result;
            safePrint('Uploaded file: ${result.uploadedItem.path}');
          }
        }
      }
      // for (String path in widget.filePaths) {
      //   final result = await Amplify.Storage.uploadFile(
      //     localFile: AWSFile.fromPath(path),
      //     path: StoragePath.fromString(
      //         'uploads/$patientId/${widget.testId}/${Path.basename(path)}'),
      //   ).result;
      //   safePrint('Uploaded file: ${result.uploadedItem.path}');
      // }

      ScaffoldMessenger.of(context).showSnackBar(
        const SnackBar(
          content: Text('Upload Succssful!'),
          backgroundColor: Colors.blue,
        ),
      );
      // var result = await Amplify.Storage.uploadFile(
      //   localFile: AWSFile.fromPath(widget.csvPath),
      //   path: StoragePath.fromString(
      //       'uploads/$patientId/$testID/${Path.basename(widget.csvPath)}'),
      // ).result;
      // safePrint('Uploaded file: ${result.uploadedItem.path}');

      // result = await Amplify.Storage.uploadFile(
      //   localFile: AWSFile.fromPath(widget.videoPath),
      //   path: StoragePath.fromString(
      //       'uploads/$patientId/$testID/${Path.basename(widget.videoPath)}'),
      // ).result;
      // safePrint('Uploaded file: ${result.uploadedItem.path}');
    } on StorageException catch (e) {
      safePrint(e.message);
    }

    Navigator.of(context).pop();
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
              // Text(
              //   "Files saved successfully",
              //   style: TextStyle(fontWeight: FontWeight.bold),
              // ),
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
              const SizedBox(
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
                                "You might have Vestibular neuritis",
                                style: TextStyle(
                                    color: Color(0xff2563EB), fontSize: 20),
                              ),
                              SizedBox(
                                height: 10,
                              ),
                              Text(
                                "Based on your test results, this condition affects the inner ear and can cause dizzness and balance issues.",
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
              ElevatedButton(
                  onPressed: () => uploadFiles(), child: const Text("Upload"))
            ],
          ),
        ));
  }
}
