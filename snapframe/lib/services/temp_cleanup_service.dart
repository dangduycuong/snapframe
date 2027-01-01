import 'dart:io';

import 'package:path_provider/path_provider.dart';

class TempCleanupService {
  static const List<String> _managedPrefixes = [
    'tiktok_',
    'douyin_',
    'facebook_',
    'instagram_',
    'youtube_',
    'other_',
    'sniffed_',
    'frame_',
  ];

  /// Xóa toàn bộ file video & ảnh tạm cũ của SnapFrame trong thư mục cache
  static Future<void> cleanupAllAppTempFiles({String? keepFilePath}) async {
    try {
      final tempDir = await getTemporaryDirectory();
      if (!await tempDir.exists()) return;

      await for (final entity in tempDir.list()) {
        if (entity is! File) continue;
        if (keepFilePath != null && entity.path == keepFilePath) continue;

        final fileName = entity.uri.pathSegments.last.toLowerCase();
        final isManagedTemp = _managedPrefixes.any(fileName.startsWith);
        if (isManagedTemp) {
          try {
            await entity.delete();
          } catch (_) {}
        }
      }
    } catch (_) {}
  }

  /// Xóa một file tạm cụ thể nếu nó nằm trong thư mục temporary của app
  static Future<void> deleteIfManagedTempFile(File? file) async {
    if (file == null) return;
    try {
      final tempDir = await getTemporaryDirectory();
      if (file.path.startsWith(tempDir.path) && await file.exists()) {
        await file.delete();
      }
    } catch (_) {}
  }
}
