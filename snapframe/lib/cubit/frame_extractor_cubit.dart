import 'package:flutter_bloc/flutter_bloc.dart';

import '../models/extracted_frame.dart';
import '../models/sniffed_video_item.dart';
import '../services/direct_media_downloader.dart';
import '../services/temp_cleanup_service.dart';
import '../services/tiktok_download_service.dart';
import '../services/video_frame_service.dart';
import 'frame_extractor_state.dart';

class FrameExtractorCubit extends Cubit<FrameExtractorState> {
  final VideoFrameService _videoService;
  final TikTokDownloadService _tiktokService;

  FrameExtractorCubit(this._videoService, this._tiktokService)
    : super(const FrameExtractorState());

  Future<void> pickVideo() async {
    if (state.isBusy) return;
    final file = await _videoService.pickVideo();
    if (file != null) {
      await TempCleanupService.cleanupAllAppTempFiles(keepFilePath: file.path);
      final meta = await _videoService.getVideoMetadata(file);
      emit(
        state.copyWith(
          videoFile: file,
          videoDurationSec: meta.durationSec,
          videoQualityInfo: meta.summaryLabel,
          startSec: 0.0,
          endSec: meta.durationSec,
          frames: [],
          clearFeedback: true,
        ),
      );
    }
  }

  /// Tải video từ link đa nền tảng và hiển thị sẵn sàng để người dùng chỉnh thông số trước khi tách
  Future<void> loadVideoFromUrl(String url) async {
    if (state.isBusy) return;

    final platform = _tiktokService.detectPlatform(url);

    emit(
      state.copyWith(
        status: ProcessStatus.downloading,
        frames: [],
        progressMessage: 'Đang lấy thông tin video ${platform.label}...',
        clearFeedback: true,
      ),
    );

    try {
      final downloadedFile = await _tiktokService.downloadVideoFromUrl(
        url,
        onDownloadProgress: (progress) {
          final percent = (progress * 100).toInt();
          emit(
            state.copyWith(
              progressMessage: 'Đang tải video ${platform.label}: $percent%',
            ),
          );
        },
      );

      await TempCleanupService.cleanupAllAppTempFiles(
        keepFilePath: downloadedFile.path,
      );
      final meta = await _videoService.getVideoMetadata(downloadedFile);

      emit(
        state.copyWith(
          status: ProcessStatus.idle,
          videoFile: downloadedFile,
          videoDurationSec: meta.durationSec,
          videoQualityInfo: meta.summaryLabel,
          startSec: 0.0,
          endSec: meta.durationSec,
          progressMessage: '',
          feedbackMessage:
              'Đã tải video ${platform.label} xong! Chọn khoảng thời gian và bấm Tách ảnh hoặc Lưu video.',
          isError: false,
        ),
      );
    } catch (e) {
      emit(
        state.copyWith(
          status: ProcessStatus.idle,
          progressMessage: '',
          feedbackMessage: e.toString().replaceFirst('Exception: ', ''),
          isError: true,
        ),
      );
    }
  }

  /// Tải trực tiếp luồng video bắt được từ Trình duyệt bắt video (giống Cốc Cốc)
  Future<void> loadSniffedVideo(SniffedVideoItem item) async {
    if (state.isBusy) return;

    emit(
      state.copyWith(
        status: ProcessStatus.downloading,
        frames: [],
        progressMessage: 'Đang tải video từ ${item.shortHost}...',
        clearFeedback: true,
      ),
    );

    try {
      final downloadedFile = await _tiktokService.downloadDirectMediaFile(
        item.videoUrl,
        refererUrl: item.pageUrl,
        filePrefix: 'sniffed',
        onDownloadProgress: (progress) {
          final percent = (progress * 100).toInt();
          emit(
            state.copyWith(
              progressMessage:
                  'Đang tải video từ ${item.shortHost}: $percent%',
            ),
          );
        },
      );

      await TempCleanupService.cleanupAllAppTempFiles(
        keepFilePath: downloadedFile.path,
      );
      final meta = await _videoService.getVideoMetadata(downloadedFile);

      emit(
        state.copyWith(
          status: ProcessStatus.idle,
          videoFile: downloadedFile,
          videoDurationSec: meta.durationSec,
          videoQualityInfo: meta.summaryLabel,
          startSec: 0.0,
          endSec: meta.durationSec,
          progressMessage: '',
          feedbackMessage:
              'Đã bắt & tải xong video từ ${item.shortHost}! Sẵn sàng tách ảnh hoặc lưu video.',
          isError: false,
        ),
      );
    } catch (e) {
      emit(
        state.copyWith(
          status: ProcessStatus.idle,
          progressMessage: '',
          feedbackMessage: e.toString().replaceFirst('Exception: ', ''),
          isError: true,
        ),
      );
    }
  }

  void updateInterval(double value) {
    if (state.isBusy) return;
    emit(state.copyWith(intervalSec: value, clearFeedback: true));
  }

  void updateTimeRange(double startSec, double endSec) {
    if (state.isBusy) return;
    emit(
      state.copyWith(startSec: startSec, endSec: endSec, clearFeedback: true),
    );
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
      final result = await _videoService.extractFrames(
        videoFile: video,
        intervalSec: state.intervalSec,
        startSec: state.startSec,
        endSec: state.endSec,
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
    } catch (e) {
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
      final count = await _videoService.saveFramesToGallery(state.frames);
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

  Future<void> saveCurrentVideo() async {
    final video = state.videoFile;
    if (video == null || state.isBusy) return;

    emit(
      state.copyWith(
        status: ProcessStatus.saving,
        progressMessage: 'Đang lưu video vào Album SnapFrame...',
        clearFeedback: true,
      ),
    );

    try {
      await _videoService.saveVideoToGallery(video);
      emit(
        state.copyWith(
          status: ProcessStatus.idle,
          progressMessage: '',
          feedbackMessage: 'Đã lưu video thành công vào Album SnapFrame!',
          isError: false,
        ),
      );
    } catch (e) {
      emit(
        state.copyWith(
          status: ProcessStatus.idle,
          progressMessage: '',
          feedbackMessage:
              'Lỗi khi lưu video: ${e.toString().replaceFirst('Exception: ', '')}',
          isError: true,
        ),
      );
    }
  }
}
