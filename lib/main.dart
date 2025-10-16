import 'package:audiosight/authFlow.dart';
import 'package:audiosight/homeScreen.dart';
import 'package:audiosight/loginScreen.dart';
import 'package:audiosight/medQuest.dart';
import 'package:audiosight/recordingScreen.dart';
import 'package:audiosight/resultScreen.dart';
import 'package:audiosight/testSetupScreen.dart';
import 'package:camera/camera.dart';
import 'package:flutter/material.dart';
import 'package:flutter/services.dart';

late List<CameraDescription> cameras;

Future<void> main() async {
  WidgetsFlutterBinding.ensureInitialized();

  // Get a list of cameras
  cameras = await availableCameras();

  runApp(const MainApp());
}

class MainApp extends StatefulWidget {
  const MainApp({super.key});

  @override
  State<MainApp> createState() => _MainAppState();
}

class _MainAppState extends State<MainApp> {
  @override
  Widget build(BuildContext context) {
    SystemChrome.setPreferredOrientations([
      DeviceOrientation.portraitUp,
      DeviceOrientation.portraitDown,
    ]);

    return MaterialApp(
      routes: {
        '/setup': (context) => TestSetUp(questions: const {}),
        '/medQuest': (context) => const MedQuest(),
      },
      theme: ThemeData(
        brightness: Brightness.light,
        scaffoldBackgroundColor: const Color(0xffF9FCFF),
        primaryColor: Colors.black,
        colorScheme: const ColorScheme.light(
          primary: Colors.black,
          onPrimary: Colors.white,
          secondary: Colors.black,
          onSecondary: Colors.white,
          surface: Colors.white,
          onSurface: Colors.black,
        ),
      ),
      home: const AuthFlow(),
    );
  }
}
