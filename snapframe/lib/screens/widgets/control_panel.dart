import 'dart:io';

import 'package:material_ui/material_ui.dart';
import 'package:flutter/services.dart';
import 'package:snapframe/lib/screens/widgets/extraction_settings_section.dart';

class ControlPanel extends StatefulWidget {
  final File? videoFile;
  final double videoDurationSec;
  final double startSec;
  final double endSec;
  final double intervalSec;
  final bool isBusy;
  final VoidCallback onPickVideo;
  final ValueChanged<String> onSubmitUrl;
  final void Function(double start, double end) onTimeRangeChanged;
  final ValueChanged<double> onIntervalChanged;
  final VoidCallback onExtract;

  const ControlPanel({
    super.key,
    required this.videoFile,
    required this.videoDurationSec,
    required this.startSec,
    required this.endSec,
    required this.intervalSec,
    required this.isBusy,
    required this.onPickVideo,
    required this.onSubmitUrl,
    required this.onTimeRangeChanged,
    required this.onIntervalChanged,
    required this.onExtract,
  });

  @override
  State<ControlPanel> createState() => _ControlPanelState();
}

class _ControlPanelState extends State<ControlPanel> {
  final TextEditingController _urlController = TextEditingController();
  bool _isExpanded = true;

  @override
  void dispose() {
    _urlController.dispose();
    super.dispose();
  }

  Future<void> _pasteAndRun() async {
    final clipData = await Clipboard.getData(Clipboard.kTextPlain);
    final text = clipData?.text?.trim() ?? '';
    if (text.isNotEmpty) {
      _urlController.text = text;
      widget.onSubmitUrl(text);
    }
  }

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

  @override
  Widget build(BuildContext context) {
    final fileName = widget.videoFile != null
        ? widget.videoFile!.path.split('/').last
        : 'Chưa chọn video nào';

    final hasValidDuration =
        widget.videoFile != null && widget.videoDurationSec > 0;
    final estimatedCount = _estimateFrameCount();

    return Container(
      padding: const EdgeInsets.symmetric(horizontal: 14, vertical: 10),
      decoration: BoxDecoration(
        color: Theme.of(context).colorScheme.surfaceContainerHighest
            .withValues(alpha: 0.4),
        borderRadius: BorderRadius.circular(16),
      ),
      child: Column(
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
                                ? '${_formatTime(widget.startSec)} - ${_formatTime(widget.endSec)} • ${widget.intervalSec.toStringAsFixed(1)}s'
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
            Row(
              children: [
                Expanded(
                  child: TextField(
                    controller: _urlController,
                    enabled: !widget.isBusy,
                    decoration: InputDecoration(
                      hintText: 'Dán link video TikTok...',
                      isDense: true,
                      contentPadding: const EdgeInsets.symmetric(
                        horizontal: 12,
                        vertical: 10,
                      ),
                      border: OutlineInputBorder(
                        borderRadius: BorderRadius.circular(12),
                      ),
                      suffixIcon: _urlController.text.isNotEmpty
                          ? IconButton(
                              icon: const Icon(Icons.clear, size: 18),
                              onPressed: () {
                                setState(() => _urlController.clear());
                              },
                            )
                          : null,
                    ),
                    onChanged: (_) => setState(() {}),
                    onSubmitted: widget.onSubmitUrl,
                  ),
                ),
                const SizedBox(width: 8),
                FilledButton.icon(
                  onPressed: widget.isBusy
                      ? null
                      : () {
                          if (_urlController.text.trim().isNotEmpty) {
                            widget.onSubmitUrl(_urlController.text);
                          } else {
                            _pasteAndRun();
                          }
                        },
                  icon: const Icon(Icons.content_paste_go, size: 18),
                  label: Text(
                    _urlController.text.trim().isNotEmpty ? 'Tải' : 'Dán',
                  ),
                ),
              ],
            ),
            const SizedBox(height: 8),
            Row(
              children: [
                Expanded(
                  child: Text(
                    fileName,
                    maxLines: 1,
                    overflow: TextOverflow.ellipsis,
                    style: const TextStyle(
                      fontSize: 13,
                      fontWeight: FontWeight.w500,
                    ),
                  ),
                ),
                const SizedBox(width: 12),
                FilledButton.tonalIcon(
                  onPressed: widget.isBusy ? null : widget.onPickVideo,
                  icon: const Icon(Icons.video_library_outlined, size: 18),
                  label: const Text('Thư viện'),
                ),
              ],
            ),
            if (hasValidDuration)
              ExtractionSettingsSection(
                videoDurationSec: widget.videoDurationSec,
                startSec: widget.startSec,
                endSec: widget.endSec,
                intervalSec: widget.intervalSec,
                isBusy: widget.isBusy,
                onTimeRangeChanged: widget.onTimeRangeChanged,
                onIntervalChanged: widget.onIntervalChanged,
              ),
            const SizedBox(height: 6),
            FilledButton.icon(
              onPressed: (widget.videoFile == null || widget.isBusy)
                  ? null
                  : () {
                      setState(() => _isExpanded = false);
                      widget.onExtract();
                    },
              icon: const Icon(Icons.auto_awesome_motion),
              label: Text(
                hasValidDuration
                    ? 'Tách ảnh (~$estimatedCount ảnh)'
                    : 'Tách ảnh lại',
              ),
            ),
          ],
        ],
      ),
    );
  }
}
