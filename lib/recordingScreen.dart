import 'dart:async';
import 'dart:collection';
import 'dart:convert';
import 'dart:io';

import 'package:audiosight/resultScreen.dart';
import 'package:audiosight/services/auth_service.dart';
import 'package:audiosight/utils/kalmanFilter.dart';
import 'package:audiosight/utils/lineChart.dart';
import 'package:audiosight/utils/model.dart';
import 'package:camera/camera.dart';
import 'package:fl_chart/fl_chart.dart';
import 'package:flutter/material.dart';
import 'package:flutter/services.dart';
import 'package:flutter_cube/flutter_cube.dart';
import 'package:path_provider/path_provider.dart';
import 'package:path/path.dart' as Path;
import 'package:permission_handler/permission_handler.dart';
import 'package:sensors_plus/sensors_plus.dart';
import 'package:shared_preferences/shared_preferences.dart';
import 'package:wakelock_plus/wakelock_plus.dart';

import 'main.dart';

class Recordingscreen extends StatefulWidget {
  final List<String> testList;
  final Map<String, List<String>> questions;
  const Recordingscreen(
      {super.key, required this.testList, required this.questions});

  @override
  State<Recordingscreen> createState() => _RecordingscreenState();
}

class _RecordingscreenState extends State<Recordingscreen> {

  int _accCount = 0;
  int _gyroCount = 0;
  int _magCount = 0;

  late CameraController cameraController;
  bool _cameraInitialized = false;
  int cameraIndex = 0;
  bool _deviceOrientationDown = false;
  late List<CameraDescription> cameraList;
  StreamSubscription? _accelerometerSubscription;
  StreamSubscription? _gyroscopeSubscription;
  StreamSubscription? _magnetometerSubscription;
  late File _csvFile;
  late String _filePath;
  late int _counter;
  late double maxZoom;
  late double minZoom;
  late double zoom;
  final gyroBuffer = StringBuffer();
  final accBuffer = StringBuffer();
  final magBuffer = StringBuffer();
  Duration sensorInterval = Duration(milliseconds: 10);
  DateTime? recordingStart;
  int _motionStartTimeMili = 0;
  DateTime lastDetected = DateTime.now();
  Duration impulseInterval = Duration(seconds: 2);
  final double accConstant = Platform.isIOS ? -9.81 : 1;
  Vector3 _accEvent = Vector3.zero();
  Vector3 _gyroEvent = Vector3.zero();
  Vector3 _magEvent = Vector3.zero();
  KalmanFilter3D _kalmanFilter = KalmanFilter3D();
  Offset? tapPosition;
  final GlobalKey _cameraPreviewKey = GlobalKey();
  List<(DateTime, double)> accData = [];
  List<FlSpot> accSpots = [];
  int selected = 0;
  late String testId;
  List<DropdownMenuEntry> viewList = [
    DropdownMenuEntry(value: 0, label: "Acc Chart"),
    DropdownMenuEntry(value: 1, label: "3D Model")
  ];
  Map<String, List<String>> testsFilePath = {};
  // UnmodifiableListView dropDownListView = UnmodifiableListView(viewList)

  @override
  void initState() {
    // TODO: implement initState
    super.initState();
    initCamera();
    requestStoragePermission();
    // _loadCounter();
    print("${widget.testList}");
    // Initialize testId with timestamp, will update with user info asynchronously
    testId = lastDetected.millisecondsSinceEpoch.toString();
    _loadUserTestId();
    writeQuestions();
  }

  Future<void> _loadUserTestId() async {
    final authService = AuthService();
    final user = await authService.getCurrentUser();
    if (user != null) {
      setState(() {
        testId = "${user.firstName}_${user.lastName}_${lastDetected.millisecondsSinceEpoch.toString()}";
      });
      print(testId);
    }
  }

  void writeQuestions() async {
    String jsonString = jsonEncode(widget.questions);

    // Get the temporary directory
    Directory tempDir = await getTemporaryDirectory();
    File file = File('${tempDir.path}/questions.json');

    // Write the JSON string to the file
    await file.writeAsString(jsonString);
    testsFilePath['question'] = [file.path];
  }

