import 'dart:io';

import 'package:material_ui/material_ui.dart';

import '../../models/extracted_frame.dart';

class FrameGridView extends StatelessWidget {
  final List<ExtractedFrame> frames;
  final ValueChanged<int> onToggleSelect;
  final ValueChanged<int> onOpenPreview;

  const FrameGridView({
    super.key,
    required this.frames,
    required this.onToggleSelect,
    required this.onOpenPreview,
  });

  @override
  Widget build(BuildContext context) {
    if (frames.isEmpty) {
      return const Center(
        child: Text(
          'Dán link TikTok hoặc chọn video\nđể xem trước các khung hình tại đây.',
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
          onTap: () => onOpenPreview(index),
          child: AnimatedContainer(
            duration: const Duration(milliseconds: 150),
            decoration: BoxDecoration(
              borderRadius: BorderRadius.circular(12),
              border: Border.all(
                color: frame.isSelected
                    ? Colors.greenAccent
                    : Colors.transparent,
                width: 2.5, // Viền xanh nổi bật khi được chọn
              ),
            ),
            child: ClipRRect(
              borderRadius: BorderRadius.circular(9.5),
              child: Stack(
                fit: StackFit.expand,
                children: [
                  // Luôn hiển thị sáng rõ 100%, không làm mờ
                  Image.file(File(frame.filePath), fit: BoxFit.cover),
                  // Vùng chạm riêng cho nút tick chọn nhanh
                  Positioned(
                    top: 0,
                    right: 0,
                    child: GestureDetector(
                      behavior: HitTestBehavior.opaque,
                      onTap: () => onToggleSelect(index),
                      child: Padding(
                        padding: const EdgeInsets.all(6),
                        child: Container(
                          decoration: const BoxDecoration(
                            color: Colors.black38,
                            shape: BoxShape.circle,
                          ),
                          child: Icon(
                            frame.isSelected
                                ? Icons.check_circle
                                : Icons.radio_button_unchecked,
                            color: frame.isSelected
                                ? Colors.greenAccent
                                : Colors.white,
                            size: 24,
                          ),
                        ),
                      ),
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
                        style: const TextStyle(
                          color: Colors.white,
                          fontSize: 10,
                        ),
                      ),
                    ),
                  ),
                ],
              ),
            ),
          ),
        );
      },
    );
  }
}
