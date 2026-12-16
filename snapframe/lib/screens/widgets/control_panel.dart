import 'dart:io';

import 'package:material_ui/material_ui.dart';

import 'extraction_settings_section.dart';
import 'mini_video_player_section.dart';
import 'video_source_bar.dart';

class ControlPanel extends StatefulWidget {
  final File? videoFile;
  final double videoDurationSec;
  final String videoQualityInfo;
  final double startSec;
  final double endSec;
  final double intervalSec;
  final bool isBusy;
  final VoidCallback onPickVideo;
  final ValueChanged<String> onSubmitUrl;
  final VoidCallback onSaveVideo;
  final void Function(double start, double end) onTimeRangeChanged;
  final ValueChanged<double> onIntervalChanged;
  final VoidCallback onExtract;

  const ControlPanel({
    super.key,
    required this.videoFile,
    required this.videoDurationSec,
    required this.videoQualityInfo,
    required this.startSec,
    required this.endSec,
    required this.intervalSec,
    required this.isBusy,
    required this.onPickVideo,
    required this.onSubmitUrl,
    required this.onSaveVideo,
    required this.onTimeRangeChanged,
    required this.onIntervalChanged,
    required this.onExtract,
  });

  @override
  State<ControlPanel> createState() => _ControlPanelState();
}

class _ControlPanelState extends State<ControlPanel> {
  bool _isExpanded = true;
  bool _showPreviewPlayer = false;

  String _formatTime(double seconds) {
    final mins = (seconds ~/ 60).toString().padLeft(2, '0');
    final secs = (seconds % 60).toStringAsFixed(1).padLeft(4, '0');
    return '$mins:$secs';
  }

  int _estimateFrameCount() {
    if (widget.videoFile == null || widget.endSec <= widget.startSec) return 0;
    final durationMs = ((widget.endSec - widget.startSec) * 1000).round();
    final stepMs = (widget.intervalSec * 1000).round();
    if (stepMs <= 0) return 0;
    return (durationMs ~/ stepMs) + 1;
  }

  void _handleSetStart(double sec) {
    final clampedStart = sec.clamp(0.0, widget.videoDurationSec);
    final adjustedEnd = clampedStart >= widget.endSec
        ? (clampedStart + 0.1).clamp(0.0, widget.videoDurationSec)
        : widget.endSec;
    widget.onTimeRangeChanged(clampedStart, adjustedEnd);
  }

  void _handleSetEnd(double sec) {
    final clampedEnd = sec.clamp(0.0, widget.videoDurationSec);
    final adjustedStart = clampedEnd <= widget.startSec
        ? (clampedEnd - 0.1).clamp(0.0, widget.videoDurationSec)
        : widget.startSec;
    widget.onTimeRangeChanged(adjustedStart, clampedEnd);
  }

  @override
  Widget build(BuildContext context) {
    final fileName = widget.videoFile != null
        ? widget.videoFile!.path.split('/').last
        : 'Chưa chọn video nào';
    final hasValidDuration =
        widget.videoFile != null && widget.videoDurationSec > 0;
    final estimatedCount = _estimateFrameCount();
    final maxPanelHeight = MediaQuery.sizeOf(context).height * 0.72;

    return ConstrainedBox(
      constraints: BoxConstraints(maxHeight: maxPanelHeight),
      child: Container(
        padding: const EdgeInsets.symmetric(horizontal: 14, vertical: 10),
        decoration: BoxDecoration(
          color: Theme.of(context).colorScheme.surfaceContainerHighest
              .withValues(alpha: 0.4),
          borderRadius: BorderRadius.circular(16),
        ),
        child: Column(
          mainAxisSize: MainAxisSize.min,
          crossAxisAlignment: CrossAxisAlignment.stretch,
          children: [
            InkWell(
              borderRadius: BorderRadius.circular(8),
              onTap: () => setState(() => _isExpanded = !_isExpanded),
              child: Padding(
                padding: const EdgeInsets.symmetric(vertical: 2),
                child: Row(
                  children: [
                    Icon(
                      Icons.tune,
                      size: 18,
                      color: Theme.of(context).colorScheme.primary,
                    ),
                    const SizedBox(width: 8),
                    Expanded(
                      child: Text(
                        _isExpanded
                            ? 'Bảng điều khiển tách ảnh'
                            : (hasValidDuration
                                  ? '${_formatTime(widget.startSec)} - ${_formatTime(widget.endSec)} • ${widget.intervalSec.toStringAsFixed(2)}s'
                                  : fileName),
                        maxLines: 1,
                        overflow: TextOverflow.ellipsis,
                        style: const TextStyle(
                          fontSize: 13,
                          fontWeight: FontWeight.w600,
                        ),
                      ),
                    ),
                    Text(
                      _isExpanded ? 'Thu gọn' : 'Mở rộng',
                      style: TextStyle(
                        fontSize: 12,
                        color: Theme.of(context).colorScheme.primary,
                      ),
                    ),
                    const SizedBox(width: 4),
                    Icon(
                      _isExpanded
                          ? Icons.keyboard_arrow_up
                          : Icons.keyboard_arrow_down,
                      size: 20,
                      color: Theme.of(context).colorScheme.primary,
                    ),
                  ],
                ),
              ),
            ),
            if (_isExpanded) ...[
              const SizedBox(height: 10),
              Flexible(
                child: SingleChildScrollView(
                  child: Column(
                    crossAxisAlignment: CrossAxisAlignment.stretch,
                    children: [
                      VideoSourceBar(
                        videoFile: widget.videoFile,
                        videoQualityInfo: widget.videoQualityInfo,
                        hasValidDuration: hasValidDuration,
                        isBusy: widget.isBusy,
                        showPreviewPlayer: _showPreviewPlayer,
                        onPickVideo: widget.onPickVideo,
                        onSubmitUrl: widget.onSubmitUrl,
                        onSaveVideo: widget.onSaveVideo,
                        onTogglePreview: () {
                          setState(
                            () => _showPreviewPlayer = !_showPreviewPlayer,
                          );
                        },
                      ),

                      if (hasValidDuration && _showPreviewPlayer)
                        MiniVideoPlayerSection(
                          videoFile: widget.videoFile!,
                          startSec: widget.startSec,
                          endSec: widget.endSec,
                          isBusy: widget.isBusy,
                          onSetStart: _handleSetStart,
                          onSetEnd: _handleSetEnd,
                        ),
                      ExtractionSettingsSection(
                        hasVideo: hasValidDuration,
                        videoDurationSec: widget.videoDurationSec,
                        startSec: widget.startSec,
                        endSec: widget.endSec,
                        intervalSec: widget.intervalSec,
                        isBusy: widget.isBusy,
                        onTimeRangeChanged: widget.onTimeRangeChanged,
                        onIntervalChanged: widget.onIntervalChanged,
                      ),
                    ],
                  ),
                ),
              ),
              const SizedBox(height: 8),
              FilledButton.icon(
                onPressed: (widget.videoFile == null || widget.isBusy)
                    ? null
                    : () {
                        setState(() {
                          _showPreviewPlayer = false;
                          _isExpanded = false;
                        });
                        widget.onExtract();
                      },
                icon: const Icon(Icons.auto_awesome_motion),
                label: Text(
                  hasValidDuration
                      ? 'Tách ảnh (~$estimatedCount ảnh)'
                      : 'Tách ảnh',
                ),
              ),
            ],
          ],
        ),
      ),
    );
  }
}