  void initCamera() async {
    // Filter cameras to get a list of back facing cameras
    cameraList = cameras
        .where((element) => element.lensDirection == CameraLensDirection.back)
        .toList();
    cameraController = CameraController(cameras[0], ResolutionPreset.veryHigh,
        enableAudio: false, fps: 60);

    await cameraController.initialize();

    // .then((value) => cameraController.startImageStream(processCameraImage));

    maxZoom = await cameraController.getMaxZoomLevel();
    minZoom = await cameraController.getMinZoomLevel();
    // print('min$minZoom');
    // print('max$maxZoom');
    setState(() {
      zoom = minZoom;
      _cameraInitialized = true;
    });
  }

  Future<void> toggleCamera() async {
    cameraIndex += 1;
    if (cameraIndex >= cameras.length) {
      cameraIndex = 0;
    }
    if (cameraController != null) {
      // Dispose of the current controller if any
      await cameraController.dispose();
    }

    // Create a new camera controller
    cameraController =
        CameraController(cameras[cameraIndex], ResolutionPreset.max);

    // Initialize the controller and start the camera preview

    await cameraController.initialize();
    if (mounted) {
      setState(() {});
    }
  }

  // // Load counter value from SharedPreferences
  // Future<void> _loadCounter() async {
  //   SharedPreferences prefs = await SharedPreferences.getInstance();
  //   setState(() {
  //     _counter = prefs.getInt('counter') ?? 0;
  //   });
  // }

  // Increment counter and save it
  Future<void> _incrementCounter() async {
    setState(() {
      _counter++;
    });
    SharedPreferences prefs = await SharedPreferences.getInstance();
    await prefs.setInt('counter', _counter);
  }

  void _setPortraitUp() {
    SystemChrome.setPreferredOrientations([
      DeviceOrientation.portraitUp, // Rotate back to portrait up
    ]);
    if (this.mounted) {
      setState(() {
        _deviceOrientationDown = false;
      });
    }
  }

  void _setPortraitDown() {
    SystemChrome.setPreferredOrientations([
      DeviceOrientation.portraitDown, // Rotate back to portrait down
    ]);
    setState(() {
      _deviceOrientationDown = true;
    });
  }

  void _showLoadingDialog() {
    showAdaptiveDialog(
      useRootNavigator: false,
      context: context,
      barrierDismissible: false,
      builder: (BuildContext context) {
        return Dialog(
          child: Padding(
            padding: const EdgeInsets.all(16.0),
            child: Row(
              mainAxisSize: MainAxisSize.min,
              children: [
                CircularProgressIndicator(),
                SizedBox(width: 16.0),
                Text("Saving Files..."),
              ],
            ),
          ),
        );
      },
    );
  }

  Future<bool> requestStoragePermission() async {
    if (Platform.isAndroid) {
      final externalStorage =
          await Permission.manageExternalStorage.request().isGranted;
      final s = await Permission.storage.request().isGranted;
      // Android 13+ (Scoped Storage)
      // Android 10-12 (Scoped Storage)
      // final externalStorage = await Permission.manageExternalStorage.request().isGranted;

      print("storage Premissions, $s, $externalStorage");
    }
    return false;
  }

