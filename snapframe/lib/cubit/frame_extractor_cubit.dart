import 'dart:io';

import 'package:flutter_bloc/flutter_bloc.dart';
import '../models/sniffed_video_item.dart';
import '../services/direct_media_downloader.dart';
import '../services/temp_cleanup_service.dart';
import '../services/tiktok_download_service.dart';
import '../services/video_frame_service.dart';
import 'frame_extractor_state.dart';

class FrameExtractorCubit extends Cubit<FrameExtractorState> {
  final VideoFrameService _videoFrameService;
  final TikTokDownloadService _tikTokDownloadService;

  FrameExtractorCubit(this._videoFrameService, this._tikTokDownloadService)
      : super(const FrameExtractorState());

  Future<void> _applyLoadedVideo(File file, {String? successMessage}) async {
    final oldFile = state.videoFile;
    final oldFrames = state.frames;

    final meta = await _videoFrameService.getVideoMetadata(file);
    final duration = meta.durationSec;

    if (oldFile != null && oldFile.path != file.path) {
      await TempCleanupService.deleteIfManagedTempFile(oldFile);
    }
    for (final frame in oldFrames) {
      await TempCleanupService.deleteIfManagedTempFile(File(frame.filePath));
    }

    emit(
      state.copyWith(
        videoFile: file,
        videoDurationSec: duration,
        videoQualityInfo: meta.summaryLabel,
        startSec: 0.0,
        endSec: duration,
        frames: const [],
        isBusy: false,
        progressMessage: '',
        feedbackMessage: successMessage,
        clearFeedback: successMessage == null,
        isError: false,
        clearBrowserFallback: true,
      ),
    );
  }

  Future<void> pickVideo() async {
    if (state.isBusy) return;
    try {
      emit(state.copyWith(clearFeedback: true, clearBrowserFallback: true));
      final file = await _videoFrameService.pickVideo();
      if (file == null) return;

      emit(state.copyWith(
        isBusy: true,
        progressMessage: 'Đang đọc thông tin video...',
      ));
      await _applyLoadedVideo(file);
    } catch (e) {
      emit(state.copyWith(
        isBusy: false,
        progressMessage: '',
        feedbackMessage: 'Không thể đọc video: $e',
        isError: true,
      ));
    }
  }

  Future<void> loadVideoFromUrl(String rawUrl) async {
    if (state.isBusy) return;
    final trimmed = rawUrl.trim();
    if (trimmed.isEmpty) {
      emit(state.copyWith(
        feedbackMessage: 'Vui lòng dán đường link video.',
        isError: true,
      ));
      return;
    }

    try {
      emit(state.copyWith(
        isBusy: true,
        progressMessage: 'Đang phân tích và tải video...',
        clearFeedback: true,
        clearBrowserFallback: true,
      ));

      final result = await _tikTokDownloadService.resolveAndLoadVideo(
        trimmed,
        onDownloadProgress: (progress) {
          final pct = (progress * 100).clamp(0, 100).toStringAsFixed(0);
          emit(state.copyWith(
            isBusy: true,
            progressMessage: 'Đang tải video ($pct%)...',
          ));
        },
      );

      if (result.needsBrowserFallback) {
        emit(state.copyWith(
          isBusy: false,
          progressMessage: '',
          pendingBrowserFallbackUrl: result.fallbackBrowserUrl,
          pendingPlatformLabel: result.platform.label,
        ));
        return;
      }

      if (result.hasFile) {
        await _applyLoadedVideo(
          result.file!,
          successMessage: 'Đã tải xong video từ ${result.platform.label}!',
        );
        return;
      }

      if (result.hasStream) {
        emit(state.copyWith(
          isBusy: false,
          progressMessage: '',
          pendingBrowserFallbackUrl: trimmed,
          pendingPlatformLabel: result.platform.label,
        ));
      }
    } catch (e) {
      emit(state.copyWith(
        isBusy: false,
        progressMessage: '',
        feedbackMessage: e.toString().replaceFirst('Exception: ', ''),
        isError: true,
      ));
    }
  }

  Future<void> loadSniffedVideo(SniffedVideoItem item) async {
    if (state.isBusy) return;
    try {
      emit(state.copyWith(
        isBusy: true,
        progressMessage: 'Đang tải video đã bắt từ trình duyệt...',
        clearFeedback: true,
        clearBrowserFallback: true,
      ));

      final file = await _tikTokDownloadService.downloadDirectMediaFile(
        item.videoUrl,
        refererUrl: item.pageUrl,
        onDownloadProgress: (progress) {
          final pct = (progress * 100).clamp(0, 100).toStringAsFixed(0);
          emit(state.copyWith(
            isBusy: true,
            progressMessage: 'Đang tải video ($pct%)...',
          ));
        },
      );

      await _applyLoadedVideo(
        file,
        successMessage: 'Đã tải xong video từ ${item.shortHost}!',
      );
    } catch (e) {
      emit(state.copyWith(
        isBusy: false,
        progressMessage: '',
        feedbackMessage: e.toString().replaceFirst('Exception: ', ''),
        isError: true,
      ));
    }
  }

