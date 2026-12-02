import 'package:flutter_bloc/flutter_bloc.dart';
import 'package:material_ui/material_ui.dart';

import '../models/extracted_frame.dart';
import '../services/video_frame_service.dart';
import 'frame_extractor_state.dart';

class FrameExtractorCubit extends Cubit<FrameExtractorState> {
  final VideoFrameService _service;

  FrameExtractorCubit(this._service) : super(const FrameExtractorState());

  Future<void> pickVideo() async {
    if (state.isBusy) return;
    final file = await _service.pickVideo();
    if (file != null) {
      emit(state.copyWith(videoFile: file, frames: [], clearFeedback: true));
    }
  }

  void updateInterval(double value) {
    if (state.isBusy) return;
    emit(state.copyWith(intervalSec: value, clearFeedback: true));
  }

  Future<void> extractFrames() async {
    final video = state.videoFile;
    if (video == null || state.isBusy) return;

    emit(
      state.copyWith(
        status: ProcessStatus.extracting,
        frames: [],
        progressMessage: 'Đang đọc video...',
        clearFeedback: true,
      ),
    );

    try {
      final result = await _service.extractFrames(
        videoFile: video,
        intervalSec: state.intervalSec,
        onProgress: (current, total) {
          emit(
            state.copyWith(progressMessage: 'Đang tách ảnh: $current / $total'),
          );
        },
      );

      emit(
        state.copyWith(
          status: ProcessStatus.idle,
          frames: result,
          progressMessage: '',
        ),
      );
    } catch (e, stackTrace) {
      debugPrint('🔥 [CUBIT ERROR] extractFrames: $e');
      debugPrint(stackTrace.toString());
      emit(
        state.copyWith(
          status: ProcessStatus.idle,
          progressMessage: '',
          feedbackMessage: 'Lỗi khi tách ảnh: $e',
          isError: true,
        ),
      );
    }
  }

  void toggleFrameSelection(int index) {
    if (state.isBusy || index < 0 || index >= state.frames.length) return;

    final updatedList = List<ExtractedFrame>.from(state.frames);
    final current = updatedList[index];
    updatedList[index] = current.copyWith(isSelected: !current.isSelected);

    emit(state.copyWith(frames: updatedList, clearFeedback: true));
  }

  void toggleSelectAll(bool selectAll) {
    if (state.isBusy || state.frames.isEmpty) return;
    final updatedList = state.frames
        .map((f) => f.copyWith(isSelected: selectAll))
        .toList();
    emit(state.copyWith(frames: updatedList, clearFeedback: true));
  }

  Future<void> saveSelectedFrames() async {
    if (state.isBusy || state.selectedCount == 0) return;

    emit(
      state.copyWith(
        status: ProcessStatus.saving,
        progressMessage: 'Đang lưu vào Album SnapFrame...',
        clearFeedback: true,
      ),
    );

    try {
      final count = await _service.saveFramesToGallery(state.frames);
      emit(
        state.copyWith(
          status: ProcessStatus.idle,
          progressMessage: '',
          feedbackMessage: 'Đã lưu thành công $count ảnh vào Album SnapFrame!',
          isError: false,
        ),
      );
    } catch (e) {
      emit(
        state.copyWith(
          status: ProcessStatus.idle,
          progressMessage: '',
          feedbackMessage: 'Lỗi khi lưu ảnh: $e',
          isError: true,
        ),
      );
    }
  }
}
