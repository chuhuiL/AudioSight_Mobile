import 'dart:async';
import 'dart:collection';
import 'dart:convert';
import 'dart:io';

import 'dart:math';

import 'package:audio_session/audio_session.dart';
import 'package:audiosight/audResultScreen.dart';
import 'package:audiosight/main.dart';
import 'package:audiosight/resultScreen.dart';
import 'package:audiosight/test_param.dart';
import 'package:audiosight/services/auth_service.dart';
import 'package:camera/camera.dart';
import 'package:ffmpeg_kit_flutter_new/ffmpeg_kit.dart';
import 'package:ffmpeg_kit_flutter_new/return_code.dart';
import 'package:flutter/cupertino.dart';
import 'package:flutter/material.dart';
import 'package:flutter/services.dart';
import 'package:flutter/widgets.dart';
import 'package:just_audio/just_audio.dart';
import 'package:path/path.dart' as Path;
import 'package:path_provider/path_provider.dart';
import 'package:vibration/vibration.dart';
import 'package:volume_controller/volume_controller.dart';
import 'package:wakelock_plus/wakelock_plus.dart';

class MeasurementPage extends StatefulWidget {
  const MeasurementPage(
      {super.key, required this.testParams, required this.name});

  final List<TestParam> testParams;
  final String name;
  @override
  State<MeasurementPage> createState() => _MeasurementPageState();
}
class _AudioClip {
  const _AudioClip({required this.tag, required this.source});

  final String tag;
  final AudioSource source;
}

