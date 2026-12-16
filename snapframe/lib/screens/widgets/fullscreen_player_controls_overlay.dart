import 'package:material_ui/material_ui.dart';
import 'package:video_player/video_player.dart';

import 'fullscreen_top_actions_bar.dart';

class FullscreenPlayerControlsOverlay extends StatelessWidget {
  final VideoPlayerController controller;
  final bool isLandscapeLocked;
  final VoidCallback onExitFullscreen;
  final VoidCallback onLockControls;
  final VoidCallback onToggleLoop;
  final VoidCallback onToggleOrientation;
  final VoidCallback onTogglePlay;
  final ValueChanged<int> onSeekRelative;
  final ValueChanged<double> onSeekToSec;
  final ValueChanged<double> onChangeSpeed;

  const FullscreenPlayerControlsOverlay({
    super.key,
    required this.controller,
    required this.isLandscapeLocked,
    required this.onExitFullscreen,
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

  @override
  Widget build(BuildContext context) {
    final position = controller.value.position;
    final duration = controller.value.duration;
    final currentSec = position.inMilliseconds / 1000.0;
    final durationSec = duration.inMilliseconds / 1000.0;
    final isPlaying = controller.value.isPlaying;

    return Container(
      decoration: const BoxDecoration(
        gradient: LinearGradient(
          begin: Alignment.topCenter,
          end: Alignment.bottomCenter,
          colors: [
            Colors.black54,
            Colors.transparent,
            Colors.transparent,
            Colors.black87,
          ],
          stops: [0.0, 0.18, 0.78, 1.0],
        ),
      ),
      child: SafeArea(
        child: Column(
          mainAxisAlignment: MainAxisAlignment.spaceBetween,
          children: [
            FullscreenTopActionsBar(
              currentSpeed: controller.value.playbackSpeed,
              isLooping: controller.value.isLooping,
              isLandscapeLocked: isLandscapeLocked,
              onChangeSpeed: onChangeSpeed,
              onLockControls: onLockControls,
              onToggleLoop: onToggleLoop,
              onToggleOrientation: onToggleOrientation,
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
                    color: Colors.black.withValues(alpha: 0.45),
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
              padding: const EdgeInsets.fromLTRB(16, 0, 8, 8),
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
                  const SizedBox(width: 4),
                  IconButton(
                    visualDensity: VisualDensity.compact,
                    tooltip: 'Thu nhỏ màn hình',
                    icon: const Icon(
                      Icons.fullscreen_exit,
                      color: Colors.white,
                      size: 24,
                    ),
                    onPressed: onExitFullscreen,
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
