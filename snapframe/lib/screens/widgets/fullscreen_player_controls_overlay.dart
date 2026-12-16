import 'package:material_ui/material_ui.dart';
import 'package:video_player/video_player.dart';

class FullscreenPlayerControlsOverlay extends StatelessWidget {
  final VideoPlayerController controller;
  final bool isLandscapeLocked;
  final VoidCallback onBack;
  final VoidCallback onLockControls;
  final VoidCallback onToggleLoop;
  final VoidCallback onToggleOrientation;
  final VoidCallback onTogglePlay;
  final ValueChanged<int> onSeekRelative;
  final ValueChanged<double> onSeekToSec;
  final ValueChanged<double> onChangeSpeed;

  static const List<double> _speedOptions = [0.5, 1.0, 1.25, 1.5, 2.0];

  const FullscreenPlayerControlsOverlay({
    super.key,
    required this.controller,
    required this.isLandscapeLocked,
    required this.onBack,
    required this.onLockControls,
    required this.onToggleLoop,
    required this.onToggleOrientation,
    required this.onTogglePlay,
    required this.onSeekRelative,
    required this.onSeekToSec,
    required this.onChangeSpeed,
  });

  String _formatDuration(Duration duration) {
    final totalSecs = duration.inSeconds;
    final mins = (totalSecs ~/ 60).toString().padLeft(2, '0');
    final secs = (totalSecs % 60).toString().padLeft(2, '0');
    return '$mins:$secs';
  }

  String _formatSpeed(double speed) {
    if (speed == speed.roundToDouble()) {
      return '${speed.toInt()}x';
    }
    return '${speed}x';
  }

  @override
  Widget build(BuildContext context) {
    final position = controller.value.position;
    final duration = controller.value.duration;
    final currentSec = position.inMilliseconds / 1000.0;
    final durationSec = duration.inMilliseconds / 1000.0;
    final isPlaying = controller.value.isPlaying;
    final isLooping = controller.value.isLooping;
    final currentSpeed = controller.value.playbackSpeed;

    return Container(
      decoration: const BoxDecoration(
        gradient: LinearGradient(
          begin: Alignment.topCenter,
          end: Alignment.bottomCenter,
          colors: [
            Colors.black87,
            Colors.transparent,
            Colors.transparent,
            Colors.black87,
          ],
          stops: [0.0, 0.22, 0.72, 1.0],
        ),
      ),
      child: SafeArea(
        child: Column(
          mainAxisAlignment: MainAxisAlignment.spaceBetween,
          children: [
            Padding(
              padding: const EdgeInsets.symmetric(horizontal: 8, vertical: 4),
              child: Row(
                children: [
                  IconButton(
                    tooltip: 'Thoát toàn màn hình',
                    icon: const Icon(Icons.arrow_back, color: Colors.white),
                    onPressed: onBack,
                  ),
                  const Expanded(
                    child: Text(
                      'Chế độ toàn màn hình',
                      maxLines: 1,
                      overflow: TextOverflow.ellipsis,
                      style: TextStyle(
                        color: Colors.white,
                        fontSize: 15,
                        fontWeight: FontWeight.w600,
                      ),
                    ),
                  ),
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
                                color: isSelected
                                    ? Theme.of(context).colorScheme.primary
                                    : Colors.white,
                                fontWeight: isSelected
                                    ? FontWeight.bold
                                    : FontWeight.normal,
                              ),
                            ),
                            if (isSelected)
                              Icon(
                                Icons.check,
                                size: 18,
                                color: Theme.of(context).colorScheme.primary,
                              ),
                          ],
                        ),
                      );
                    }).toList(),
                    child: Container(
                      padding: const EdgeInsets.symmetric(
                        horizontal: 8,
                        vertical: 4,
                      ),
                      decoration: BoxDecoration(
                        border: Border.all(
                          color: currentSpeed != 1.0
                              ? Theme.of(context).colorScheme.primary
                              : Colors.white54,
                        ),
                        borderRadius: BorderRadius.circular(8),
                      ),
                      child: Text(
                        _formatSpeed(currentSpeed),
                        style: TextStyle(
                          color: currentSpeed != 1.0
                              ? Theme.of(context).colorScheme.primary
                              : Colors.white,
                          fontSize: 12,
                          fontWeight: FontWeight.bold,
                        ),
                      ),
                    ),
                  ),
                  IconButton(
                    tooltip: 'Khóa cảm ứng',
                    icon: const Icon(Icons.lock_open, color: Colors.white),
                    onPressed: onLockControls,
                  ),
                  IconButton(
                    tooltip: isLooping ? 'Đang bật lặp lại' : 'Tắt lặp lại',
                    icon: Icon(
                      isLooping ? Icons.repeat_one_on_outlined : Icons.repeat,
                      color: isLooping
                          ? Theme.of(context).colorScheme.primary
                          : Colors.white70,
                    ),
                    onPressed: onToggleLoop,
                  ),
                  IconButton(
                    tooltip: isLandscapeLocked ? 'Xoay dọc' : 'Xoay ngang',
                    icon: Icon(
                      isLandscapeLocked
                          ? Icons.screen_lock_portrait
                          : Icons.screen_rotation,
                      color: Colors.white,
                    ),
                    onPressed: onToggleOrientation,
                  ),
                ],
              ),
            ),
            Row(
              mainAxisAlignment: MainAxisAlignment.center,
              children: [
                IconButton(
                  iconSize: 34,
                  tooltip: 'Lùi 5 giây',
                  icon: const Icon(Icons.replay_5, color: Colors.white),
                  onPressed: () => onSeekRelative(-5),
                ),
                const SizedBox(width: 28),
                Container(
                  decoration: BoxDecoration(
                    color: Colors.white.withValues(alpha: 0.2),
                    shape: BoxShape.circle,
                  ),
                  child: IconButton(
                    iconSize: 46,
                    icon: Icon(
                      isPlaying ? Icons.pause : Icons.play_arrow,
                      color: Colors.white,
                    ),
                    onPressed: onTogglePlay,
                  ),
                ),
                const SizedBox(width: 28),
                IconButton(
                  iconSize: 34,
                  tooltip: 'Tiến 5 giây',
                  icon: const Icon(Icons.forward_5, color: Colors.white),
                  onPressed: () => onSeekRelative(5),
                ),
              ],
            ),
            Padding(
              padding: const EdgeInsets.fromLTRB(16, 0, 16, 12),
              child: Row(
                children: [
                  Text(
                    _formatDuration(position),
                    style: const TextStyle(
                      color: Colors.white,
                      fontSize: 12,
                      fontFeatures: [FontFeature.tabularFigures()],
                    ),
                  ),
                  Expanded(
                    child: SliderTheme(
                      data: SliderTheme.of(context).copyWith(
                        activeTrackColor: Theme.of(context).colorScheme.primary,
                        inactiveTrackColor: Colors.white30,
                        thumbColor: Colors.white,
                        thumbShape: const RoundSliderThumbShape(
                          enabledThumbRadius: 7,
                        ),
                        trackHeight: 3,
                      ),
                      child: Slider(
                        value: currentSec.clamp(0.0, durationSec),
                        min: 0.0,
                        max: durationSec > 0 ? durationSec : 1.0,
                        onChanged: onSeekToSec,
                      ),
                    ),
                  ),
                  Text(
                    _formatDuration(duration),
                    style: const TextStyle(
                      color: Colors.white70,
                      fontSize: 12,
                      fontFeatures: [FontFeature.tabularFigures()],
                    ),
                  ),
                ],
              ),
            ),
          ],
        ),
      ),
    );
  }
}
