import 'package:material_ui/material_ui.dart';

class VideoRecordButton extends StatelessWidget {
  final bool isRecording;
  final bool isProcessing;
  final int elapsedSec;
  final VoidCallback? onToggleRecord;

  const VideoRecordButton({
    super.key,
    required this.isRecording,
    required this.isProcessing,
    required this.elapsedSec,
    required this.onToggleRecord,
  });

  String get _timeText {
    final m = (elapsedSec ~/ 60).toString().padLeft(2, '0');
    final s = (elapsedSec % 60).toString().padLeft(2, '0');
    return '$m:$s';
  }

  @override
  Widget build(BuildContext context) {
    final locked = isRecording || isProcessing || onToggleRecord == null;
    return FilledButton.tonalIcon(
      onPressed: locked ? null : onToggleRecord,
      style: FilledButton.styleFrom(
        padding: const EdgeInsets.symmetric(horizontal: 10, vertical: 8),
        visualDensity: VisualDensity.compact,
      ),
      icon: isProcessing
          ? const SizedBox(width: 15, height: 15, child: CircularProgressIndicator(strokeWidth: 2))
          : Icon(
              isRecording ? Icons.radio_button_checked : Icons.fiber_manual_record,
              size: 17,
              color: isRecording ? Colors.red : null,
            ),
      label: Text(
        isProcessing ? 'Đang xử lý...' : (isRecording ? 'Đang quay ($_timeText)' : 'Quay video'),
        style: const TextStyle(fontSize: 12.5),
      ),
    );
  }
}