  void _startMotionRecording() {
    // _motionStartTimeMili = DateTime.now().millisecondsSinceEpoch;
    _magnetometerSubscription =
        magnetometerEventStream(samplingPeriod: sensorInterval)
            .listen((MagnetometerEvent event) async {
      _magEvent.setValues(event.x, event.y, event.z);
      _kalmanFilter.update(_accEvent, _magEvent);
    //   final csvString =
    //       '${event.timestamp.millisecondsSinceEpoch}, Mag, ${event.x}, ${event.y}, ${event.z}\n';
    //   print(csvString);
    //   magBuffer.write(csvString);
    //   // _csvStringBuffer.write(
    //   //   '${event.timestamp.millisecondsSinceEpoch}, Mag, ${event.x}, ${event.y}, ${event.z}\n',
    //   // );
    // });

    if (_magCount >= 2) {
      final csvString =
          '${event.timestamp.millisecondsSinceEpoch}, Mag, ${event.x}, ${event.y}, ${event.z}\n';
      magBuffer.write(csvString);
    }
    _magCount++;
  });

    _accelerometerSubscription =
        accelerometerEventStream(samplingPeriod: sensorInterval)
            .listen((AccelerometerEvent accEvent) async {
      // _csvStringBuffer.write(
      //   '${accEvent.timestamp.millisecondsSinceEpoch}, Acc, ${accEvent.x * accConstant}, ${accEvent.y * accConstant}, ${accEvent.z * accConstant}\n',
      // );
      _accEvent.setValues(accEvent.x, accEvent.y, accEvent.z);
      _kalmanFilter.update(_accEvent, _magEvent);
      _addChartData(accEvent.x, accEvent.timestamp);
    //   final csvString =
    //       '${accEvent.timestamp.millisecondsSinceEpoch}, Acc, ${accEvent.x * accConstant}, ${accEvent.y * accConstant}, ${accEvent.z * accConstant}\n';
    //   print(csvString);
    //   gyroBuffer.write(csvString);
    // });

    if (_accCount >= 2) {
      final csvString =
          '${accEvent.timestamp.millisecondsSinceEpoch}, Acc, ${accEvent.x * accConstant}, ${accEvent.y * accConstant}, ${accEvent.z * accConstant}\n';
      gyroBuffer.write(csvString);
    }
    _accCount++;
  });

    _gyroscopeSubscription =
        gyroscopeEventStream(samplingPeriod: sensorInterval)
            .listen((GyroscopeEvent event) async {
      // _csvStringBuffer.write(
      //   '${event.timestamp.millisecondsSinceEpoch}, Gyro, ${event.x}, ${event.y}, ${event.z}\n',
      // );
      _gyroEvent.setValues(event.x, event.y, event.z);
      _kalmanFilter.predict(Vector3(event.x, event.y, event.z), 0.2);
      // _impulseDetection();
    //   final csvString =
    //       '${event.timestamp.millisecondsSinceEpoch}, Gyro, ${event.x}, ${event.y}, ${event.z}\n';
    //   print(csvString);
    //   gyroBuffer.write(csvString);
    // });

      if (_gyroCount >= 2) {
        final csvString =
            '${event.timestamp.millisecondsSinceEpoch}, Gyro, ${event.x}, ${event.y}, ${event.z}\n';
        gyroBuffer.write(csvString);
      }
      _gyroCount++;
        });
  }

  void _stopMotionRecording() {
    if (_accelerometerSubscription != null) {
      _accelerometerSubscription!.cancel();
      _gyroscopeSubscription!.cancel();
      _magnetometerSubscription!.cancel();
    }
  }

  Future<String?> _saveFile(
      File sourceFile, String destFileName, DateTime recordingEnd) async {
    try {
      // Create a File object for the source file
      // final sourceFile = File(filePath);

      Directory? directory = Platform.isIOS
          ? await getApplicationDocumentsDirectory()
          : Directory('/storage/emulated/0/Download');
      // String filename = Path.basenameWithoutExtension(filePath);

      // Check if the source file exists
      if (await sourceFile.exists() && directory != null) {
        String destinationPath = Path.join(
            directory.path, "${destFileName.replaceAll(' ', '_')}.mp4");

        final destinationFile = await sourceFile.copy(destinationPath);
        print("file saved to ${destinationFile.path}");
        return destinationFile.path;
      }
    } catch (e) {
      print('Error copying file: $e');
    }
  }

  // Initialize the CSV file path and create it if it doesn't exist
  Future<void> _initializeCsvFile(String destFileName) async {
    Directory? directory = Platform.isIOS
        ? await getApplicationDocumentsDirectory()
        : Directory('/storage/emulated/0/Download');
    _filePath = '${directory.path}/${destFileName.replaceAll(' ', '_')}.csv';
    _csvFile = File(_filePath);

    // Create the file and add headers if it's a new file
    if (!await _csvFile.exists()) {
      await _csvFile.create();
    }
    await _csvFile.writeAsString('Timestamp, Type, X, Y, Z\n');
  }

