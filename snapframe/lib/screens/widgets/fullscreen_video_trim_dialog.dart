import 'package:material_ui/material_ui.dart';
import 'package:video_player/video_player.dart';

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
  late double _startSec;
  late double _endSec;

  @override
  void initState() {
    super.initState();
    _startSec = widget.initialStartSec;
    _endSec = widget.initialEndSec;
    widget.controller.addListener(_onTick);
  }

  void _onTick() {
    if (mounted) setState(() {});
  }

  @override
  void dispose() {
    widget.controller.removeListener(_onTick);
    super.dispose();
  }

  String _formatPreciseTime(double seconds) {
    final mins = (seconds ~/ 60).toString().padLeft(2, '0');
    final secs = (seconds % 60).toStringAsFixed(2).padLeft(5, '0');
    return '$mins:$secs';
  }

  void _togglePlay() {
    if (widget.controller.value.isPlaying) {
      widget.controller.pause();
    } else {
      widget.controller.play();
    }
  }

  void _stepFrame(int deltaMs) {
    widget.controller.pause();
    final currentMs = widget.controller.value.position.inMilliseconds;
    final maxMs = widget.controller.value.duration.inMilliseconds;
    final targetMs = (currentMs + deltaMs).clamp(0, maxMs);
    widget.controller.seekTo(Duration(milliseconds: targetMs));
  }

  @override
  Widget build(BuildContext context) {
    final currentSec = widget.controller.value.position.inMilliseconds / 1000.0;
    final durationSec =
        widget.controller.value.duration.inMilliseconds / 1000.0;

    return Dialog(
      insetPadding: const EdgeInsets.symmetric(horizontal: 12, vertical: 24),
      shape: RoundedRectangleBorder(borderRadius: BorderRadius.circular(16)),
      child: Padding(
        padding: const EdgeInsets.all(12),
        child: Column(
          mainAxisSize: MainAxisSize.min,
          children: [
            Row(
              mainAxisAlignment: MainAxisAlignment.spaceBetween,
              children: [
                const Text(
                  'Soi khung hình chi tiết',
                  style: TextStyle(fontWeight: FontWeight.bold, fontSize: 15),
                ),
                IconButton(
                  visualDensity: VisualDensity.compact,
                  icon: const Icon(Icons.close),
                  onPressed: () => Navigator.of(context).pop(),
                ),
              ],
            ),
            Flexible(
              child: ClipRRect(
                borderRadius: BorderRadius.circular(12),
                child: AspectRatio(
                  aspectRatio: widget.controller.value.aspectRatio,
                  child: GestureDetector(
                    onTap: _togglePlay,
                    child: VideoPlayer(widget.controller),
                  ),
                ),
              ),
            ),
            const SizedBox(height: 8),
            Row(
              children: [
                IconButton(
                  icon: Icon(
                    widget.controller.value.isPlaying
                        ? Icons.pause
                        : Icons.play_arrow,
                  ),
                  onPressed: _togglePlay,
                ),
                IconButton(
                  tooltip: 'Lùi 1 frame (0.03s)',
                  icon: const Icon(Icons.skip_previous),
                  onPressed: () => _stepFrame(-30),
                ),
                IconButton(
                  tooltip: 'Tiến 1 frame (0.03s)',
                  icon: const Icon(Icons.skip_next),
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
    );
  }
}
