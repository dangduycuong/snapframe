import 'package:material_ui/material_ui.dart';

class ExtractionSettingsSection extends StatelessWidget {
  final double videoDurationSec;
  final double startSec;
  final double endSec;
  final double intervalSec;
  final bool isBusy;
  final void Function(double start, double end) onTimeRangeChanged;
  final ValueChanged<double> onIntervalChanged;

  static const List<double> _intervalPresets = [0.1, 0.2, 0.5, 1.0, 2.0];

  const ExtractionSettingsSection({
    super.key,
    required this.videoDurationSec,
    required this.startSec,
    required this.endSec,
    required this.intervalSec,
    required this.isBusy,
    required this.onTimeRangeChanged,
    required this.onIntervalChanged,
  });

  String _formatTime(double seconds) {
    final mins = (seconds ~/ 60).toString().padLeft(2, '0');
    final secs = (seconds % 60).toStringAsFixed(1).padLeft(4, '0');
    return '$mins:$secs';
  }

  @override
  Widget build(BuildContext context) {
    return Column(
      crossAxisAlignment: CrossAxisAlignment.stretch,
      children: [
        const Divider(height: 16),
        Row(
          mainAxisAlignment: MainAxisAlignment.spaceBetween,
          children: [
            const Text('Khoảng thời gian cắt:', style: TextStyle(fontSize: 13)),
            Text(
              '${_formatTime(startSec)} - ${_formatTime(endSec)}',
              style: const TextStyle(fontWeight: FontWeight.bold, fontSize: 13),
            ),
          ],
        ),
        SizedBox(
          height: 36,
          child: RangeSlider(
            values: RangeValues(
              startSec.clamp(0.0, videoDurationSec),
              endSec.clamp(0.0, videoDurationSec),
            ),
            min: 0.0,
            max: videoDurationSec,
            onChanged: isBusy
                ? null
                : (values) {
                    if (values.end - values.start >= 0.1) {
                      onTimeRangeChanged(values.start, values.end);
                    }
                  },
          ),
        ),
        const SizedBox(height: 4),
        Row(
          mainAxisAlignment: MainAxisAlignment.spaceBetween,
          children: [
            const Text('Khoảng cách chụp:', style: TextStyle(fontSize: 13)),
            Text(
              '${intervalSec.toStringAsFixed(1)} giây / ảnh',
              style: const TextStyle(fontWeight: FontWeight.bold, fontSize: 13),
            ),
          ],
        ),
        const SizedBox(height: 6),
        SingleChildScrollView(
          scrollDirection: Axis.horizontal,
          child: Row(
            children: _intervalPresets.map((preset) {
              final isSelected = (intervalSec - preset).abs() < 0.01;
              return Padding(
                padding: const EdgeInsets.only(right: 6),
                child: ChoiceChip(
                  label: Text('${preset}s'),
                  visualDensity: VisualDensity.compact,
                  selected: isSelected,
                  onSelected: isBusy ? null : (_) => onIntervalChanged(preset),
                ),
              );
            }).toList(),
          ),
        ),
        SizedBox(
          height: 36,
          child: Slider(
            value: intervalSec.clamp(0.1, 5.0),
            min: 0.1,
            max: 5.0,
            divisions: 49,
            onChanged: isBusy
                ? null
                : (val) {
                    final rounded = (val * 10).round() / 10.0;
                    onIntervalChanged(rounded);
                  },
          ),
        ),
      ],
    );
  }
}
