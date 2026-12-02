import 'dart:io';

import 'package:material_ui/material_ui.dart';

class ControlPanel extends StatelessWidget {
  final File? videoFile;
  final double intervalSec;
  final bool isBusy;
  final VoidCallback onPickVideo;
  final ValueChanged<double> onIntervalChanged;
  final VoidCallback onExtract;

  const ControlPanel({
    super.key,
    required this.videoFile,
    required this.intervalSec,
    required this.isBusy,
    required this.onPickVideo,
    required this.onIntervalChanged,
    required this.onExtract,
  });

  @override
  Widget build(BuildContext context) {
    final fileName = videoFile != null
        ? videoFile!.path.split('/').last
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
          Row(
            children: [
              Expanded(
                child: Text(
                  fileName,
                  maxLines: 1,
                  overflow: TextOverflow.ellipsis,
                  style: const TextStyle(fontWeight: FontWeight.w500),
                ),
              ),
              const SizedBox(width: 12),
              FilledButton.tonalIcon(
                onPressed: isBusy ? null : onPickVideo,
                icon: const Icon(Icons.video_library_outlined, size: 18),
                label: const Text('Chọn Video'),
              ),
            ],
          ),
          const SizedBox(height: 12),
          Row(
            mainAxisAlignment: MainAxisAlignment.spaceBetween,
            children: [
              const Text('Khoảng cách chụp:'),
              Text(
                '${intervalSec.toStringAsFixed(1)} giây / ảnh',
                style: const TextStyle(fontWeight: FontWeight.bold),
              ),
            ],
          ),
          Slider(
            value: intervalSec,
            min: 0.5,
            max: 5.0,
            divisions: 9,
            onChanged: isBusy ? null : onIntervalChanged,
          ),
          FilledButton.icon(
            onPressed: (videoFile == null || isBusy) ? null : onExtract,
            icon: const Icon(Icons.auto_awesome_motion),
            label: const Text('Tách ảnh ngay'),
          ),
        ],
      ),
    );
  }
}