  Future<String> _saveCsv(String destFileName) async {
    await _initializeCsvFile(destFileName.replaceAll(' ', '_'));
    await _csvFile.writeAsString(
        accBuffer.toString() + gyroBuffer.toString() + magBuffer.toString(),
        mode: FileMode.append);
    accBuffer.clear();
    gyroBuffer.clear();
    magBuffer.clear();
    return _csvFile.path;
  }

  bool _impulseDetection() {
    const double gyroThreshold = 2.5; // rad/s
    const double accelThreshold = 2.0; // m/s²

    final now = DateTime.now();

    // // Check if gyro event started
    // if (gyroY.abs() >= gyroThreshold && !impulseDetected) {
    //   impulseStart = now;
    //   impulseDetected = true;
    //   return true;
    // }
    final gyroY = _gyroEvent[1];
    final accelX = _accEvent[0];
    if (now.difference(lastDetected) > impulseInterval) {
      if (gyroY.abs() >= gyroThreshold && accelX.abs() >= accelThreshold) {
        final direction = gyroY > 0 ? "Right" : "Left";
        _showImpuseDialog('Detected quick head turn: $direction');
        _accEvent = Vector3.zero();
        _gyroEvent = Vector3.zero();

        return true;
      }
    }

    return false;

    // if (impulseDetected) {
    //   if (accelX.abs() >= accelThreshold) {
    //     final direction = gyroY > 0 ? "Right" : "Left";
    //     print('Detected quick head turn: $direction');

    //     // Reset after detection
    //     impulseDetected = false;
    //   } else if (now.difference(impulseStart!) > impulseWindow) {
    //     // Too slow, cancel detection
    //     impulseDetected = false;
    //   }
    // }
  }

  void _showImpuseDialog(String text) {
    ScaffoldMessenger.of(context).hideCurrentSnackBar();
    ScaffoldMessenger.of(context).showSnackBar(SnackBar(content: Text(text)));
  }

  void _addChartData(double value, DateTime time) {
    // Update chart
    setState(() {
      // Add new data
      accData.add((time, value));
      // Remove any data older than 5 seconds
      accData = accData
          .where((e) => time.difference(e.$1).inMilliseconds <= 5000)
          .toList();

      // Map to FlSpots with x from -5 to 0
      accSpots = accData.map((e) {
        final dx = e.$1.difference(time).inMilliseconds / 1000.0;
        final cappedY = e.$2.clamp(-3, 3); // cap the y value
        return FlSpot(dx, cappedY.toDouble());
      }).toList();
    });
  }

  Widget _buildSelectedWidget(int selected) {
    return switch (selected) {
      1 => Text('Option 1 selected'),
      2 => Icon(Icons.star, size: 50),
      3 => ElevatedButton(
          onPressed: () {},
          child: Text('Option 3 Button'),
        ),
      _ => SizedBox(), // Default
    };
  }

  @override
  void dispose() {
    // TODO: implement dispose
    super.dispose();
    SystemChrome.setPreferredOrientations([
      DeviceOrientation.portraitUp, // Rotate back to portrait up
    ]);
    WakelockPlus.disable();
    cameraController.dispose();
    _stopMotionRecording();
  }