class _MeasurementPageState extends State<MeasurementPage>
    with WidgetsBindingObserver {
  late CameraController cameraController;

  bool _deviceOrientationDown = false;
  bool _cameraInitialized = false;
  bool isDetecting = false;

  DateTime lastShot = DateTime.now();
  Queue predictList = Queue();
  bool eyeDetected = false;
  bool isRecording = false;
  String alertText = "Please place your eye in the frame above";
  String tapText = '';

  DateTime? recordingStart;
  DateTime? start;
  DateTime? end;
  final _player = AudioPlayer();
  late AudioSession session;
  Completer<bool>? _tapCompleter;

  Completer<int>? _scoreCompleter;
  bool inputEnable = false;
  int cameraIndex = 0;
  late List<CameraDescription> cameraList;
  TextEditingController _scoreController = TextEditingController();
  DateTime lastDetected = DateTime.now();
  late double maxZoom;
  late double minZoom;
  late double zoom;
  int testIndex = 0;
  double? perferredVolume;
  double firstEndTime = 0;
  String? firstPath;
  bool isConfirmVolume = false;
  Completer<void>? confirmVolumeCompleter;
  Offset? tapPosition;
  late String testId;
  String? csvPath;
  static const List<String> _loudnessFrequencies = ['500Hz', '3000Hz'];
  // Use 10, 20, 40, 60, 80 dB tones
  static const List<int> _loudnessLevels = [10, 20, 40, 60, 80];

  // Progress UI state
  bool _showProgress = false;
  double _progressValue = 0.0; // 0.0..1.0
  String _progressLabel = '';
  String? _currentTestLabel;
  int _totalUnits = 0;
  int _completedUnits = 0;
  DateTime? _progressStart;

  String _etaText() {
    if (_progressStart == null || _completedUnits <= 0 || _totalUnits <= 0) {
      return 'ETA --:--';
    }
    final elapsed = DateTime.now().difference(_progressStart!).inSeconds;
    final unitsLeft = (_totalUnits - _completedUnits).clamp(0, _totalUnits);
    if (unitsLeft == 0) return 'ETA 00:00';
    final secondsPerUnit = elapsed / _completedUnits;
    final remaining = (secondsPerUnit * unitsLeft).ceil();
    final mm = (remaining ~/ 60).toString().padLeft(2, '0');
    final ss = (remaining % 60).toString().padLeft(2, '0');
    return 'ETA $mm:$ss';
  }

  Color _progressColor(double t) {
    final v = t.clamp(0.0, 1.0);
    if (v < 0.5) {
      return Color.lerp(Colors.red, Colors.orange, v / 0.5) ?? Colors.orange;
    } else {
      return Color.lerp(Colors.orange, Colors.green, (v - 0.5) / 0.5) ?? Colors.green;
    }
  }

  int _countClipsForLoudness() {
    return _loudnessFrequencies.length * _loudnessLevels.length;
  }

  int _estimateUnitsForTest(TestParam t) {
    if (t is AversionTest) {
      return t.count * t.selectedPaths.length;
    } else if (t is LoudnessTest) {
      return t.count * _countClipsForLoudness();
    } else if (t is LETest) {
      // One randomized clip per SNR folder per iteration
      return t.count * 5;
    } else if (t is PLRTest) {
      // One flash event per iteration
      return t.count * 1;
    }
    return 0;
  }

  @override
  void initState() {
    // TODO: implement initState
    super.initState();
    // initTF();
    initCamera();
    initAudio();
    WidgetsBinding.instance.addObserver(this);
    WidgetsBinding.instance.addPostFrameCallback((_) {
      WakelockPlus.enable();
    });

    // Initialize testId with timestamp, will update with user info asynchronously
    testId = lastDetected.millisecondsSinceEpoch.toString();
    _loadUserTestId();

    // imageUtils = ImageUtils();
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

  void _setPortraitUp() {
    SystemChrome.setPreferredOrientations([
      DeviceOrientation.portraitUp,
    ]);
    if (mounted) {
      setState(() {
        _deviceOrientationDown = false;
      });
    }
  }

  void _setPortraitDown() {
    SystemChrome.setPreferredOrientations([
      DeviceOrientation.portraitDown,
    ]);
    if (mounted) {
      setState(() {
        _deviceOrientationDown = true;
      });
    }
  }

  Future<void> initAudio() async {
    session = await AudioSession.instance;
    await session.configure(const AudioSessionConfiguration(
      avAudioSessionCategory: AVAudioSessionCategory.playAndRecord,
      avAudioSessionCategoryOptions:
          AVAudioSessionCategoryOptions.allowBluetoothA2dp,
      avAudioSessionMode: AVAudioSessionMode.videoRecording,
      avAudioSessionRouteSharingPolicy:
          AVAudioSessionRouteSharingPolicy.defaultPolicy,
      avAudioSessionSetActiveOptions: AVAudioSessionSetActiveOptions.none,
    ));
    await session.setActive(true);
  }

  void initCamera() async {
    // print('cameraList $cameras');
    // cameras.forEach((element) {print(element.name);});
    cameraList = cameras
        .where((element) => element.lensDirection == CameraLensDirection.back)
        .toList();
    cameraController = CameraController(cameras[0], ResolutionPreset.veryHigh, fps: 60);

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

  Future<void> _doLETest(
      LETest params, Map<String, List<dynamic>> timeMarks) async {
    final List<String> folders = [
      'assets/SNR_audio/SNR-10',
      'assets/SNR_audio/SNR-5',
      'assets/SNR_audio/SNR5',
      'assets/SNR_audio/SNR10',
      'assets/SNR_audio/SNR20',
    ];
    List<String> selectedFiles = [];
    final Random random = Random();

    for (String folder in folders) {
      // Load all assets in the folder using rootBundle
      final List<String> files = await rootBundle
          .loadString('AssetManifest.json')
          .then((manifestContent) {
        final Map<String, dynamic> manifestMap =
            Map<String, dynamic>.from(json.decode(manifestContent) as Map);
        return manifestMap.keys
            .where((String key) => key.startsWith(folder))
            .toList();
      });

      // Randomly select one file from each folder
      if (files.isNotEmpty) {
        final String randomFile = files[random.nextInt(files.length)];
        selectedFiles.add(randomFile);
      }
    }

    print(selectedFiles);

    final clips = selectedFiles
        .map((path) {
          final tag = Path.basenameWithoutExtension(path);
          return _AudioClip(
            tag: tag,
            source: AudioSource.asset(path, tag: tag),
          );
        })
        .toList()
        .reversed
        .toList();

    await _playAudioSequence(clips, timeMarks);
  }

  Future<Map<String, List<String>>> _doLoudnessTest(
      LoudnessTest params, Map<String, List<dynamic>> timeMarks) async {
    final Map<String, List<String>> playbackOrder = {};
    final List<_AudioClip> clips = [];

    for (final frequency in _loudnessFrequencies) {
      final freqClips = <_AudioClip>[];

      for (final level in _loudnessLevels) {
        final fileName = 'tone_${level}dB_$frequency.mp3';
        final assetPath = 'assets/loudness/$frequency/$fileName';

        try {
          await rootBundle.load(assetPath);
        } catch (_) {
          print('Missing loudness asset: $assetPath');
          continue;
        }

        final tag = Path.basenameWithoutExtension(assetPath);
        freqClips.add(
          _AudioClip(tag: tag, source: AudioSource.asset(assetPath, tag: tag)),
        );
      }

      if (freqClips.isEmpty) {
        print('No loudness audio assets found for $frequency');
        continue;
      }

      playbackOrder[frequency] = freqClips.map((clip) => clip.tag).toList();
      clips.addAll(freqClips);
    }

    if (clips.isEmpty) {
      throw Exception('No loudness audio assets available.');
    }

    await _playAudioSequence(clips, timeMarks);

    return playbackOrder;
  }

  double _relativeTimestampSeconds() {
    if (recordingStart == null) {
      return 0.0;
    }
    final elapsed =
        DateTime.now().difference(recordingStart!).inMilliseconds / 1000.0;
    return elapsed + firstEndTime;
  }

  Future<void> _playAudioSequence(
      List<_AudioClip> clips, Map<String, List<dynamic>> timeMarks) async {
    if (clips.isEmpty) {
      return;
    }

    await initAudio();

    var clipIndex = 0;
    final completer = Completer<void>();
    late StreamSubscription<PlayerState> subscription;

    // Ensure progress is visible and reflect overall state
    setState(() {
      _showProgress = true;
      _progressValue = _totalUnits > 0 ? _completedUnits / _totalUnits : 0.0;
      _progressLabel = 'Overall Progress ' +
          '$_completedUnits/$_totalUnits' +
          (_currentTestLabel != null ? ' • ' + _currentTestLabel! : '') +
          ' • ' + _etaText();
    });

    Future<void> playCurrent() async {
      final clip = clips[clipIndex];

      timeMarks[clip.tag] = [_relativeTimestampSeconds()];

      await Future.delayed(const Duration(seconds: 5));

      timeMarks[clip.tag]!.add(_relativeTimestampSeconds());

      await _player.setAudioSource(clip.source);
      await _player.play();
    }

    subscription = _player.playerStateStream.listen((state) async {
      if (state.processingState == ProcessingState.completed) {
        if (clipIndex >= clips.length) {
          return;
        }

        final clip = clips[clipIndex];

        timeMarks[clip.tag]!.add(_relativeTimestampSeconds());

        await Future.delayed(const Duration(seconds: 5));

        timeMarks[clip.tag]!.add(_relativeTimestampSeconds());

        clipIndex += 1;

        if (clipIndex < clips.length) {
          // One clip completed
          setState(() {
            _completedUnits = (_completedUnits + 1).clamp(0, _totalUnits);
            _progressValue = _totalUnits > 0
                ? _completedUnits / _totalUnits
                : 0.0;
            _progressLabel = 'Overall Progress ' +
                '$_completedUnits/$_totalUnits' +
                (_currentTestLabel != null ? ' • ' + _currentTestLabel! : '') +
                ' • ' + _etaText();
          });
          await playCurrent();
        } else if (!completer.isCompleted) {
          await _player.stop();
          // Final clip completed
          setState(() {
            _completedUnits = (_completedUnits + 1).clamp(0, _totalUnits);
            _progressValue = _totalUnits > 0
                ? _completedUnits / _totalUnits
                : 0.0;
            _progressLabel = 'Overall Progress ' +
                '$_completedUnits/$_totalUnits' +
                (_currentTestLabel != null ? ' • ' + _currentTestLabel! : '') +
                ' • ' + _etaText();
          });
          completer.complete();
        }
      }
    });

    try {
      await playCurrent();
      await completer.future;
    } finally {
      await subscription.cancel();
      await _player.stop();
      // Do not hide here; overall progress spans entire session
    }
  }

  Future<void> _doAudioTest(
      AversionTest params, Map<String, List<dynamic>> timeMarks) async {
    final completer = Completer<void>();
    var audioIndex = 0;
    // Load the audio file (provide your audio URL or file path here)
    await initAudio();
    List<AudioSource> sounds =
        params.selectedPaths.map((e) => AudioSource.asset(e)).toList();

    // Ensure progress is visible and reflect overall state
    setState(() {
      _showProgress = true;
      _progressValue = _totalUnits > 0 ? _completedUnits / _totalUnits : 0.0;
      _progressLabel = 'Overall Progress ' +
          '$_completedUnits/$_totalUnits' +
          (_currentTestLabel != null ? ' • ' + _currentTestLabel! : '') +
          ' • ' + _etaText();
    });

    // Baseline start time
    timeMarks[Path.basenameWithoutExtension(params.selectedPaths[audioIndex])] =
        [
      (DateTime.now().difference(recordingStart!).inMilliseconds / 1000.0) +
          firstEndTime
    ];
    await Future.delayed(Duration(seconds: 5));
    print(sounds[audioIndex]);
    print(_player.playerState);
    await _player.setAudioSource(sounds[audioIndex]);

    // Sound start time
    timeMarks[Path.basenameWithoutExtension(params.selectedPaths[audioIndex])]!
        .add((DateTime.now().difference(recordingStart!).inMilliseconds /
                1000.0) +
            firstEndTime);
    _player.play();
    audioIndex += 1;
    // Listen for when the audio finishes
    _player.playerStateStream.listen((state) async {
      if (state.processingState == ProcessingState.completed) {
        if (audioIndex < sounds.length) {
          //Sound end time
          timeMarks[Path.basenameWithoutExtension(
                  params.selectedPaths[audioIndex - 1])]!
              .add((DateTime.now().difference(recordingStart!).inMilliseconds /
                      1000.0) +
                  firstEndTime);

          // Wait for 5 seconds before replaying the audio
          await Future.delayed(Duration(seconds: 5));

          // Baseline end time
          timeMarks[Path.basenameWithoutExtension(
                  params.selectedPaths[audioIndex - 1])]!
              .add((DateTime.now().difference(recordingStart!).inMilliseconds /
                      1000.0) +
                  firstEndTime);
          // Baseline start time
          timeMarks[Path.basenameWithoutExtension(
              params.selectedPaths[audioIndex])] = [
            (DateTime.now().difference(recordingStart!).inMilliseconds /
                    1000.0) +
                firstEndTime
          ];

          await Future.delayed(Duration(seconds: 5));

          // // Replay the audio
          // _player.seek(Duration.zero, index: 0);
          // _player.play();
          _player.setAudioSource(sounds[audioIndex]);

          //sound start time
          timeMarks[Path.basenameWithoutExtension(
                  params.selectedPaths[audioIndex])]!
              .add((DateTime.now().difference(recordingStart!).inMilliseconds /
                      1000.0) +
                  firstEndTime);
          audioIndex += 1;
          setState(() {
            _completedUnits = (_completedUnits + 1).clamp(0, _totalUnits);
            _progressValue = _totalUnits > 0
                ? _completedUnits / _totalUnits
                : 0.0;
            _progressLabel = 'Overall Progress ' +
                '$_completedUnits/$_totalUnits' +
                (_currentTestLabel != null ? ' • ' + _currentTestLabel! : '') +
                ' • ' + _etaText();
          });
        } else {
          if (!completer.isCompleted) {
            //Sound end time
            timeMarks[Path.basenameWithoutExtension(
                    params.selectedPaths[audioIndex - 1])]!
                .add(
                    (DateTime.now().difference(recordingStart!).inMilliseconds /
                            1000.0) +
                        firstEndTime);
            await Future.delayed(Duration(seconds: 5));
            // Baseline end time
            timeMarks[Path.basenameWithoutExtension(
                    params.selectedPaths[audioIndex - 1])]!
                .add(
                    (DateTime.now().difference(recordingStart!).inMilliseconds /
                            1000.0) +
                        firstEndTime);
            _player.stop();
            setState(() {
              _completedUnits = (_completedUnits + 1).clamp(0, _totalUnits);
              _progressValue = _totalUnits > 0
                  ? _completedUnits / _totalUnits
                  : 0.0;
              _progressLabel = 'Overall Progress ' +
                  '$_completedUnits/$_totalUnits' +
                  (_currentTestLabel != null ? ' • ' + _currentTestLabel! : '') +
                  ' • ' + _etaText();
            });
            completer.complete();
          }
        }
      }
    });
    return completer.future;
  }

  Future<void> _doLightTest(
      PLRTest params, Map<String, List<dynamic>> timeMarks) async {
    try {
      //Baseline start time

      timeMarks['flash'] = [
        DateTime.now().difference(recordingStart!).inMilliseconds / 1000.0
      ];
      await Future.delayed(Duration(seconds: 5));
      await cameraController.setFlashMode(FlashMode.torch).then((value) {
        //Flash start time
        timeMarks['flash']!.add(
            DateTime.now().difference(recordingStart!).inMilliseconds / 1000.0);
      });
      await Future.delayed(
          Duration(milliseconds: (params.duration * 1000).toInt()));
      await cameraController.setFlashMode(FlashMode.off).then((value) {
        //Flash off time
        timeMarks['flash']!.add(
            DateTime.now().difference(recordingStart!).inMilliseconds / 1000.0);
      });

      // while (counter < params.count) {
      //   await Future.delayed(Duration(seconds: 5));
      //   await cameraController.setFlashMode(FlashMode.torch);
      //   await Future.delayed(Duration(seconds: params.duration));
      //   await cameraController.setFlashMode(FlashMode.off);
      //   counter += 1;
      // }
      await Future.delayed(Duration(seconds: 5));
      timeMarks['flash']!.add(
          DateTime.now().difference(recordingStart!).inMilliseconds / 1000.0);
      return;
    } catch (e) {
      print(e);
    }
  }

  Future<void> _vibrate() async {
    final hasSupport = await Vibration.hasCustomVibrationsSupport();

    if (hasSupport != null && hasSupport) {
      Vibration.vibrate(duration: 1000);
    }
  }

  Future<void> _startTesting(TestParam testParam) async {
    if (testParam is AversionTest) {
      _currentTestLabel = 'Aversion Test';
      final params = testParam as AversionTest;

      if (perferredVolume != null) {
        VolumeController().setVolume(perferredVolume!);
        testParam.vol = perferredVolume!;
      } else {
        VolumeController().setVolume(params.vol);
      }
      testParam.start =
          (DateTime.now().difference(recordingStart!).inMilliseconds / 1000.0) +
              firstEndTime;
      for (int count = 0; count < params.count; count++) {
        final Map<String, List<dynamic>> timeMarks = {
          'iteration': [
            (DateTime.now().difference(recordingStart!).inMilliseconds /
                    1000.0) +
                firstEndTime
          ]
        };
        // final timeMarks = {
        //   'iteration$count': [
        //     DateTime.now().difference(recordingStart!).inMilliseconds / 1000.0
        //   ],
        // };
        // await Future.delayed(Duration(seconds: 5));
        // final timeMark = timeMarks
        await _doAudioTest(params, timeMarks);
        timeMarks['iteration']!.add(
            (DateTime.now().difference(recordingStart!).inMilliseconds /
                    1000.0) +
                firstEndTime);
        params.timeMark["${count + 1}"] = timeMarks;
        // await Future.delayed(Duration(seconds: 5));
      }
      // Keep showing progress; overall progress spans the whole session
      testParam.end =
          (DateTime.now().difference(recordingStart!).inMilliseconds / 1000.0) +
              firstEndTime;
      print(testParam.toJson());
      // Five secound baseline
      // await Future.delayed(Duration(seconds: 5));
    } else if (testParam is PLRTest) {
      _currentTestLabel = 'Light Test';
      final params = testParam as PLRTest;
      testParam.start =
          DateTime.now().difference(recordingStart!).inMilliseconds / 1000.0;

      for (int count = 0; count < params.count; count++) {
        final Map<String, List<dynamic>> timeMarks = {
          'iteration': [
            DateTime.now().difference(recordingStart!).inMilliseconds / 1000.0
          ]
        };
        await _doLightTest(params, timeMarks);
        timeMarks['iteration']!.add(
            DateTime.now().difference(recordingStart!).inMilliseconds / 1000.0);
        params.timeMark["${count + 1}"] = timeMarks;
        // Count one light event completed per iteration (overall progress)
        setState(() {
          _completedUnits = (_completedUnits + 1).clamp(0, _totalUnits);
          _progressValue = _totalUnits > 0 ? _completedUnits / _totalUnits : 0.0;
          _progressLabel = 'Overall Progress ' +
              '$_completedUnits/$_totalUnits' +
              (_currentTestLabel != null ? ' • ' + _currentTestLabel! : '') +
              ' • ' + _etaText();
        });
      }
      // Keep showing progress; overall progress spans the whole session
      testParam.end =
          DateTime.now().difference(recordingStart!).inMilliseconds / 1000.0;
      print(testParam.toJson());

      // await _doLightTest(params);
      // Five secound baseline
      // await Future.delayed(Duration(seconds: 5));
    } else if (testParam is LoudnessTest) {
      _currentTestLabel = 'Loudness Test';
      final params = testParam as LoudnessTest;

      VolumeController().setVolume(params.vol);
      testParam.start =
          DateTime.now().difference(recordingStart!).inMilliseconds / 1000.0;

      for (int count = 0; count < params.count; count++) {
        final Map<String, List<dynamic>> timeMarks = {
          'iteration': [
            DateTime.now().difference(recordingStart!).inMilliseconds / 1000.0
          ]
        };
        final playbackOrder = await _doLoudnessTest(params, timeMarks);
        timeMarks['iteration']!.add(
            DateTime.now().difference(recordingStart!).inMilliseconds / 1000.0);
        testParam.timeMark['${count + 1}'] = timeMarks;
        testParam.result['${count + 1}'] = playbackOrder;
      }
      // Keep showing progress
      testParam.end =
          DateTime.now().difference(recordingStart!).inMilliseconds / 1000.0;
      print(params.toJson());

      // await showAdaptiveDialog(
      //   context: context,
      //   builder: (BuildContext context) {
      //     return Dialog(
      //       child: Padding(
      //         padding: const EdgeInsets.all(16.0),
      //         child: Column(
      //           children: [
      //             Row(
      //               mainAxisSize: MainAxisSize.min,
      //               children: [
      //                 perferredVolume == null
      //                     ? Text(
      //                         "We couldn't get your prefered volume,\n volume from setting will be used.")
      //                     : Text(
      //                         'Your perfered volume is ${perferredVolume! * 100}%'),
      //               ],
      //             ),
      //             Row(
      //               children: [
      //                 TextButton(
      //                     onPressed: () => {
      //                           Navigator.of(context).pop(),
      //                         },
      //                     child: Text('OK')),
      //               ],
      //             ),
      //           ],
      //         ),
      //       ),
      //     );
      //   },
      // );
    } else {
      _currentTestLabel = 'Listening Effort Test';
      final params = testParam as LETest;

      if (perferredVolume != null) {
        VolumeController().setVolume(perferredVolume!);
        testParam.vol = perferredVolume!;
      } else {
        VolumeController().setVolume(params.vol);
      }

      testParam.start =
          (DateTime.now().difference(recordingStart!).inMilliseconds / 1000.0) +
              firstEndTime;
      // final Map<String, List<dynamic>> timeMarks = {
      //   'iteration': [
      //     DateTime.now().difference(recordingStart!).inMilliseconds / 1000.0
      //   ]
      // };
      // await _doLETest(params, timeMarks);

      // timeMarks['iteration']!.add(
      //     DateTime.now().difference(recordingStart!).inMilliseconds / 1000.0);
      // testParam.end =
      //     DateTime.now().difference(recordingStart!).inMilliseconds / 1000.0;
      // testParam.timeMark['1'] = timeMarks;

      for (int count = 0; count < params.count; count++) {
        final Map<String, List<dynamic>> timeMarks = {
          'iteration': [
            (DateTime.now().difference(recordingStart!).inMilliseconds /
                    1000.0) +
                firstEndTime
          ]
        };
        final List<bool> results = [];
        await _doLETest(params, timeMarks);
        timeMarks['iteration']!.add(
            (DateTime.now().difference(recordingStart!).inMilliseconds /
                    1000.0) +
                firstEndTime);
        testParam.timeMark["${count + 1}"] = timeMarks;
        testParam.result["${count + 1}"] = results;
      }
      // Keep showing progress
      testParam.end =
          (DateTime.now().difference(recordingStart!).inMilliseconds / 1000.0) +
              firstEndTime;

      print(params.toJson());
      // Five secound baseline
      // await Future.delayed(Duration(seconds: 5));
    }
    return;
  }

  Future<File> mergeVideos(String videoPath2) async {
    // Get the directory for temporary files
    final tempDir = await getTemporaryDirectory();

    // Define the output file path in the temp directory
    final outputFile = File(
        '${tempDir.path}/${DateTime.now().millisecondsSinceEpoch.toString() + widget.name}.mp4');

    // Create a temporary text file for the input list
    final inputListFile = File('${tempDir.path}/input_list.txt');

    // Write the file paths to the input list file
    await inputListFile
        .writeAsString('file \'$firstPath\'\nfile \'$videoPath2\'');

    // FFmpeg command to concatenate the videos

    final command =
        '-f concat -safe 0 -i ${inputListFile.path} -c:v copy -c:a aac -b:a 128k ${outputFile.path}';

    // Execute the FFmpeg command
    final session = await FFmpegKit.execute(command);

    // Check if the process was successful
    final returnCode = await session.getReturnCode();
    final logs = await session.getAllLogs();
    logs.forEach((log) {
      print(log.getMessage());
    });

    if (ReturnCode.isSuccess(returnCode)) {
      inputListFile.delete();
      print('Video merge completed successfully!');
      return outputFile;
    } else {
      throw Exception(
          'Video merge failed with return code: ${returnCode!.getValue()}');
    }
  }


  Future<void> _saveFile(sourcePath, testData) async {
    try {
      // Create a File object for the source file
      final sourceFile = File(sourcePath);

      Directory? directory = Platform.isIOS
          ? await getApplicationDocumentsDirectory()
          : Directory('/storage/emulated/0/Download/');
      String filename = Path.basenameWithoutExtension(sourcePath);

      // Check if the source file exists
      if (await sourceFile.exists() && directory != null) {
        String destinationPath = Path.join(directory.path, '$filename.mp4');

        final destinationFile = await sourceFile.copy(destinationPath);
        print('File copied to: ${destinationFile.path}');
        // final jsonString = jsonEncode(resultRecord!.toJson());
        final jsonString = jsonEncode(testData);
        print(jsonString);
        String jsonPath = Path.join(directory.path, '$filename.json');
        File jsonFile = File(jsonPath);
        csvPath = await jsonFile.writeAsString(jsonString).then((f) {
          return f.path;
        });
        print('File written to: ${csvPath}');
        ScaffoldMessenger.of(context)
            .showSnackBar(SnackBar(content: Text('File saved successfully!')));
        // Delete temporary file
        // sourceFile.delete();
        // Navigator.of(context).pop();
      } else {
        print('Source file does not exist');
      }
    } catch (e) {
      print('Error copying file: $e');
    }
  }

  void _startRecording() async {
    // cameraController.stopImageStream();
    setState(() {
      isRecording = true;
      alertText = "Recording in progress";
    });
    // Initialize overall progress for the entire AUD session
    final total = widget.testParams.fold<int>(0, (sum, t) => sum + _estimateUnitsForTest(t));
    setState(() {
      _totalUnits = total;
      _completedUnits = 0;
      _showProgress = true;
      _progressStart = DateTime.now();
      _progressValue = _totalUnits > 0 ? 0.0 : 0.0;
      _progressLabel = 'Overall Progress 0/' + _totalUnits.toString() +
          ' • ' + _etaText();
    });
    if (!cameraController.value.isRecordingVideo) {
      await cameraController.startVideoRecording().then((value) {
        recordingStart = DateTime.now();
        WakelockPlus.enable();
      });
      start = end = DateTime.now();
      while (testIndex < widget.testParams.length) {
        // Five secound baseline
        // await Future.delayed(Duration(seconds: 5));
        await _startTesting(widget.testParams[testIndex]).then((value) {});
        testIndex += 1;
      }
      end = DateTime.now();
      // Five secound baseline
      // await Future.delayed(Duration(seconds: 5));
      WakelockPlus.disable();
      cameraController.stopVideoRecording().then((value) async {
        var filePath = value.path;
        if (firstPath != null) {
          final file = await mergeVideos(value.path);
          filePath = file.path;
        } else {
          var file = File(value.path);
          file = await file.rename(value.path.replaceAll(".temp", '.mp4'));
          filePath = file.path;
          print(filePath);

        }

        await _saveFile(filePath, widget.testParams);

        // Finalize progress
        setState(() {
          _progressValue = 1.0;
          _progressLabel = 'Overall Progress ' +
              '$_completedUnits/$_totalUnits';
          _showProgress = false;
        });
    

        _vibrate();

        Navigator.of(context).pushAndRemoveUntil(
          CupertinoPageRoute(
            builder: (BuildContext context) {
              // return FeaturePage(
              //   testParam: widget.testParams,
              //   testId: Path.basenameWithoutExtension(filePath),
              //   name: widget.name,
              //   data: {
              //     'path': filePath,
              //     'start': start!.difference(recordingStart!).inMilliseconds /
              //         1000.0,
              //     'end':
              //         end!.difference(recordingStart!).inMilliseconds / 1000.0
              //   },
              // );
              return AudResultScreen(
                filePaths: {
                  'AUD': [filePath, csvPath!]
                },
                testId: testId,
                origin: 'test',
              );
            },
          ),
          ModalRoute.withName('/'),
        );
      });
    }
  }

  // @override
  // void didChangeAppLifecycleState(AppLifecycleState state) async {
  //   switch (state) {
  //     case AppLifecycleState.paused:
  //       cameraController.stopImageStream();
  //       _player.stop();
  //       break;
  //     case AppLifecycleState.resumed:
  //       if (!cameraController.value.isStreamingImages) {
  //         // await cameraController.startImageStream(processCameraImage);
  //       }
  //       break;
  //     default:
  //   }
  // }

  @override
  void dispose() {
    WidgetsBinding.instance.removeObserver(this);
    cameraController.dispose();
    _player.dispose();
    WakelockPlus.disable();

    super.dispose();
  }

  @override
  Widget build(BuildContext context) {
    var size = MediaQuery.of(context).size.width;
    return !_cameraInitialized
        ? const Center(child: CircularProgressIndicator())
        : Scaffold(
            resizeToAvoidBottomInset: false,
            appBar: AppBar(
              backgroundColor: Colors.blue,
              centerTitle: true,
              title: const Text(
                'Measurement',
                style: TextStyle(
                    color: Colors.white,
                    fontSize: 26,
                    fontWeight: FontWeight.bold),
              ),
            ),
            body: GestureDetector(
              behavior: HitTestBehavior.opaque,
              child: Column(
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
                          child: GestureDetector(
                            behavior: HitTestBehavior.translucent,
                            onTapDown: (details) async {
                              print('tapdown');

                              // Normalize the tap position
                              final size = MediaQuery.of(context).size;
                              final focusPoint = Offset(
                                details.localPosition.dx / size.width,
                                details.localPosition.dy / size.height,
                              );

                              // Set the focus point using camera controller
                              try {
                                print('set focus point $focusPoint');
                                await cameraController
                                    .setFocusPoint(focusPoint);
                              } catch (e) {
                                debugPrint('Error setting focus point: $e');
                              }
                            },
                            child: Stack(children: [
                              Container(
                                width: size,
                                height: size,
                                child: CameraPreview(
                                  cameraController,
                                ), // this is my CameraPreview
                              ),
                              if (!isRecording)
                                Positioned.fill(
                                  child: Icon(
                                    size: 350,
                                    Icons.remove_red_eye_outlined,
                                    color: Colors.white.withOpacity(0.7),
                                  ),
                                ),
                            ]),
                          ),
                        ),
                      ),
                    ),
                  ),
                  SizedBox(
                    height: 20,
                  ),
                  Padding(
                    padding: EdgeInsets.fromLTRB(50, 0, 25, 0),
                    child: Row(
                      mainAxisAlignment: MainAxisAlignment.center,
                      children: [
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
                        IconButton(
                            onPressed: () =>
                                !isRecording ? toggleCamera() : null,
                            icon: Icon(Icons.cameraswitch_outlined))
                      ],
                    ),
                  ),
                  Text(alertText),
                  if (isRecording)
                    Text("Please keep your eye open and minimize movements"),
                  Text(tapText),
                  if (isRecording && _showProgress)
                    Padding(
                      padding: const EdgeInsets.symmetric(horizontal: 24.0, vertical: 8.0),
                      child: TweenAnimationBuilder<double>(
                        tween: Tween<double>(begin: 0.0, end: _progressValue.clamp(0.0, 1.0)),
                        duration: const Duration(milliseconds: 400),
                        curve: Curves.easeInOut,
                        builder: (context, animatedValue, child) {
                          final barColor = _progressColor(animatedValue);
                          return Column(
                            crossAxisAlignment: CrossAxisAlignment.stretch,
                            children: [
                              ClipRRect(
                                borderRadius: BorderRadius.circular(6),
                                child: Stack(
                                  children: [
                                    Container(height: 10, color: Colors.grey.shade300),
                                    FractionallySizedBox(
                                      widthFactor: animatedValue,
                                      alignment: Alignment.centerLeft,
                                      child: AnimatedContainer(
                                        duration: const Duration(milliseconds: 400),
                                        curve: Curves.easeInOut,
                                        height: 10,
                                        color: barColor,
                                      ),
                                    ),
                                  ],
                                ),
                              ),
                              const SizedBox(height: 6),
                              Text(
                                _progressLabel,
                                textAlign: TextAlign.center,
                                style: const TextStyle(fontSize: 12, color: Colors.black54),
                              ),
                            ],
                          );
                        },
                      ),
                    ),
                  if (isConfirmVolume)
                    perferredVolume == null
                        ? Text(
                            "We couldn't get your prefered volume,\n volume from setting will be used.")
                        : Text(
                            'Your perfered volume is ${(perferredVolume! * 100).toInt()}%'),
                  // widget.testParams[testIndex] is LETest
                  //     ?
                  //     // Padding(
                  //     //     padding: EdgeInsets.fromLTRB(25, 0, 25,
                  //     //         MediaQuery.of(context).viewInsets.bottom + 10),
                  //     //     child: TextField(
                  //     //       controller: _scoreController,
                  //     //       decoration: InputDecoration(
                  //     //           alignLabelWithHint: true,
                  //     //           enabledBorder: OutlineInputBorder(),
                  //     //           labelText: 'Score'),
                  //     //       keyboardType:
                  //     //           TextInputType.numberWithOptions(signed: true),
                  //     //       inputFormatters: [
                  //     //         FilteringTextInputFormatter.digitsOnly,
                  //     //       ],
                  //     //       enabled: isRecording && inputEnable,
                  //     //       textInputAction: TextInputAction.done,
                  //     //       onSubmitted: (value) {
                  //     //         if (_scoreCompleter != null &&
                  //     //             !_scoreCompleter!.isCompleted) {
                  //     //           _scoreCompleter!.complete(int.parse(value));
                  //     //           setState(() {
                  //     //             inputEnable = false;
                  //     //           });
                  //     //         }
                  //     //       },
                  //     //     ),
                  //     //   )
                  //     ElevatedButton(
                  //         onPressed: () {}, child: Text('Enter a value'))
                  //     : SizedBox(),
                  ElevatedButton(
                      onPressed: isRecording ? null : _startRecording,
                      child: Text(isRecording
                          ? 'Recording...'
                          : 'Start Recording Now'))
                ],
              ),
            ),
      floatingActionButton: FloatingActionButton(
        shape: const CircleBorder(),
        onPressed: () {
          if (!_deviceOrientationDown) {
            _setPortraitDown();
          } else {
            _setPortraitUp();
          }
        },
        child: const Icon(Icons.screen_rotation_alt_rounded),
      ),
    );
  }
}

// class CreateImagesParams {
//   final Classifier classifier;
//   final CameraImage image;

//   CreateImagesParams(this.classifier, this.image);
// }
