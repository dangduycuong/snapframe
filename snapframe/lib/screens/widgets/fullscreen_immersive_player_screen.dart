import 'dart:async';

import 'package:flutter/scheduler.dart';
import 'package:flutter/services.dart';
import 'package:material_ui/material_ui.dart';
import 'package:video_player/video_player.dart';

import 'fullscreen_player_controls_overlay.dart';

class FullscreenImmersivePlayerScreen extends StatefulWidget {
  final VideoPlayerController controller;

  const FullscreenImmersivePlayerScreen({super.key, required this.controller});

  @override
  State<FullscreenImmersivePlayerScreen> createState() =>
      _FullscreenImmersivePlayerScreenState();
}

class _FullscreenImmersivePlayerScreenState
    extends State<FullscreenImmersivePlayerScreen> {
  bool _showControls = true;
  bool _isLandscapeLocked = false;
  Timer? _hideTimer;

  @override
  void initState() {
    super.initState();
    widget.controller.addListener(_onTick);
    SystemChrome.setEnabledSystemUIMode(SystemUiMode.immersiveSticky);
    WidgetsBinding.instance.addPostFrameCallback((_) {
      if (mounted && !widget.controller.value.isPlaying) {
        widget.controller.play();
      }
    });
    _restartHideTimer();
  }

  void _onTick() {
    if (!mounted) return;
    if (SchedulerBinding.instance.schedulerPhase ==
        SchedulerPhase.persistentCallbacks) {
      WidgetsBinding.instance.addPostFrameCallback((_) {
        if (mounted) setState(() {});
      });
    } else {
      setState(() {});
    }
  }

  void _restartHideTimer() {
    _hideTimer?.cancel();
    _hideTimer = Timer(const Duration(seconds: 3), () {
      if (mounted && widget.controller.value.isPlaying) {
        setState(() => _showControls = false);
      }
    });
  }

  void _toggleControls() {
    setState(() => _showControls = !_showControls);
    if (_showControls) {
      _restartHideTimer();
    } else {
      _hideTimer?.cancel();
    }
  }

  void _togglePlay() {
    if (widget.controller.value.isPlaying) {
      widget.controller.pause();
      _hideTimer?.cancel();
      setState(() => _showControls = true);
    } else {
      widget.controller.play();
      _restartHideTimer();
    }
  }

  void _seekRelative(int deltaSeconds) {
    final current = widget.controller.value.position;
    final max = widget.controller.value.duration;
    final targetMs = (current.inMilliseconds + deltaSeconds * 1000).clamp(
      0,
      max.inMilliseconds,
    );
    widget.controller.seekTo(Duration(milliseconds: targetMs));
    _restartHideTimer();
  }

  Future<void> _toggleOrientation() async {
    setState(() => _isLandscapeLocked = !_isLandscapeLocked);
    if (_isLandscapeLocked) {
      await SystemChrome.setPreferredOrientations([
        DeviceOrientation.landscapeLeft,
        DeviceOrientation.landscapeRight,
      ]);
    } else {
      await SystemChrome.setPreferredOrientations([
        DeviceOrientation.portraitUp,
      ]);
    }
    _restartHideTimer();
  }

  @override
  void dispose() {
    _hideTimer?.cancel();
    widget.controller.removeListener(_onTick);
    SystemChrome.setEnabledSystemUIMode(SystemUiMode.edgeToEdge);
    SystemChrome.setPreferredOrientations([DeviceOrientation.portraitUp]);
    super.dispose();
  }

  @override
  Widget build(BuildContext context) {
    return Scaffold(
      backgroundColor: Colors.black,
      body: GestureDetector(
        behavior: HitTestBehavior.opaque,
        onTap: _toggleControls,
        onDoubleTap: _togglePlay,
        child: Stack(
          fit: StackFit.expand,
          children: [
            Center(
              child: AspectRatio(
                aspectRatio: widget.controller.value.aspectRatio,
                child: VideoPlayer(widget.controller),
              ),
            ),
            AnimatedOpacity(
              opacity: _showControls ? 1.0 : 0.0,
              duration: const Duration(milliseconds: 220),
              child: IgnorePointer(
                ignoring: !_showControls,
                child: FullscreenPlayerControlsOverlay(
                  controller: widget.controller,
                  isLandscapeLocked: _isLandscapeLocked,
                  onBack: () => Navigator.of(context).pop(),
                  onToggleLoop: () async {
                    await widget.controller.setLooping(
                      !widget.controller.value.isLooping,
                    );
                    setState(() {});
                    _restartHideTimer();
                  },
                  onToggleOrientation: _toggleOrientation,
                  onTogglePlay: _togglePlay,
                  onSeekRelative: _seekRelative,
                  onSeekToSec: (val) {
                    widget.controller.seekTo(
                      Duration(milliseconds: (val * 1000).round()),
                    );
                    _restartHideTimer();
                  },
                ),
              ),
            ),
          ],
        ),
      ),
    );
  }
}
