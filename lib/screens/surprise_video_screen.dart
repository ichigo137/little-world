import 'package:flutter/material.dart';
import 'package:google_fonts/google_fonts.dart';
import 'package:video_player/video_player.dart';
import '../theme/app_theme.dart';

/// Plays the surprise video. Calls [onFinished] when the video ends,
/// or right away if the video cannot load, so the flow never gets stuck.
class SurpriseVideo extends StatefulWidget {
  final String assetPath;
  final VoidCallback onFinished;

  const SurpriseVideo({
    super.key,
    required this.assetPath,
    required this.onFinished,
  });

  @override
  State<SurpriseVideo> createState() => _SurpriseVideoState();
}

class _SurpriseVideoState extends State<SurpriseVideo> {
  late final VideoPlayerController _controller;
  bool _ready = false;
  bool _finished = false;

  @override
  void initState() {
    super.initState();
    _controller = VideoPlayerController.asset(widget.assetPath);
    _controller.addListener(_onTick);
    _init();
  }

  Future<void> _init() async {
    try {
      await _controller.initialize();
      if (!mounted) return;
      await _controller.setLooping(false);
      setState(() => _ready = true);
      await _controller.play();
    } catch (_) {
      _finish();
    }
  }

  void _onTick() {
    if (_finished) return;
    final value = _controller.value;
    if (!value.isInitialized) return;
    if (value.isCompleted ||
        (value.duration > Duration.zero &&
            value.position >= value.duration &&
            !value.isPlaying)) {
      _finish();
    }
  }

  void _finish() {
    if (_finished) return;
    _finished = true;
    widget.onFinished();
  }

  @override
  void dispose() {
    _controller.removeListener(_onTick);
    _controller.dispose();
    super.dispose();
  }

  @override
  Widget build(BuildContext context) {
    return ColoredBox(
      color: Colors.black,
      child: Stack(
        fit: StackFit.expand,
        children: [
          Center(
            child: _ready
                ? AspectRatio(
                    aspectRatio: _controller.value.aspectRatio,
                    child: VideoPlayer(_controller),
                  )
                : const SizedBox(
                    width: 36,
                    height: 36,
                    child: CircularProgressIndicator(
                      strokeWidth: 2.5,
                      color: AppTheme.gold,
                    ),
                  ),
          ),
          Positioned(
            top: 8,
            right: 8,
            child: SafeArea(
              child: TextButton(
                key: const Key('video_skip'),
                onPressed: _finish,
                style: TextButton.styleFrom(
                  foregroundColor: AppTheme.textLight,
                ),
                child: Text(
                  'skip',
                  style: GoogleFonts.comfortaa(fontSize: 13),
                ),
              ),
            ),
          ),
        ],
      ),
    );
  }
}
