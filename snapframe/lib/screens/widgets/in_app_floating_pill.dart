import 'package:material_ui/material_ui.dart';

class InAppFloatingPill extends StatelessWidget {
  final bool isRecording;
  final bool isPaused;
  final int elapsedSec;
  final int sniffedCount;
  final VoidCallback onTogglePause;
  final VoidCallback onStopRecord;
  final VoidCallback onOpenSniffed;

  const InAppFloatingPill({
    super.key,
    required this.isRecording,
    required this.isPaused,
    required this.elapsedSec,
    required this.sniffedCount,
    required this.onTogglePause,
    required this.onStopRecord,
    required this.onOpenSniffed,
  });

  @override
  Widget build(BuildContext context) {
    final m = (elapsedSec ~/ 60).toString().padLeft(2, '0');
    final s = (elapsedSec % 60).toString().padLeft(2, '0');
    final hasVideos = sniffedCount > 0;
    return Material(
      color: Colors.transparent,
      child: Container(
        padding: const EdgeInsets.all(4),
        decoration: BoxDecoration(
          color: Colors.black.withValues(alpha: 0.84),
          borderRadius: BorderRadius.circular(22),
          border: Border.all(color: Colors.white24),
        ),
        child: Row(
          mainAxisSize: MainAxisSize.min,
          children: [
            if (isRecording) ...[
              _pillBtn(
                onTap: onTogglePause,
                color: isPaused ? Colors.orange.shade700 : Colors.white12,
                minWidth: 82,
                child: Text('${isPaused ? '▶' : '⏸'} $m:$s', style: const TextStyle(color: Colors.white, fontSize: 12.5, fontWeight: FontWeight.w600, fontFeatures: [FontFeature.tabularFigures()])),
              ),
              const SizedBox(width: 5),
              _pillBtn(
                onTap: onStopRecord,
                color: Colors.red.shade600,
                minWidth: 82,
                child: const Text('■ Xong', style: TextStyle(color: Colors.white, fontSize: 12.5, fontWeight: FontWeight.bold)),
              ),
              const SizedBox(width: 5),
            ],
            _pillBtn(
              onTap: onOpenSniffed,
              color: hasVideos ? Theme.of(context).colorScheme.primary : Colors.white12,
              minWidth: 76,
              child: Row(
                mainAxisSize: MainAxisSize.min,
                children: [
                  const Icon(Icons.download_for_offline, size: 15, color: Colors.white),
                  const SizedBox(width: 4),
                  Text(hasVideos ? 'Bắt ($sniffedCount)' : 'Bắt video', style: const TextStyle(color: Colors.white, fontSize: 12.5, fontWeight: FontWeight.w600)),
                ],
              ),
            ),
          ],
        ),
      ),
    );
  }

  Widget _pillBtn({required VoidCallback onTap, required Color color, required double minWidth, required Widget child}) {
    return InkWell(
      onTap: onTap,
      borderRadius: BorderRadius.circular(18),
      child: Container(
        height: 32,
        constraints: BoxConstraints(minWidth: minWidth),
        padding: const EdgeInsets.symmetric(horizontal: 10),
        alignment: Alignment.center,
        decoration: BoxDecoration(color: color, borderRadius: BorderRadius.circular(18)),
        child: child,
      ),
    );
  }
}
