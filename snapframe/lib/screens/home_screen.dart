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

  Future<void> _openWebSniffer(BuildContext context) async {
    final cubit = context.read<FrameExtractorCubit>();
    if (cubit.state.isBusy) return;

    final selected = await Navigator.of(context).push<SniffedVideoItem>(
      MaterialPageRoute(builder: (_) => const WebVideoSnifferScreen()),
    );

    if (selected != null && context.mounted) {
      await cubit.loadSniffedVideo(selected);
    }
  }

  @override
  Widget build(BuildContext context) {
    final cubit = context.read<FrameExtractorCubit>();

    return BlocConsumer<FrameExtractorCubit, FrameExtractorState>(
      listenWhen: (prev, curr) =>
          curr.feedbackMessage != null &&
          prev.feedbackMessage != curr.feedbackMessage,
      listener: (context, state) {
        ScaffoldMessenger.of(context).showSnackBar(
          SnackBar(
            content: Text(state.feedbackMessage!),
            backgroundColor: state.isError ? Colors.redAccent : null,
          ),
        );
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
