import 'dart:io';

import 'package:material_ui/material_ui.dart';
import 'package:flutter_bloc/flutter_bloc.dart';

import '../cubit/frame_extractor_cubit.dart';
import '../cubit/frame_extractor_state.dart';
import '../services/image_action_service.dart';
import 'widgets/preview_bottom_bar.dart';

class FramePreviewScreen extends StatefulWidget {
  final int initialIndex;

  const FramePreviewScreen({super.key, required this.initialIndex});

  @override
  State<FramePreviewScreen> createState() => _FramePreviewScreenState();
}

class _FramePreviewScreenState extends State<FramePreviewScreen> {
  late final PageController _pageController;
  final ImageActionService _imageActionService = ImageActionService();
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

  Future<void> _handleCopy(String filePath) async {
    try {
      await _imageActionService.copyImageToClipboard(filePath);
      if (!mounted) return;
      ScaffoldMessenger.of(context).showSnackBar(
        const SnackBar(
          content: Text(
            'Đã copy ảnh! Bạn có thể dán thẳng vào khung bình luận.',
          ),
          duration: Duration(seconds: 2),
        ),
      );
    } catch (e) {
      if (!mounted) return;
      ScaffoldMessenger.of(context).showSnackBar(
        SnackBar(
          content: Text(e.toString().replaceFirst('Exception: ', '')),
          backgroundColor: Colors.redAccent,
        ),
      );
    }
  }

  Future<void> _handleShare(String filePath) async {
    try {
      final box = context.findRenderObject() as RenderBox?;
      final origin = box != null
          ? box.localToGlobal(Offset.zero) & box.size
          : null;
      await _imageActionService.shareImage(
        filePath,
        sharePositionOrigin: origin,
      );
    } catch (e) {
      if (!mounted) return;
      ScaffoldMessenger.of(context).showSnackBar(
        SnackBar(
          content: Text(e.toString().replaceFirst('Exception: ', '')),
          backgroundColor: Colors.redAccent,
        ),
      );
    }
  }

  @override
  Widget build(BuildContext context) {
    final cubit = context.read<FrameExtractorCubit>();
    final darkGreen = Colors.green.shade800;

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
              IconButton(
                icon: Container(
                  decoration: BoxDecoration(
                    color: currentFrame.isSelected
                        ? Colors.white
                        : Colors.transparent,
                    shape: BoxShape.circle,
                  ),
                  child: Icon(
                    currentFrame.isSelected
                        ? Icons.check_circle
                        : Icons.radio_button_unchecked,
                    color: currentFrame.isSelected ? darkGreen : Colors.white70,
                    size: 28,
                  ),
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
                maxScale: 4.0,
                child: Center(
                  child: Image.file(File(frame.filePath), fit: BoxFit.contain),
                ),
              );
            },
          ),
          bottomNavigationBar: PreviewBottomBar(
            isSelected: currentFrame.isSelected,
            onCopy: () => _handleCopy(currentFrame.filePath),
            onShare: () => _handleShare(currentFrame.filePath),
            onToggleSelect: () => cubit.toggleFrameSelection(_currentIndex),
          ),
        );
      },
    );
  }
}
