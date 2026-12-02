import 'dart:io';

import 'package:material_ui/material_ui.dart';

import '../../models/extracted_frame.dart';

class FrameGridView extends StatelessWidget {
  final List<ExtractedFrame> frames;
  final ValueChanged<int> onToggleSelect;

  const FrameGridView({
    super.key,
    required this.frames,
    required this.onToggleSelect,
  });

  @override
  Widget build(BuildContext context) {
    if (frames.isEmpty) {
      return const Center(
        child: Text(
          'Chọn video và bấm "Tách ảnh ngay"\nđể xem trước các khung hình tại đây.',
          textAlign: TextAlign.center,
          style: TextStyle(color: Colors.grey),
        ),
      );
    }

    return GridView.builder(
      padding: const EdgeInsets.only(bottom: 88),
      gridDelegate: const SliverGridDelegateWithFixedCrossAxisCount(
        crossAxisCount: 3,
        crossAxisSpacing: 8,
        mainAxisSpacing: 8,
        childAspectRatio: 9 / 16,
      ),
      itemCount: frames.length,
      itemBuilder: (context, index) {
        final frame = frames[index];
        return GestureDetector(
          onTap: () => onToggleSelect(index),
          child: Stack(
            fit: StackFit.expand,
            children: [
              ClipRRect(
                borderRadius: BorderRadius.circular(10),
                child: Image.file(
                  File(frame.filePath),
                  fit: BoxFit.cover,
                  opacity: AlwaysStoppedAnimation(
                    frame.isSelected ? 1.0 : 0.35,
                  ),
                ),
              ),
              Positioned(
                top: 6,
                right: 6,
                child: Icon(
                  frame.isSelected
                      ? Icons.check_circle
                      : Icons.radio_button_unchecked,
                  color: frame.isSelected ? Colors.greenAccent : Colors.white70,
                  size: 22,
                ),
              ),
              Positioned(
                bottom: 4,
                left: 6,
                child: Container(
                  padding: const EdgeInsets.symmetric(
                    horizontal: 5,
                    vertical: 2,
                  ),
                  decoration: BoxDecoration(
                    color: Colors.black54,
                    borderRadius: BorderRadius.circular(4),
                  ),
                  child: Text(
                    '${frame.timestampSec.toStringAsFixed(1)}s',
                    style: const TextStyle(color: Colors.white, fontSize: 10),
                  ),
                ),
              ),
            ],
          ),
        );
      },
    );
  }
}
