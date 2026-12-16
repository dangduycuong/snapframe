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
  final TransformationController _transformController =
      TransformationController();
  bool _showControls = true;
  bool _isLandscapeLocked = false;
  bool _isTouchLocked = false;
  bool _showUnlockButton = false;
  bool _isZoomed = false;
  Timer? _hideTimer;

  @override
  void initState() {
    super.initState();
    widget.controller.addListener(_onTick);
    _transformController.addListener(_onTransformChanged);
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

  void _onTransformChanged() {
    final scale = _transformController.value.getMaxScaleOnAxis();
    final zoomed = scale > 1.02;
    if (zoomed != _isZoomed && mounted) {
      setState(() {
        _isZoomed = zoomed;
        if (_isZoomed) {
          _showControls = false;
        }
      });
    }
  }

  void _resetZoom() {
    _transformController.value = Matrix4.identity();
    setState(() {
      _isZoomed = false;
      _showControls = true;
    });
    _restartHideTimer();
  }

  void _restartHideTimer() {
    _hideTimer?.cancel();
    _hideTimer = Timer(const Duration(seconds: 3), () {
      if (!mounted) return;
      if (_isTouchLocked) {
        setState(() => _showUnlockButton = false);
      } else if (widget.controller.value.isPlaying) {
        setState(() => _showControls = false);
      }
    });
  }

  void _handleScreenTap() {
    if (_isTouchLocked) {
      setState(() => _showUnlockButton = !_showUnlockButton);
      if (_showUnlockButton) {
        _restartHideTimer();
      } else {
        _hideTimer?.cancel();
      }
      return;
    }

    setState(() => _showControls = !_showControls);
    if (_showControls) {
      _restartHideTimer();
    } else {
      _hideTimer?.cancel();
    }
  }

  void _lockTouch() {
    setState(() {
      _isTouchLocked = true;
      _showControls = false;
      _showUnlockButton = true;
    });
    _restartHideTimer();
  }

  void _unlockTouch() {
    HapticFeedback.mediumImpact();
    setState(() {
      _isTouchLocked = false;
      _showUnlockButton = false;
      _showControls = true;
    });
    _restartHideTimer();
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

  Future<void> _changeSpeed(double speed) async {
    await widget.controller.setPlaybackSpeed(speed);
    if (mounted) setState(() {});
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
    _transformController.removeListener(_onTransformChanged);
    _transformController.dispose();
    widget.controller.removeListener(_onTick);
    widget.controller.setPlaybackSpeed(1.0);
    SystemChrome.setEnabledSystemUIMode(SystemUiMode.edgeToEdge);
    SystemChrome.setPreferredOrientations([DeviceOrientation.portraitUp]);
    super.dispose();
  }

  @override
  Widget build(BuildContext context) {
    return PopScope(
      canPop: !_isTouchLocked,
      child: Scaffold(
        backgroundColor: Colors.black,
        body: GestureDetector(
          behavior: HitTestBehavior.opaque,
          onTap: _handleScreenTap,
          onDoubleTap: _isTouchLocked
              ? null
              : (_isZoomed ? _resetZoom : _togglePlay),
          child: Stack(
            fit: StackFit.expand,
            children: [
              InteractiveViewer(
                transformationController: _transformController,
                panEnabled: !_isTouchLocked,
                scaleEnabled: !_isTouchLocked,
                minScale: 1.0,
                maxScale: 4.0,
                child: Center(
                  child: AspectRatio(
                    aspectRatio: widget.controller.value.aspectRatio,
                    child: VideoPlayer(widget.controller),
                  ),
                ),
              ),
              if (!_isTouchLocked)
                AnimatedOpacity(
                  opacity: _showControls ? 1.0 : 0.0,
                  duration: const Duration(milliseconds: 220),
                  child: IgnorePointer(
                    ignoring: !_showControls,
                    child: FullscreenPlayerControlsOverlay(
                      controller: widget.controller,
                      isLandscapeLocked: _isLandscapeLocked,
                      onExitFullscreen: () => Navigator.of(context).pop(),
                      onLockControls: _lockTouch,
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
                      onChangeSpeed: _changeSpeed,
                    ),
                  ),
                ),
              if (_isZoomed && !_isTouchLocked)
                SafeArea(
                  child: Align(
                    alignment: Alignment.bottomCenter,
                    child: Padding(
                      padding: const EdgeInsets.only(bottom: 64),
                      child: FilledButton.tonalIcon(
                        onPressed: _resetZoom,
                        icon: const Icon(Icons.zoom_out_map, size: 18),
                        label: const Text('Đặt lại thu phóng (1x)'),
                      ),
                    ),
                  ),
                ),
              if (_isTouchLocked)
                SafeArea(
                  child: Align(
                    alignment: Alignment.topLeft,
                    child: Padding(
                      padding: const EdgeInsets.all(14),
                      child: AnimatedOpacity(
                        opacity: _showUnlockButton ? 1.0 : 0.0,
                        duration: const Duration(milliseconds: 200),
                        child: IgnorePointer(
                          ignoring: !_showUnlockButton,
                          child: Material(
                            color: Colors.black.withValues(alpha: 0.7),
                            borderRadius: BorderRadius.circular(24),
                            child: InkWell(
                              borderRadius: BorderRadius.circular(24),
                              onTap: _restartHideTimer,
                              onLongPress: _unlockTouch,
                              child: const Padding(
                                padding: EdgeInsets.symmetric(
                                  horizontal: 14,
                                  vertical: 8,
                                ),
                                child: Row(
                                  mainAxisSize: MainAxisSize.min,
                                  children: [
                                    Icon(
                                      Icons.lock,
                                      color: Colors.amberAccent,
                                      size: 18,
                                    ),
                                    SizedBox(width: 6),
                                    Text(
                                      'Giữ để mở khóa',
                                      style: TextStyle(
                                        color: Colors.white,
                                        fontSize: 12.5,
                                        fontWeight: FontWeight.w500,
                                      ),
                                    ),
                                  ],
                                ),
                              ),
                            ),
                          ),
                        ),
                      ),
                    ),
                  ),
                ),
            ],
          ),
        ),
      ),
    );
  }
}
