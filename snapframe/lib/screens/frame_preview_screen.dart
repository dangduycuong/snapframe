import 'dart:io';

import 'package:material_ui/material_ui.dart';
import 'package:flutter_bloc/flutter_bloc.dart';

import '../cubit/frame_extractor_cubit.dart';
import '../cubit/frame_extractor_state.dart';

class FramePreviewScreen extends StatefulWidget {
  final int initialIndex;

  const FramePreviewScreen({super.key, required this.initialIndex});

  @override
  State<FramePreviewScreen> createState() => _FramePreviewScreenState();
}

class _FramePreviewScreenState extends State<FramePreviewScreen> {
  late final PageController _pageController;
  late int _currentIndex;

  @override
  void initState() {
    super.initState();
    _currentIndex = widget.initialIndex;
    _pageController = PageController(initialPage: widget.initialIndex);
  }

  @override
  void dispose() {
    _pageController.dispose();
    super.dispose();
  }

  @override
  Widget build(BuildContext context) {
    final cubit = context.read<FrameExtractorCubit>();

    return BlocBuilder<FrameExtractorCubit, FrameExtractorState>(
      builder: (context, state) {
        if (state.frames.isEmpty) {
          return const Scaffold(body: SizedBox.shrink());
        }

        final currentFrame = state.frames[_currentIndex];

        return Scaffold(
          backgroundColor: Colors.black,
          appBar: AppBar(
            backgroundColor: Colors.black87,
            foregroundColor: Colors.white,
            title: Text(
              'Ảnh ${_currentIndex + 1}/${state.frames.length} (${currentFrame.timestampSec.toStringAsFixed(1)}s)',
              style: const TextStyle(fontSize: 16),
            ),
            actions: [
              // Nút tick chọn / bỏ chọn trực tiếp ngay khi đang xem to
              IconButton(
                icon: Icon(
                  currentFrame.isSelected
                      ? Icons.check_circle
                      : Icons.radio_button_unchecked,
                  color: currentFrame.isSelected
                      ? Colors.greenAccent
                      : Colors.white70,
                  size: 28,
                ),
                onPressed: () => cubit.toggleFrameSelection(_currentIndex),
              ),
              const SizedBox(width: 8),
            ],
          ),
          body: PageView.builder(
            controller: _pageController,
            itemCount: state.frames.length,
            onPageChanged: (index) {
              setState(() => _currentIndex = index);
            },
            itemBuilder: (context, index) {
              final frame = state.frames[index];
              return InteractiveViewer(
                minScale: 1.0,
                maxScale: 4.0, // Cho phép zoom tối đa 4x để soi độ nét
                child: Center(
                  child: Image.file(File(frame.filePath), fit: BoxFit.contain),
                ),
              );
            },
          ),
          bottomNavigationBar: SafeArea(
            child: Padding(
              padding: const EdgeInsets.symmetric(horizontal: 20, vertical: 12),
              child: FilledButton.icon(
                style: FilledButton.styleFrom(
                  backgroundColor: currentFrame.isSelected
                      ? Colors.grey.shade800
                      : Colors.green.shade700,
                  foregroundColor: Colors.white,
                ),
                onPressed: () => cubit.toggleFrameSelection(_currentIndex),
                icon: Icon(currentFrame.isSelected ? Icons.close : Icons.check),
                label: Text(
                  currentFrame.isSelected
                      ? 'Bỏ chọn tấm này'
                      : 'Chọn giữ lại tấm này',
                ),
              ),
            ),
          ),
        );
      },
    );
  }
}
