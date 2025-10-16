import 'package:flutter/material.dart';
import 'package:video_player/video_player.dart';

class VideoInstructionPage extends StatefulWidget {
  const VideoInstructionPage({super.key});

  @override
  State<VideoInstructionPage> createState() => _VideoInstructionPageState();
}

class _VideoInstructionPageState extends State<VideoInstructionPage> {
  late VideoPlayerController _controller;
  bool _isInitialized = false;

  @override
  void initState() {
    super.initState();
    _controller = VideoPlayerController.asset('assets/guidelines/Dix-Hallpike.mov')
      ..initialize().then((_) {
        setState(() => _isInitialized = true);
        _controller.setVolume(1.0);
        _controller.play();
      });
  }

  @override
  void dispose() {
    _controller.dispose();
    super.dispose();
  }

  @override
  Widget build(BuildContext context) {
    return AspectRatio(
      aspectRatio: _isInitialized ? _controller.value.aspectRatio : 16 / 9,
      child: _isInitialized
          ? VideoPlayer(_controller)
          : Center(child: CircularProgressIndicator()),
    );
  }
}