  @override
  Widget build(BuildContext context) {
    var size = MediaQuery.of(context).size.width;

    return !_cameraInitialized
        ? const Center(child: CircularProgressIndicator())
        : Scaffold(
            body: Column(
              children: [
                Container(
                  alignment: Alignment.topCenter,
                  width: size,
                  height: size,
                  child: ClipRect(
                    child: OverflowBox(
                      alignment: Alignment.center,
                      child: FittedBox(
                        alignment: Alignment.topCenter,
                        fit: BoxFit.fitWidth,
                        child: Stack(children: [
                          Container(
                            width: size,
                            height: size,
                            child: GestureDetector(
                              onTapDown: (details) async {
                                setState(() {
                                  tapPosition = details.localPosition;
                                });

                                final RenderBox renderBox = _cameraPreviewKey
                                    .currentContext!
                                    .findRenderObject() as RenderBox;
                                final Size previewSize = renderBox.size;

                                final double dx =
                                    tapPosition!.dx / previewSize.width;
                                final double dy =
                                    tapPosition!.dy / previewSize.height;

                                final focusPoint = Offset(dx, dy);
                                // Set the focus point using camera controller
                                try {
                                  print('set focus point $focusPoint');
                                  await cameraController
                                      .setFocusPoint(focusPoint);
                                } catch (e) {
                                  debugPrint('Error setting focus point: $e');
                                }
                              },
                              child: CameraPreview(cameraController,
                                  key: _cameraPreviewKey),
                            ), // this is my CameraPreview
                          ),
                          Positioned.fill(
                              child: Padding(
                            padding: const EdgeInsets.fromLTRB(10, 12, 0, 0),
                            child: Column(
                              mainAxisAlignment: MainAxisAlignment.start,
                              children: [
                                Row(
                                    mainAxisSize: MainAxisSize.max,
                                    mainAxisAlignment:
                                        MainAxisAlignment.spaceBetween,
                                    children: [
                                      if (recordingStart != null)
                                        Text(
                                          "Recording...",
                                          style: TextStyle(color: Colors.red),
                                        ),
                                      IconButton(
                                          onPressed: () =>
                                              recordingStart == null
                                                  ? toggleCamera()
                                                  : null,
                                          icon: Icon(
                                              Icons.cameraswitch_outlined)),
                                    ]),
                              ],
                            ),
                          )),
                          Positioned.fill(
                            child: Padding(
                              padding: const EdgeInsets.only(bottom: 8.0),
                              child: Column(
                                  mainAxisAlignment: MainAxisAlignment.end,
                                  children: [
                                    Row(
                                      mainAxisAlignment:
                                          MainAxisAlignment.spaceEvenly,
                                      children: [
                                        ElevatedButton(
                                            onPressed: recordingStart != null
                                                ? null
                                                : () async {
                                                    cameraController
                                                        .startVideoRecording()
                                                        .then((value) {
                                                      WakelockPlus.enable;
                                                      _startMotionRecording();
                                                      setState(() {
                                                        recordingStart =
                                                            DateTime.now();
                                                      });
                                                    });
                                                  },
                                            child: Text("Start")),
                                        ElevatedButton(
                                            onPressed: recordingStart == null
                                                ? null
                                                : () {
                                                    // Stop recording
                                                    cameraController
                                                        .stopVideoRecording()
                                                        .then(
                                                      (value) async {
                                                        WakelockPlus.disable();
                                                        // Recording End time
                                                        _stopMotionRecording();
                                                        final recordingEnd =
                                                            DateTime.now();
                                                        var file =
                                                            File(value.path);

                                                        _showLoadingDialog();
                                                        final csvPath =
                                                            await _saveCsv(
                                                                "${testId}_${widget.testList[0]}");
                                                        // Rename file to recordingStart_recordingEnd.mp4
                                                        // file = await file.rename(
                                                        //     "${recordingStart!.millisecondsSinceEpoch}_${recordingEnd.millisecondsSinceEpoch}.mp4");

                                                        // Save video file
                                                        final videoFilePath =
                                                            await _saveFile(
                                                                file,
                                                                "${testId}_${widget.testList[0]}",
                                                                recordingEnd);

                                                        testsFilePath[widget
                                                            .testList[0]] = [
                                                          videoFilePath!,
                                                          csvPath
                                                        ];

                                                        // filePaths.add(
                                                        //     videoFilePath!);
                                                        // filePaths.add(csvPath);

                                                        // await _incrementCounter();
                                                        widget.testList
                                                            .removeAt(0);

                                                        Navigator.of(context)
                                                            .pop();

                                                        if (widget.testList
                                                            .isNotEmpty) {
                                                          showAdaptiveDialog(
                                                              context: context,
                                                              builder:
                                                                  (context) {
                                                                return Dialog(
                                                                  child:
                                                                      Padding(
                                                                    padding:
                                                                        const EdgeInsets
                                                                            .all(
                                                                            16.0),
                                                                    child:
                                                                        Column(
                                                                      mainAxisSize:
                                                                          MainAxisSize
                                                                              .min,
                                                                      children: [
                                                                        Text(
                                                                            "Continue with ${widget.testList[0]}?"),
                                                                        SizedBox(
                                                                          height:
                                                                              10,
                                                                        ),
                                                                        ElevatedButton(
                                                                            onPressed:
                                                                                () {
                                                                              setState(() {
                                                                                recordingStart = null;
                                                                              });
                                                                              Navigator.of(context).pop();
                                                                            },
                                                                            child:
                                                                                Text("Next")),
                                                                      ],
                                                                    ),
                                                                  ),
                                                                );
                                                              });
                                                        } else {
                                                          Navigator
                                                              .pushAndRemoveUntil(
                                                            context,
                                                            MaterialPageRoute(
                                                              builder: (context) =>
                                                                  Resultscreen(
                                                                      filePaths:
                                                                          testsFilePath,
                                                                      testId:
                                                                          testId,
                                                                      origin:
                                                                          'test'),
                                                            ),
                                                            (route) => route
                                                                .isFirst, // Removes all previous routes
                                                          );
                                                        }
                                                      },
                                                    );
                                                  },
                                            child: Text("Stop &\nSave"))
                                      ],
                                    ),
                                  ]),
                            ),
                          ),
                        ]),
                      ),
                    ),
                  ),
                ),
                SizedBox(
                  height: 30,
                ),
                Padding(
                  padding: const EdgeInsets.symmetric(horizontal: 12),
                  child: Row(
                    mainAxisAlignment: MainAxisAlignment.spaceBetween,
                    children: [
                      Padding(
                        padding: const EdgeInsets.only(right: 10),
                        child: ElevatedButton(
                            onPressed: () {
                              Navigator.pop(context);
                            },
                            child: Row(
                              children: [Icon(Icons.arrow_back), Text("Back")],
                            )),
                      ),
                      Text('Zoom:'),
                      Slider(
                          value: zoom,
                          min: minZoom,
                          max: maxZoom,
                          onChanged: (value) {
                            setState(() {
                              zoom = value;
                              cameraController.setZoomLevel(value);
                              print(value);
                            });
                          }),
                    ],
                  ),
                ),
                // Padding(
                //   padding: EdgeInsets.symmetric(horizontal: 25),
                //   child: Row(
                //     mainAxisAlignment: MainAxisAlignment.center,
                //     children: [
                //       Text('Zoom:'),
                //       Slider(
                //           value: zoom,
                //           min: minZoom,
                //           max: maxZoom,
                //           onChanged: (value) {
                //             setState(() {
                //               zoom = value;
                //               cameraController.setZoomLevel(value);
                //               print(value);
                //             });
                //           }),
                //       IconButton(
                //           onPressed: () =>
                //               recordingStart == null ? toggleCamera() : null,
                //           icon: Icon(Icons.cameraswitch_outlined))
                //     ],
                //   ),
                // ),
                // Model(
                //   kalmanFilter: _kalmanFilter,
                // )
                Padding(
                  padding: const EdgeInsets.all(8.0),
                  child: Row(
                    mainAxisAlignment: MainAxisAlignment.start,
                    children: [
                      DropdownMenu(
                        width: 170,
                        dropdownMenuEntries: viewList,
                        initialSelection: 0,
                        onSelected: (value) {
                          setState(() {
                            selected = value;
                          });
                        },
                      ),
                    ],
                  ),
                ),
                switch (selected) {
                  0 => LineChartExample(
                      spots: accSpots,
                    ),
                  1 => HModel(
                      kalmanFilter: _kalmanFilter,
                    ),
                  _ => SizedBox()
                }
              ],
            ),
            floatingActionButton: FloatingActionButton(
                shape: CircleBorder(),
                onPressed: () {
                  if (!_deviceOrientationDown) {
                    _setPortraitDown();
                  } else {
                    _setPortraitUp();
                  }
                },
                child: Icon(Icons.screen_rotation_alt_rounded)),
          );
  }
}
