import 'package:material_ui/material_ui.dart';

class ExtractionSettingsSection extends StatefulWidget {
  final bool hasVideo;
  final double videoDurationSec;
  final double startSec;
  final double endSec;
  final double intervalSec;
  final bool isBusy;
  final void Function(double start, double end) onTimeRangeChanged;
  final ValueChanged<double> onIntervalChanged;

  const ExtractionSettingsSection({
    super.key,
    required this.hasVideo,
    required this.videoDurationSec,
    required this.startSec,
    required this.endSec,
    required this.intervalSec,
    required this.isBusy,
    required this.onTimeRangeChanged,
    required this.onIntervalChanged,
  });

  @override
  State<ExtractionSettingsSection> createState() =>
      _ExtractionSettingsSectionState();
}

class _ExtractionSettingsSectionState extends State<ExtractionSettingsSection> {
  static const List<double> _standardPresets = [0.1, 0.2, 0.5, 1.0, 2.0];
  static const List<(double, String)> _ultraFinePresets = [
    (0.03, '0.03s (30fps)'),
    (0.05, '0.05s (20fps)'),
  ];

  bool _showUltraFine = false;

  @override
  void initState() {
    super.initState();
    if (widget.intervalSec < 0.1) {
      _showUltraFine = true;
    }
  }

  String _formatTime(double seconds) {
    final mins = (seconds ~/ 60).toString().padLeft(2, '0');
    final secs = (seconds % 60).toStringAsFixed(2).padLeft(5, '0');
    return '$mins:$secs';
  }

  @override
  Widget build(BuildContext context) {
    final isUltraFineActive = _showUltraFine || widget.intervalSec < 0.1;
    final canSlideRange = widget.hasVideo && widget.videoDurationSec > 0;

    return Column(
      crossAxisAlignment: CrossAxisAlignment.stretch,
      children: [
        const Divider(height: 16),
        Row(
          mainAxisAlignment: MainAxisAlignment.spaceBetween,
          children: [
            const Text('Khoảng thời gian cắt:', style: TextStyle(fontSize: 13)),
            Text(
              canSlideRange
                  ? '${_formatTime(widget.startSec)} - ${_formatTime(widget.endSec)}'
                  : '--:--.-- - --:--.--',
              style: const TextStyle(fontWeight: FontWeight.bold, fontSize: 13),
            ),
          ],
        ),
        SizedBox(
          height: 36,
          child: RangeSlider(
            values: canSlideRange
                ? RangeValues(
                    widget.startSec.clamp(0.0, widget.videoDurationSec),
                    widget.endSec.clamp(0.0, widget.videoDurationSec),
                  )
                : const RangeValues(0.0, 1.0),
            min: 0.0,
            max: canSlideRange ? widget.videoDurationSec : 1.0,
            onChanged: (!canSlideRange || widget.isBusy)
                ? null
                : (values) {
                    if (values.end - values.start >= 0.05) {
                      widget.onTimeRangeChanged(values.start, values.end);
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
              '${widget.intervalSec.toStringAsFixed(2)} giây / ảnh',
              style: const TextStyle(fontWeight: FontWeight.bold, fontSize: 13),
            ),
          ],
        ),
        const SizedBox(height: 6),
        SingleChildScrollView(
          scrollDirection: Axis.horizontal,
          child: Row(
            children: [
              FilterChip(
                avatar: const Icon(Icons.bolt, size: 15),
                label: const Text('Siêu mịn'),
                visualDensity: VisualDensity.compact,
                selected: isUltraFineActive,
                onSelected: widget.isBusy
                    ? null
                    : (selected) {
                        setState(() => _showUltraFine = selected);
                        if (!selected && widget.intervalSec < 0.1) {
                          widget.onIntervalChanged(0.1);
                        }
                      },
              ),
              const SizedBox(width: 6),
              if (isUltraFineActive)
                ..._ultraFinePresets.map((item) {
                  final (presetVal, labelText) = item;
                  final isSelected =
                      (widget.intervalSec - presetVal).abs() < 0.005;
                  return Padding(
                    padding: const EdgeInsets.only(right: 6),
                    child: ChoiceChip(
                      label: Text(labelText),
                      visualDensity: VisualDensity.compact,
                      selected: isSelected,
                      onSelected: widget.isBusy
                          ? null
                          : (_) => widget.onIntervalChanged(presetVal),
                    ),
                  );
                }),
              ..._standardPresets.map((preset) {
                final isSelected = (widget.intervalSec - preset).abs() < 0.005;
                return Padding(
                  padding: const EdgeInsets.only(right: 6),
                  child: ChoiceChip(
                    label: Text('${preset}s'),
                    visualDensity: VisualDensity.compact,
                    selected: isSelected,
                    onSelected: widget.isBusy
                        ? null
                        : (_) => widget.onIntervalChanged(preset),
                  ),
                );
              }),
            ],
          ),
        ),
        if (!isUltraFineActive)
          SizedBox(
            height: 36,
            child: Slider(
              value: widget.intervalSec.clamp(0.1, 5.0),
              min: 0.1,
              max: 5.0,
              divisions: 49,
              onChanged: widget.isBusy
                  ? null
                  : (val) {
                      final rounded = (val * 10).round() / 10.0;
                      widget.onIntervalChanged(rounded);
                    },
            ),
          ),
      ],
    );
  }
}
