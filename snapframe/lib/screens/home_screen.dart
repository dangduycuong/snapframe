import 'dart:io';
import 'package:flutter_bloc/flutter_bloc.dart';
import 'package:material_ui/material_ui.dart';

import '../cubit/frame_extractor_cubit.dart';
import '../cubit/frame_extractor_state.dart';
import '../models/sniffed_video_item.dart';
import 'frame_preview_screen.dart';
import 'web_video_sniffer_screen.dart';
import 'widgets/control_panel.dart';
import 'widgets/frame_grid_view.dart';

class HomeScreen extends StatelessWidget {
  const HomeScreen({super.key});

  void _openPreview(BuildContext context, int index) {
    Navigator.of(context).push(
      MaterialPageRoute(
        builder: (_) => FramePreviewScreen(initialIndex: index),
      ),
    );
  }

  Future<void> _openWebSniffer(
    BuildContext context, {
    String? initialUrl,
  }) async {
    final cubit = context.read<FrameExtractorCubit>();
    if (cubit.state.isBusy) return;

    final result = await Navigator.of(context).push<Object?>(
      MaterialPageRoute(
        builder: (_) => WebVideoSnifferScreen(initialUrl: initialUrl),
      ),
    );

    if (!context.mounted || result == null) return;
    if (result is File) {
      await cubit.loadRecordedVideoFile(result);
    } else if (result is SniffedVideoItem) {
      await cubit.loadSniffedVideo(result);
    }
  }

  @override
  Widget build(BuildContext context) {
    final cubit = context.read<FrameExtractorCubit>();

    return BlocConsumer<FrameExtractorCubit, FrameExtractorState>(
      listenWhen: (prev, curr) =>
          (curr.feedbackMessage != null &&
              prev.feedbackMessage != curr.feedbackMessage) ||
          (curr.pendingBrowserFallbackUrl != null &&
              prev.pendingBrowserFallbackUrl !=
                  curr.pendingBrowserFallbackUrl),
      listener: (context, state) {
        if (state.feedbackMessage != null) {
          ScaffoldMessenger.of(context).showSnackBar(
            SnackBar(
              content: Text(state.feedbackMessage!),
              backgroundColor: state.isError ? Colors.redAccent : null,
            ),
          );
        }

        final fallbackUrl = state.pendingBrowserFallbackUrl;
        if (fallbackUrl != null && fallbackUrl.isNotEmpty) {
          final platformName = state.pendingPlatformLabel ?? 'trang web';
          cubit.clearBrowserFallback();
          ScaffoldMessenger.of(context).showSnackBar(
            SnackBar(
              content: Text(
                'Đang mở trình duyệt bắt video $platformName tự động...',
              ),
              duration: const Duration(seconds: 2),
            ),
          );
          _openWebSniffer(context, initialUrl: fallbackUrl);
        }
      },
      builder: (context, state) {
        final allSelected =
            state.frames.isNotEmpty &&
            state.selectedCount == state.frames.length;

        return Scaffold(
          appBar: AppBar(
            leading: IconButton(
              tooltip: 'Trình duyệt bắt video (giống Cốc Cốc)',
              onPressed: state.isBusy ? null : () => _openWebSniffer(context),
              icon: const Icon(Icons.travel_explore),
            ),
            title: const Text(
              'SnapFrame',
              style: TextStyle(fontWeight: FontWeight.bold),
            ),
            centerTitle: true,
            actions: [
              if (state.frames.isNotEmpty && !state.isBusy)
                TextButton(
                  onPressed: () => cubit.toggleSelectAll(!allSelected),
                  child: Text(allSelected ? 'Bỏ chọn hết' : 'Chọn tất cả'),
                ),
            ],
          ),
          body: Padding(
            padding: const EdgeInsets.symmetric(horizontal: 16),
            child: Column(
              children: [
                ControlPanel(
                  videoFile: state.videoFile,
                  videoDurationSec: state.videoDurationSec,
                  videoQualityInfo: state.videoQualityInfo,
                  startSec: state.startSec,
                  endSec: state.endSec,
                  intervalSec: state.intervalSec,
                  isBusy: state.isBusy,
                  onPickVideo: cubit.pickVideo,
                  onSubmitUrl: cubit.loadVideoFromUrl,
                  onTimeRangeChanged: cubit.updateTimeRange,
                  onIntervalChanged: cubit.updateInterval,
                  onExtract: cubit.extractFrames,
                  onSaveVideo: cubit.saveCurrentVideo,
                ),
                const SizedBox(height: 12),
                if (state.isBusy) ...[
                  const LinearProgressIndicator(),
                  const SizedBox(height: 6),
                  Text(
                    state.progressMessage,
                    style: const TextStyle(fontSize: 12),
                  ),
                  const SizedBox(height: 12),
                ],
                Expanded(
                  child: FrameGridView(
                    frames: state.frames,
                    onToggleSelect: cubit.toggleFrameSelection,
                    onOpenPreview: (index) => _openPreview(context, index),
                  ),
                ),
              ],
            ),
          ),
          floatingActionButton: state.selectedCount > 0 && !state.isBusy
              ? FloatingActionButton.extended(
                  onPressed: cubit.saveSelectedFrames,
                  icon: const Icon(Icons.save_alt),
                  label: Text('Lưu ${state.selectedCount} ảnh'),
                )
              : null,
        );
      },
    );
  }
}