  Future<void> loadRecordedVideoFile(File file) async {
    if (state.isBusy) return;
    try {
      emit(state.copyWith(isBusy: true, progressMessage: 'Đang nạp video đã quay...', clearFeedback: true));
      await _applyLoadedVideo(file, successMessage: 'Đã quay & cắt khung hình video xong!');
    } catch (e) {
      emit(state.copyWith(isBusy: false, progressMessage: '', feedbackMessage: 'Lỗi nạp video đã quay: $e', isError: true));
    }
  }

  void clearBrowserFallback() {
    emit(state.copyWith(clearBrowserFallback: true));
  }

  void updateTimeRange(double start, double end) {
    emit(state.copyWith(startSec: start, endSec: end));
  }

  void updateInterval(double interval) {
    emit(state.copyWith(intervalSec: interval));
  }

  Future<void> extractFrames() async {
    final file = state.videoFile;
    if (file == null || state.isBusy) return;

    try {
      emit(state.copyWith(
        isBusy: true,
        progressMessage: 'Đang tách khung hình...',
        clearFeedback: true,
      ));

      for (final frame in state.frames) {
        await TempCleanupService.deleteIfManagedTempFile(File(frame.filePath));
      }

      final extracted = await _videoFrameService.extractFrames(
        videoFile: file,
        intervalSec: state.intervalSec,
        startSec: state.startSec,
        endSec: state.endSec,
        onProgress: (current, total) {
          emit(state.copyWith(
            isBusy: true,
            progressMessage: 'Đang tách ảnh $current/$total...',
          ));
        },
      );

      emit(state.copyWith(
        frames: extracted,
        isBusy: false,
        progressMessage: '',
        feedbackMessage: extracted.isEmpty
            ? 'Không tách được khung hình nào.'
            : 'Đã tách ${extracted.length} khung hình!',
        isError: extracted.isEmpty,
      ));
    } catch (e) {
      emit(state.copyWith(
        isBusy: false,
        progressMessage: '',
        feedbackMessage: 'Lỗi tách khung hình: $e',
        isError: true,
      ));
    }
  }

  void toggleFrameSelection(int index) {
    if (index < 0 || index >= state.frames.length) return;
    final updated = List.of(state.frames);
    updated[index] = updated[index].copyWith(isSelected: !updated[index].isSelected);
    emit(state.copyWith(frames: updated));
  }

  void toggleSelectAll(bool selectAll) {
    final updated =
        state.frames.map((f) => f.copyWith(isSelected: selectAll)).toList();
    emit(state.copyWith(frames: updated));
  }

  Future<void> saveSelectedFrames() async {
    if (state.selectedCount == 0 || state.isBusy) return;
    try {
      emit(state.copyWith(
        isBusy: true,
        progressMessage: 'Đang lưu ảnh vào thư viện...',
        clearFeedback: true,
      ));

      final count = await _videoFrameService.saveFramesToGallery(state.frames);
      emit(state.copyWith(
        isBusy: false,
        progressMessage: '',
        feedbackMessage: 'Đã lưu $count ảnh vào Album SnapFrame!',
        isError: false,
      ));
    } catch (e) {
      emit(state.copyWith(
        isBusy: false,
        progressMessage: '',
        feedbackMessage: 'Lỗi lưu ảnh: $e',
        isError: true,
      ));
    }
  }

  Future<void> saveCurrentVideo() async {
    final file = state.videoFile;
    if (file == null || state.isBusy) return;
    try {
      emit(state.copyWith(
        isBusy: true,
        progressMessage: 'Đang lưu video gốc vào thư viện...',
        clearFeedback: true,
      ));

      await _videoFrameService.saveVideoToGallery(file);
      emit(state.copyWith(
        isBusy: false,
        progressMessage: '',
        feedbackMessage: 'Đã lưu video gốc vào Album SnapFrame!',
        isError: false,
      ));
    } catch (e) {
      emit(state.copyWith(
        isBusy: false,
        progressMessage: '',
        feedbackMessage: 'Lỗi lưu video: $e',
        isError: true,
      ));
    }
  }
}
