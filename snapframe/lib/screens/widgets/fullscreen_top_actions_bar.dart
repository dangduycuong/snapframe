import 'package:material_ui/material_ui.dart';

class FullscreenTopActionsBar extends StatelessWidget {
  final double currentSpeed;
  final bool isLooping;
  final bool isLandscapeLocked;
  final ValueChanged<double> onChangeSpeed;
  final VoidCallback onLockControls;
  final VoidCallback onToggleLoop;
  final VoidCallback onToggleOrientation;

  static const List<double> _speedOptions = [0.5, 1.0, 1.25, 1.5, 2.0];

  const FullscreenTopActionsBar({
    super.key,
    required this.currentSpeed,
    required this.isLooping,
    required this.isLandscapeLocked,
    required this.onChangeSpeed,
    required this.onLockControls,
    required this.onToggleLoop,
    required this.onToggleOrientation,
  });

  String _formatSpeed(double speed) {
    if (speed == speed.roundToDouble()) return '${speed.toInt()}x';
    return '${speed}x';
  }

  @override
  Widget build(BuildContext context) {
    final primaryColor = Theme.of(context).colorScheme.primary;
    final isCustomSpeed = currentSpeed != 1.0;

    return Padding(
      padding: const EdgeInsets.fromLTRB(12, 6, 8, 0),
      child: Row(
        mainAxisAlignment: MainAxisAlignment.end,
        children: [
          Container(
            padding: const EdgeInsets.symmetric(horizontal: 6, vertical: 2),
            decoration: BoxDecoration(
              color: Colors.black.withValues(alpha: 0.45),
              borderRadius: BorderRadius.circular(24),
            ),
            child: Row(
              mainAxisSize: MainAxisSize.min,
              children: [
                PopupMenuButton<double>(
                  tooltip: 'Tốc độ phát',
                  initialValue: currentSpeed,
                  onSelected: onChangeSpeed,
                  color: Colors.grey.shade900,
                  itemBuilder: (context) => _speedOptions.map((speed) {
                    final isSelected = (speed - currentSpeed).abs() < 0.01;
                    return PopupMenuItem<double>(
                      value: speed,
                      child: Row(
                        mainAxisAlignment: MainAxisAlignment.spaceBetween,
                        children: [
                          Text(
                            _formatSpeed(speed),
                            style: TextStyle(
                              color: isSelected ? primaryColor : Colors.white,
                              fontWeight: isSelected
                                  ? FontWeight.bold
                                  : FontWeight.normal,
                            ),
                          ),
                          if (isSelected)
                            Icon(Icons.check, size: 18, color: primaryColor),
                        ],
                      ),
                    );
                  }).toList(),
                  child: Container(
                    margin: const EdgeInsets.symmetric(horizontal: 6),
                    padding: const EdgeInsets.symmetric(
                      horizontal: 8,
                      vertical: 4,
                    ),
                    decoration: BoxDecoration(
                      border: Border.all(
                        color: isCustomSpeed ? primaryColor : Colors.white54,
                      ),
                      borderRadius: BorderRadius.circular(8),
                    ),
                    child: Text(
                      _formatSpeed(currentSpeed),
                      style: TextStyle(
                        color: isCustomSpeed ? primaryColor : Colors.white,
                        fontSize: 12,
                        fontWeight: FontWeight.bold,
                      ),
                    ),
                  ),
                ),
                IconButton(
                  visualDensity: VisualDensity.compact,
                  tooltip: 'Khóa cảm ứng',
                  icon: const Icon(
                    Icons.lock_open,
                    color: Colors.white,
                    size: 20,
                  ),
                  onPressed: onLockControls,
                ),
                IconButton(
                  visualDensity: VisualDensity.compact,
                  tooltip: isLooping ? 'Đang bật lặp lại' : 'Tắt lặp lại',
                  icon: Icon(
                    isLooping ? Icons.repeat_one_on_outlined : Icons.repeat,
                    size: 20,
                    color: isLooping ? primaryColor : Colors.white70,
                  ),
                  onPressed: onToggleLoop,
                ),
                IconButton(
                  visualDensity: VisualDensity.compact,
                  tooltip: isLandscapeLocked ? 'Xoay dọc' : 'Xoay ngang',
                  icon: Icon(
                    isLandscapeLocked
                        ? Icons.screen_lock_portrait
                        : Icons.screen_rotation,
                    color: Colors.white,
                    size: 20,
                  ),
                  onPressed: onToggleOrientation,
                ),
              ],
            ),
          ),
        ],
      ),
    );
  }
}
