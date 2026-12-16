import 'dart:io';

import 'package:flutter/scheduler.dart';
import 'package:material_ui/material_ui.dart';
import 'package:video_player/video_player.dart';

import 'fullscreen_video_trim_dialog.dart';

class MiniVideoPlayerSection extends StatefulWidget {
  final File videoFile;
  final double startSec;
  final double endSec;
  final bool isBusy;
  final ValueChanged<double> onSetStart;
  final ValueChanged<double> onSetEnd;

  const MiniVideoPlayerSection({
    super.key,
    required this.videoFile,
    required this.startSec,
    required this.endSec,
    required this.isBusy,
    required this.onSetStart,
    required this.onSetEnd,
  });

  @override
  State<MiniVideoPlayerSection> createState() => _MiniVideoPlayerSectionState();
}

class _MiniVideoPlayerSectionState extends State<MiniVideoPlayerSection> {
  VideoPlayerController? _controller;
  bool _isInitialized = false;

  @override
  void initState() {
    super.initState();
    _initController();
  }

  @override
  void didUpdateWidget(covariant MiniVideoPlayerSection oldWidget) {
    super.didUpdateWidget(oldWidget);
    if (oldWidget.videoFile.path != widget.videoFile.path) {
      _disposeController();
      _initController();
    }
  }

  Future<void> _initController() async {
    final controller = VideoPlayerController.file(widget.videoFile);
    _controller = controller;
    await controller.initialize();
    await controller.setLooping(true);
    controller.addListener(_onTick);
    if (mounted) {
      setState(() => _isInitialized = true);
    }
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

  void _disposeController() {
    _controller?.removeListener(_onTick);
    _controller?.dispose();
    _controller = null;
    _isInitialized = false;
  }

  @override
  void dispose() {
    _disposeController();
    super.dispose();
  }

  String _formatPreciseTime(double seconds) {
    final mins = (seconds ~/ 60).toString().padLeft(2, '0');
    final secs = (seconds % 60).toStringAsFixed(2).padLeft(5, '0');
    return '$mins:$secs';
  }

  void _togglePlay() {
    final controller = _controller;
    if (controller == null || !_isInitialized) return;
    if (controller.value.isPlaying) {
      controller.pause();
    } else {
      controller.play();
    }
  }

  void _stepFrame(int deltaMs) {
    final controller = _controller;
    if (controller == null || !_isInitialized) return;
    controller.pause();
    final currentMs = controller.value.position.inMilliseconds;
    final maxMs = controller.value.duration.inMilliseconds;
    final targetMs = (currentMs + deltaMs).clamp(0, maxMs);
    controller.seekTo(Duration(milliseconds: targetMs));
  }

  void _openFullscreenDialog() {
    final controller = _controller;
    if (controller == null || !_isInitialized) return;
    showDialog<void>(
      context: context,
      builder: (_) => FullscreenVideoTrimDialog(
        controller: controller,
        initialStartSec: widget.startSec,
        initialEndSec: widget.endSec,
        onSetStart: widget.onSetStart,
        onSetEnd: widget.onSetEnd,
      ),
    );
  }

  @override
  Widget build(BuildContext context) {
    final controller = _controller;
    if (!_isInitialized || controller == null) {
      return const Padding(
        padding: EdgeInsets.symmetric(vertical: 20),
        child: Center(child: CircularProgressIndicator(strokeWidth: 2)),
      );
    }

    final currentSec = controller.value.position.inMilliseconds / 1000.0;
    final durationSec = controller.value.duration.inMilliseconds / 1000.0;

    return Container(
      margin: const EdgeInsets.only(top: 8),
      padding: const EdgeInsets.all(10),
      decoration: BoxDecoration(
        color: Theme.of(context).colorScheme.surface.withValues(alpha: 0.6),
        borderRadius: BorderRadius.circular(12),
      ),
      child: Column(
        children: [
          ClipRRect(
            borderRadius: BorderRadius.circular(10),
            child: SizedBox(
              height: 280,
              child: AspectRatio(
                aspectRatio: controller.value.aspectRatio,
                child: GestureDetector(
                  onTap: _togglePlay,
                  child: VideoPlayer(controller),
                ),
              ),
            ),
          ),
          const SizedBox(height: 6),
          Row(
            children: [
              IconButton(
                visualDensity: VisualDensity.compact,
                icon: Icon(
                  controller.value.isPlaying ? Icons.pause : Icons.play_arrow,
                ),
                onPressed: _togglePlay,
              ),
              IconButton(
                visualDensity: VisualDensity.compact,
                tooltip: 'Lùi 1 frame (0.03s)',
                icon: const Icon(Icons.skip_previous, size: 19),
                onPressed: () => _stepFrame(-30),
              ),
              IconButton(
                visualDensity: VisualDensity.compact,
                tooltip: 'Tiến 1 frame (0.03s)',
                icon: const Icon(Icons.skip_next, size: 19),
                onPressed: () => _stepFrame(30),
              ),
              Expanded(
                child: SliderTheme(
                  data: SliderTheme.of(context).copyWith(
                    thumbShape: const RoundSliderThumbShape(
                      enabledThumbRadius: 6,
                    ),
                    trackHeight: 2,
                  ),
                  child: Slider(
                    value: currentSec.clamp(0.0, durationSec),
                    min: 0.0,
                    max: durationSec > 0 ? durationSec : 1.0,
                    onChanged: (val) {
                      controller.seekTo(
                        Duration(milliseconds: (val * 1000).round()),
                      );
                    },
                  ),
                ),
              ),
              Text(
                _formatPreciseTime(currentSec),
                style: const TextStyle(
                  fontSize: 12,
                  fontWeight: FontWeight.bold,
                  fontFeatures: [FontFeature.tabularFigures()],
                ),
              ),
              IconButton(
                visualDensity: VisualDensity.compact,
                tooltip: 'Phóng to video',
                icon: const Icon(Icons.fullscreen, size: 20),
                onPressed: _openFullscreenDialog,
              ),
            ],
          ),
          Row(
            children: [
              Expanded(
                child: OutlinedButton.icon(
                  onPressed: widget.isBusy
                      ? null
                      : () => widget.onSetStart(currentSec),
                  icon: const Icon(Icons.first_page, size: 16),
                  label: Text(
                    'Chốt đầu (${_formatPreciseTime(widget.startSec)})',
                    style: const TextStyle(fontSize: 11),
                  ),
                ),
              ),
              const SizedBox(width: 8),
              Expanded(
                child: OutlinedButton.icon(
                  onPressed: widget.isBusy
                      ? null
                      : () => widget.onSetEnd(currentSec),
                  icon: const Icon(Icons.last_page, size: 16),
                  label: Text(
                    'Chốt cuối (${_formatPreciseTime(widget.endSec)})',
                    style: const TextStyle(fontSize: 11),
                  ),
                ),
              ),
            ],
          ),
        ],
      ),
    );
  }
}
