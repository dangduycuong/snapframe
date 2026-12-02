import 'dart:io';

import 'package:fc_native_video_thumbnail/fc_native_video_thumbnail.dart';
import 'package:fc_native_video_thumbnail/fc_native_video_thumbnail_platform_interface.dart';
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

  Future<List<ExtractedFrame>> extractFrames({
    required File videoFile,
    required double intervalSec,
    required void Function(int current, int total) onProgress,
  }) async {
    final totalDuration = await getVideoDurationSec(videoFile);
    final tempDir = await getTemporaryDirectory();
    final batchId = DateTime.now().millisecondsSinceEpoch;

    final List<double> timestamps = [];
    for (double t = 0.0; t < totalDuration; t += intervalSec) {
      timestamps.add(t);
    }

    final List<ExtractedFrame> frames = [];

    for (int i = 0; i < timestamps.length; i++) {
      final sec = timestamps[i];
      final destPath = '${tempDir.path}/frame_${batchId}_$i.jpg';

      // Cập nhật theo API mới của fc_native_video_thumbnail
      final success = await _thumbnailPlugin.saveThumbnailToFile(
        srcFile: videoFile.path,
        destFile: destPath,
        width:
            3840, // Nâng trần lên 4K để không bao giờ bị ép giảm độ phân giải
        height: 3840, // Để bằng nhau giúp video ngang hay dọc đều giữ trọn kích thước gốc
        quality: 100, // Chất lượng nén JPEG tối đa
        at: FcVideoThumbnailTime(
          (sec * 1000).toInt(),
          FcVideoThumbnailTimeUnit.milliseconds,
        ),
      );

      if (success && File(destPath).existsSync()) {
        frames.add(ExtractedFrame(filePath: destPath, timestampSec: sec));
      }

      onProgress(i + 1, timestamps.length);
    }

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
}
