import 'dart:io';

import 'package:fc_native_video_thumbnail/fc_native_video_thumbnail.dart';
import 'package:fc_native_video_thumbnail/fc_native_video_thumbnail_platform_interface.dart';
import 'package:material_ui/material_ui.dart';
import 'package:gal/gal.dart';
import 'package:image_picker/image_picker.dart';
import 'package:path_provider/path_provider.dart';
import 'package:video_player/video_player.dart';

import '../models/extracted_frame.dart';

class VideoFrameService {
  final ImagePicker _picker = ImagePicker();
  final FcNativeVideoThumbnail _thumbnailPlugin = FcNativeVideoThumbnail();

  Future<File?> pickVideo() async {
    final XFile? picked = await _picker.pickVideo(source: ImageSource.gallery);
    if (picked == null) return null;
    return File(picked.path);
  }

  Future<double> getVideoDurationSec(File videoFile) async {
    final controller = VideoPlayerController.file(videoFile);
    await controller.initialize();
    final durationMs = controller.value.duration.inMilliseconds;
    await controller.dispose();
    return durationMs / 1000.0;
  }

  Future<VideoMetadata> getVideoMetadata(File videoFile) async {
    final sizeBytes = videoFile.existsSync() ? await videoFile.length() : 0;
    final controller = VideoPlayerController.file(videoFile);
    await controller.initialize();
    final durationMs = controller.value.duration.inMilliseconds;
    final size = controller.value.size;
    await controller.dispose();

    return VideoMetadata(
      durationSec: durationMs / 1000.0,
      width: size.width.round(),
      height: size.height.round(),
      sizeBytes: sizeBytes,
    );
  }

  Future<List<ExtractedFrame>> extractFrames({
    required File videoFile,
    required double intervalSec,
    double? startSec,
    double? endSec,
    required void Function(int current, int total) onProgress,
  }) async {
    debugPrint('=== [SNAPFRAME DEBUG] ===');
    debugPrint('Video path: ${videoFile.path}');
    debugPrint(
      'Video exists: ${videoFile.existsSync()}, size: ${videoFile.lengthSync()} bytes',
    );

    final totalDuration = await getVideoDurationSec(videoFile);
    debugPrint('Video duration: $totalDuration sec');

    final effectiveStart = (startSec ?? 0.0).clamp(0.0, totalDuration);
    final effectiveEnd = (endSec ?? totalDuration).clamp(
      effectiveStart,
      totalDuration,
    );

    final tempDir = await getTemporaryDirectory();
    final batchId = DateTime.now().millisecondsSinceEpoch;

    final int startMs = (effectiveStart * 1000).round();
    final int endMs = (effectiveEnd * 1000).round();
    final int stepMs = (intervalSec * 1000).round().clamp(30, 60000);

    final List<int> timestampMsList = [];
    for (int ms = startMs; ms <= endMs; ms += stepMs) {
      timestampMsList.add(ms);
    }

    final List<ExtractedFrame> frames = [];

    for (int i = 0; i < timestampMsList.length; i++) {
      final currentMs = timestampMsList[i];
      final sec = currentMs / 1000.0;
      final destPath = '${tempDir.path}/frame_${batchId}_$i.jpg';

      try {
        final success = await _thumbnailPlugin.saveThumbnailToFile(
          srcFile: videoFile.path,
          destFile: destPath,
          width: 3840,
          height: 3840,
          quality: 100,
          at: FcVideoThumbnailTime(
            currentMs,
            FcVideoThumbnailTimeUnit.milliseconds,
          ),
        );

        final fileCreated = File(destPath).existsSync();
        if (!success || !fileCreated) {
          debugPrint(
            '⚠️ Frame $i (${sec}s) THẤT BẠI -> success=$success, fileCreated=$fileCreated',
          );
        } else {
          frames.add(ExtractedFrame(filePath: destPath, timestampSec: sec));
        }
      } catch (e, stack) {
        debugPrint('❌ Frame $i (${sec}s) LỖI EXCEPTION: $e');
        debugPrint(stack.toString());
      }

      onProgress(i + 1, timestampMsList.length);
    }

    debugPrint(
      '=== KẾT QUẢ: Tách được ${frames.length}/${timestampMsList.length} ảnh ===',
    );
    return frames;
  }

  Future<int> saveFramesToGallery(List<ExtractedFrame> frames) async {
    final selected = frames.where((f) => f.isSelected).toList();
    if (selected.isEmpty) return 0;

    final hasAccess = await Gal.hasPermission();
    if (!hasAccess) {
      await Gal.requestPermission();
    }

    int savedCount = 0;
    for (final frame in selected) {
      await Gal.putImage(frame.filePath, album: 'SnapFrame');
      savedCount++;
    }
    return savedCount;
  }

  Future<void> saveVideoToGallery(File videoFile) async {
    if (!videoFile.existsSync()) {
      throw Exception('Không tìm thấy tệp video để lưu.');
    }

    final hasAccess = await Gal.hasPermission();
    if (!hasAccess) {
      await Gal.requestPermission();
    }

    await Gal.putVideo(videoFile.path, album: 'SnapFrame');
  }
}

class VideoMetadata {
  final double durationSec;
  final int width;
  final int height;
  final int sizeBytes;

  const VideoMetadata({
    required this.durationSec,
    required this.width,
    required this.height,
    required this.sizeBytes,
  });

  String get resolutionLabel =>
      (width > 0 && height > 0) ? '${width}x$height' : '';

  String get fileSizeLabel {
    if (sizeBytes <= 0) return '';
    const kb = 1024;
    const mb = kb * 1024;
    const gb = mb * 1024;
    if (sizeBytes >= gb) {
      return '${(sizeBytes / gb).toStringAsFixed(2)} GB';
    }
    if (sizeBytes >= mb) {
      return '${(sizeBytes / mb).toStringAsFixed(1)} MB';
    }
    return '${(sizeBytes / kb).toStringAsFixed(0)} KB';
  }

  String get summaryLabel {
    final parts = [
      if (resolutionLabel.isNotEmpty) resolutionLabel,
      if (fileSizeLabel.isNotEmpty) fileSizeLabel,
    ];
    return parts.join(' • ');
  }
}
