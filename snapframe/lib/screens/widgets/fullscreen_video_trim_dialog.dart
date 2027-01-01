import 'dart:async';

import 'package:flutter/scheduler.dart';
import 'package:material_ui/material_ui.dart';
import 'package:video_player/video_player.dart';

import 'fullscreen_immersive_player_screen.dart';

class FullscreenVideoTrimDialog extends StatefulWidget {
  final VideoPlayerController controller;
  final double initialStartSec;
  final double initialEndSec;
  final ValueChanged<double> onSetStart;
  final ValueChanged<double> onSetEnd;

  const FullscreenVideoTrimDialog({
    super.key,
    required this.controller,
    required this.initialStartSec,
    required this.initialEndSec,
    required this.onSetStart,
    required this.onSetEnd,
  });

  @override
  State<FullscreenVideoTrimDialog> createState() =>
      _FullscreenVideoTrimDialogState();
}

class _FullscreenVideoTrimDialogState extends State<FullscreenVideoTrimDialog> {
  final TransformationController _transformController =
      TransformationController();
  Offset _doubleTapPosition = Offset.zero;
  late double _startSec;
  late double _endSec;
  bool _showOverlayControls = true;
  Timer? _hideOverlayTimer;

  @override
  void initState() {
    super.initState();
    _startSec = widget.initialStartSec;
    _endSec = widget.initialEndSec;
    widget.controller.addListener(_onTick);
    _revealOverlayTemporarily();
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

  void _revealOverlayTemporarily() {
    _hideOverlayTimer?.cancel();
    setState(() => _showOverlayControls = true);
    _hideOverlayTimer = Timer(const Duration(milliseconds: 2800), () {
      if (mounted) {
        setState(() => _showOverlayControls = false);
      }
    });
  }

  void _toggleOverlay() {
    if (_showOverlayControls) {
      _hideOverlayTimer?.cancel();
      setState(() => _showOverlayControls = false);
    } else {
      _revealOverlayTemporarily();
    }
  }

  @override
  void dispose() {
    _transformController.dispose();
    _hideOverlayTimer?.cancel();
    widget.controller.removeListener(_onTick);
    super.dispose();
  }

  String _formatPreciseTime(double seconds) {
    final mins = (seconds ~/ 60).toString().padLeft(2, '0');
    final secs = (seconds % 60).toStringAsFixed(2).padLeft(5, '0');
    return '$mins:$secs';
  }

  void _togglePlayPause() {
    if (widget.controller.value.isPlaying) {
      widget.controller.pause();
    } else {
      widget.controller.play();
    }
    _revealOverlayTemporarily();
  }

  void _stepFrame(int deltaMs) {
    widget.controller.pause();
    final currentMs = widget.controller.value.position.inMilliseconds;
    final maxMs = widget.controller.value.duration.inMilliseconds;
    final targetMs = (currentMs + deltaMs).clamp(0, maxMs);
    widget.controller.seekTo(Duration(milliseconds: targetMs));
  }

  void _openImmersiveFullscreen() {
    _hideOverlayTimer?.cancel();
    Navigator.of(context).pop();
    Navigator.of(context).push(
      MaterialPageRoute(
        builder: (_) =>
            FullscreenImmersivePlayerScreen(controller: widget.controller),
      ),
    );
  }

  @override
  Widget build(BuildContext context) {
    final currentSec = widget.controller.value.position.inMilliseconds / 1000.0;
    final durationSec =
        widget.controller.value.duration.inMilliseconds / 1000.0;
    final isPlaying = widget.controller.value.isPlaying;

    return Dialog.fullscreen(
      backgroundColor: Colors.black,
      child: SafeArea(
        child: Padding(
          padding: const EdgeInsets.symmetric(horizontal: 16, vertical: 8),
          child: Column(
            children: [
            Row(
              mainAxisAlignment: MainAxisAlignment.spaceBetween,
              children: [
                const Text(
                  'Soi khung hình chi tiết',
                  style: TextStyle(fontWeight: FontWeight.bold, fontSize: 16, color: Colors.white),
                ),
                IconButton(
                  visualDensity: VisualDensity.compact,
                  icon: const Icon(Icons.close, color: Colors.white),
                  onPressed: () => Navigator.of(context).pop(),
                ),
              ],
            ),
            Expanded(
              child: Center(
                child: ClipRRect(
                borderRadius: BorderRadius.circular(12),
                child: AspectRatio(
                  aspectRatio: widget.controller.value.aspectRatio,
                  child: Stack(
                    fit: StackFit.expand,
                    children: [
                      GestureDetector(
                        behavior: HitTestBehavior.opaque,
                        onTap: _toggleOverlay,
                        onDoubleTapDown: (details) =>
                            _doubleTapPosition = details.localPosition,
                        onDoubleTap: () {
                          final scale = _transformController.value
                              .getMaxScaleOnAxis();
                          if (scale > 1.02) {
                            _transformController.value = Matrix4.identity();
                          } else {
                            const double targetScale = 2.5;
                            final x =
                                -_doubleTapPosition.dx * (targetScale - 1);
                            final y =
                                -_doubleTapPosition.dy * (targetScale - 1);
                            _transformController.value = Matrix4.identity()
                              ..translateByDouble(x, y, 0.0, 1.0)
                              ..scaleByDouble(
                                targetScale,
                                targetScale,
                                1.0,
                                1.0,
                              );
                          }
                        },
                        child: InteractiveViewer(
                          transformationController: _transformController,
                          minScale: 1.0,
                          maxScale: 4.0,
                          child: VideoPlayer(widget.controller),
                        ),
                      ),

                      IgnorePointer(
                        ignoring: !_showOverlayControls,
                        child: AnimatedOpacity(
                          opacity: _showOverlayControls ? 1.0 : 0.0,
                          duration: const Duration(milliseconds: 200),
                          child: Stack(
                            fit: StackFit.expand,
                            children: [
                              Center(
                                child: Material(
                                  color: Colors.black.withValues(alpha: 0.6),
                                  shape: const CircleBorder(),
                                  child: IconButton(
                                    iconSize: 38,
                                    color: Colors.white,
                                    icon: Icon(
                                      isPlaying
                                          ? Icons.pause
                                          : Icons.play_arrow,
                                    ),
                                    onPressed: _togglePlayPause,
                                  ),
                                ),
                              ),
                              Positioned(
                                right: 10,
                                bottom: 10,
                                child: Material(
                                  color: Colors.black.withValues(alpha: 0.65),
                                  borderRadius: BorderRadius.circular(20),
                                  child: InkWell(
                                    borderRadius: BorderRadius.circular(20),
                                    onTap: _openImmersiveFullscreen,
                                    child: const Padding(
                                      padding: EdgeInsets.symmetric(
                                        horizontal: 10,
                                        vertical: 6,
                                      ),
                                      child: Row(
                                        mainAxisSize: MainAxisSize.min,
                                        children: [
                                          Icon(
                                            Icons.fullscreen,
                                            color: Colors.white,
                                            size: 18,
                                          ),
                                          SizedBox(width: 4),
                                          Text(
                                            'Toàn màn hình',
                                            style: TextStyle(
                                              color: Colors.white,
                                              fontSize: 11.5,
                                              fontWeight: FontWeight.w500,
                                            ),
                                          ),
                                        ],
                                      ),
                                    ),
                                  ),
                                ),
                              ),
                            ],
                          ),
                        ),
                      ),
                    ],
                  ),
                ),
              ),
              ),
            ),
            const SizedBox(height: 12),
            Row(
              children: [
                IconButton(
                  icon: Icon(isPlaying ? Icons.pause : Icons.play_arrow, color: Colors.white),
                  onPressed: _togglePlayPause,
                ),
                IconButton(
                  tooltip: 'Lùi 1 frame (0.03s)',
                  icon: const Icon(Icons.skip_previous, color: Colors.white),
                  onPressed: () => _stepFrame(-30),
                ),
                IconButton(
                  tooltip: 'Tiến 1 frame (0.03s)',
                  icon: const Icon(Icons.skip_next, color: Colors.white),
                  onPressed: () => _stepFrame(30),
                ),
                Expanded(
                  child: Slider(
                    value: currentSec.clamp(0.0, durationSec),
                    min: 0.0,
                    max: durationSec > 0 ? durationSec : 1.0,
                    onChanged: (val) {
                      widget.controller.seekTo(
                        Duration(milliseconds: (val * 1000).round()),
                      );
                    },
                  ),
                ),
                Text(
                  _formatPreciseTime(currentSec),
                  style: const TextStyle(
                    fontSize: 13,
                    fontWeight: FontWeight.bold,
                    fontFeatures: [FontFeature.tabularFigures()],
                  ),
                ),
              ],
            ),
            Row(
              children: [
                Expanded(
                  child: FilledButton.tonalIcon(
                    onPressed: () {
                      setState(() => _startSec = currentSec);
                      widget.onSetStart(currentSec);
                    },
                    icon: const Icon(Icons.first_page, size: 18),
                    label: Text(
                      'Đầu (${_formatPreciseTime(_startSec)})',
                      style: const TextStyle(fontSize: 12),
                    ),
                  ),
                ),
                const SizedBox(width: 8),
                Expanded(
                  child: FilledButton.tonalIcon(
                    onPressed: () {
                      setState(() => _endSec = currentSec);
                      widget.onSetEnd(currentSec);
                    },
                    icon: const Icon(Icons.last_page, size: 18),
                    label: Text(
                      'Cuối (${_formatPreciseTime(_endSec)})',
                      style: const TextStyle(fontSize: 12),
                    ),
                  ),
                ),
              ],
            ),
          ],
          ),
        ),
      ),
    );
  }
}