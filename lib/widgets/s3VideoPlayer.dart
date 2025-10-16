import 'package:flutter/material.dart';
import 'package:video_player/video_player.dart';

class S3VideoPlayer extends StatefulWidget {
  final VideoPlayerController controller;
  final void Function() initializationCallback;
  const S3VideoPlayer(
      {super.key,
      required this.controller,
      required this.initializationCallback});

  @override
  State<S3VideoPlayer> createState() => _S3VideoPlayerState();
}

class _S3VideoPlayerState extends State<S3VideoPlayer> {
  bool _isInitialized = false;

  @override
  void initState() {
    super.initState();
    widget.controller.initialize().then((_) {
      widget.initializationCallback();
      setState(() {
        _isInitialized = true;
      });
    });

    // widget.controller.addListener(() {
    //   // Triggers every time position/state changes
    //   if (mounted) setState(() {});
    // });
  }

  @override
  void dispose() {
    widget.controller.dispose();
    super.dispose();
  }

  String _formatDuration(Duration d) {
    final minutes = d.inMinutes.remainder(60).toString().padLeft(2, '0');
    final seconds = d.inSeconds.remainder(60).toString().padLeft(2, '0');
    return '$minutes:$seconds';
  }

  @override
  Widget build(BuildContext context) {
    return _isInitialized
        ? Column(
            mainAxisSize: MainAxisSize.min,
            children: [
              SizedBox(
                  width: 300,
                  height: 200,
                  child: FittedBox(
                      fit: BoxFit.contain,
                      child: SizedBox(
                          width: widget.controller.value.size.width,
                          height: widget.controller.value.size.height,
                          child: VideoPlayer(widget.controller)))),
              VideoProgressIndicator(
                widget.controller,
                allowScrubbing: true,
                padding: const EdgeInsets.symmetric(vertical: 8),
              ),
              Row(
                mainAxisAlignment: MainAxisAlignment.center,
                children: [
                  IconButton(
                    icon: Icon(
                      widget.controller.value.isPlaying
                          ? Icons.pause
                          : Icons.play_arrow,
                    ),
                    onPressed: () {
                      setState(() {
                        widget.controller.value.isPlaying
                            ? widget.controller.pause()
                            : widget.controller.seekTo(Duration.zero).then((_) {
                                widget.controller.play();
                              });
                      });
                    },
                  ),
                  Text(_formatDuration(widget.controller.value.position)),
                  const Text(" / "),
                  Text(_formatDuration(widget.controller.value.duration)),
                ],
              ),
            ],
          )
        : const Center(child: CircularProgressIndicator());
  }
}
