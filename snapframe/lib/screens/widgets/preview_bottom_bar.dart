import 'package:material_ui/material_ui.dart';

class PreviewBottomBar extends StatelessWidget {
  final bool isSelected;
  final VoidCallback onCopy;
  final VoidCallback onShare;
  final VoidCallback onToggleSelect;

  const PreviewBottomBar({
    super.key,
    required this.isSelected,
    required this.onCopy,
    required this.onShare,
    required this.onToggleSelect,
  });

  @override
  Widget build(BuildContext context) {
    final darkGreen = Colors.green.shade800;

    return SafeArea(
      child: Container(
        color: Colors.black87,
        padding: const EdgeInsets.symmetric(horizontal: 12, vertical: 10),
        child: Row(
          children: [
            Expanded(
              child: OutlinedButton.icon(
                style: OutlinedButton.styleFrom(
                  foregroundColor: Colors.white,
                  side: const BorderSide(color: Colors.white38),
                  padding: const EdgeInsets.symmetric(vertical: 12),
                ),
                onPressed: onCopy,
                icon: const Icon(Icons.copy_rounded, size: 18),
                label: const Text('Copy'),
              ),
            ),
            const SizedBox(width: 8),
            Expanded(
              child: OutlinedButton.icon(
                style: OutlinedButton.styleFrom(
                  foregroundColor: Colors.white,
                  side: const BorderSide(color: Colors.white38),
                  padding: const EdgeInsets.symmetric(vertical: 12),
                ),
                onPressed: onShare,
                icon: const Icon(Icons.share_rounded, size: 18),
                label: const Text('Chia sẻ'),
              ),
            ),
            const SizedBox(width: 8),
            Expanded(
              flex: 1,
              child: FilledButton.icon(
                style: FilledButton.styleFrom(
                  backgroundColor: isSelected
                      ? Colors.grey.shade800
                      : darkGreen,
                  foregroundColor: Colors.white,
                  padding: const EdgeInsets.symmetric(vertical: 12),
                ),
                onPressed: onToggleSelect,
                icon: Icon(isSelected ? Icons.close : Icons.check, size: 18),
                label: Text(isSelected ? 'Bỏ chọn' : 'Chọn'),
              ),
            ),
          ],
        ),
      ),
    );
  }
}
