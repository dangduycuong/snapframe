import 'dart:io';

import 'package:material_ui/material_ui.dart';
import 'package:flutter/services.dart';

class ControlPanel extends StatefulWidget {
  final File? videoFile;
  final double intervalSec;
  final bool isBusy;
  final VoidCallback onPickVideo;
  final ValueChanged<String> onSubmitUrl;
  final ValueChanged<double> onIntervalChanged;
  final VoidCallback onExtract;

  const ControlPanel({
    super.key,
    required this.videoFile,
    required this.intervalSec,
    required this.isBusy,
    required this.onPickVideo,
    required this.onSubmitUrl,
    required this.onIntervalChanged,
    required this.onExtract,
  });

  @override
  State<ControlPanel> createState() => _ControlPanelState();
}

class _ControlPanelState extends State<ControlPanel> {
  final TextEditingController _urlController = TextEditingController();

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

  @override
  Widget build(BuildContext context) {
    final fileName = widget.videoFile != null
        ? widget.videoFile!.path.split('/').last
        : 'Chưa chọn video nào';

    return Container(
      padding: const EdgeInsets.all(16),
      decoration: BoxDecoration(
        color: Theme.of(context).colorScheme.surfaceContainerHighest
            .withValues(alpha: 0.4),
        borderRadius: BorderRadius.circular(16),
      ),
      child: Column(
        crossAxisAlignment: CrossAxisAlignment.stretch,
        children: [
          // Hàng 1: Dán link TikTok trực tiếp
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
          const SizedBox(height: 10),
          // Hàng 2: Chọn video có sẵn trong máy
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
          const SizedBox(height: 8),
          Row(
            mainAxisAlignment: MainAxisAlignment.spaceBetween,
            children: [
              const Text('Khoảng cách chụp:'),
              Text(
                '${widget.intervalSec.toStringAsFixed(1)} giây / ảnh',
                style: const TextStyle(fontWeight: FontWeight.bold),
              ),
            ],
          ),
          Slider(
            value: widget.intervalSec,
            min: 0.5,
            max: 5.0,
            divisions: 9,
            onChanged: widget.isBusy ? null : widget.onIntervalChanged,
          ),
          FilledButton.icon(
            onPressed: (widget.videoFile == null || widget.isBusy)
                ? null
                : widget.onExtract,
            icon: const Icon(Icons.auto_awesome_motion),
            label: const Text('Tách ảnh lại'),
          ),
        ],
      ),
    );
  }
}
