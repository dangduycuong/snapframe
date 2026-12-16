import 'dart:io';

import 'package:material_ui/material_ui.dart';
import 'package:flutter/services.dart';

class VideoSourceBar extends StatefulWidget {
  final File? videoFile;
  final String videoQualityInfo;
  final bool hasValidDuration;
  final bool isBusy;
  final bool showPreviewPlayer;
  final VoidCallback onPickVideo;
  final ValueChanged<String> onSubmitUrl;
  final VoidCallback onTogglePreview;
  final VoidCallback onSaveVideo;

  const VideoSourceBar({
    super.key,
    required this.videoFile,
    required this.videoQualityInfo,
    required this.hasValidDuration,
    required this.isBusy,
    required this.showPreviewPlayer,
    required this.onPickVideo,
    required this.onSubmitUrl,
    required this.onTogglePreview,
    required this.onSaveVideo,
  });

  @override
  State<VideoSourceBar> createState() => _VideoSourceBarState();
}

class _VideoSourceBarState extends State<VideoSourceBar> {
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

    return Column(
      crossAxisAlignment: CrossAxisAlignment.stretch,
      children: [
        Row(
          children: [
            Expanded(
              child: TextField(
                controller: _urlController,
                enabled: !widget.isBusy,
                decoration: InputDecoration(
                  hintText: 'Dán link TikTok, Douyin, FB, IG, YouTube...',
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
            if (widget.hasValidDuration) ...[
              const SizedBox(width: 6),
              IconButton.filledTonal(
                tooltip: 'Lưu video vào thư viện',
                onPressed: widget.isBusy ? null : widget.onSaveVideo,
                icon: const Icon(Icons.download_outlined, size: 20),
              ),
              const SizedBox(width: 4),
              IconButton.filledTonal(
                tooltip: widget.showPreviewPlayer
                    ? 'Ẩn trình phát'
                    : 'Xem trước video',
                onPressed: widget.onTogglePreview,
                icon: Icon(
                  widget.showPreviewPlayer
                      ? Icons.videocam_off_outlined
                      : Icons.play_circle_outline,
                  size: 20,
                ),
              ),
            ],
            const SizedBox(width: 6),
            FilledButton.tonalIcon(
              onPressed: widget.isBusy ? null : widget.onPickVideo,
              icon: const Icon(Icons.video_library_outlined, size: 18),
              label: const Text('Thư viện'),
            ),
          ],
        ),
        if (widget.videoQualityInfo.isNotEmpty) ...[
          const SizedBox(height: 6),
          Container(
            padding: const EdgeInsets.symmetric(horizontal: 10, vertical: 5),
            decoration: BoxDecoration(
              color: Theme.of(context).colorScheme.primaryContainer
                  .withValues(alpha: 0.35),
              borderRadius: BorderRadius.circular(8),
            ),
            child: Row(
              children: [
                Icon(
                  Icons.hd_outlined,
                  size: 15,
                  color: Theme.of(context).colorScheme.primary,
                ),
                const SizedBox(width: 6),
                Expanded(
                  child: Text(
                    'Chất lượng video: ${widget.videoQualityInfo}',
                    maxLines: 1,
                    overflow: TextOverflow.ellipsis,
                    style: TextStyle(
                      fontSize: 12,
                      fontWeight: FontWeight.w500,
                      color: Theme.of(context).colorScheme.primary,
                    ),
                  ),
                ),
              ],
            ),
          ),
        ],
      ],
    );
  }
}
