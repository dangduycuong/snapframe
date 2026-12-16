import 'dart:io';

import 'package:material_ui/material_ui.dart';
import 'package:pasteboard/pasteboard.dart';
import 'package:share_plus/share_plus.dart';

class ImageActionService {
  /// Mở bảng chia sẻ hệ thống (Messenger, Zalo, TikTok, Instagram...)
  Future<void> shareImage(String filePath, {Rect? sharePositionOrigin}) async {
    final file = File(filePath);
    if (!await file.exists()) {
      throw Exception('Không tìm thấy tệp ảnh để chia sẻ.');
    }

    await SharePlus.instance.share(
      ShareParams(
        files: [XFile(filePath)],
        sharePositionOrigin: sharePositionOrigin,
      ),
    );
  }

  /// Copy trực tiếp dữ liệu ảnh vào Clipboard để dán thẳng vào khung bình luận
  Future<void> copyImageToClipboard(String filePath) async {
    final file = File(filePath);
    if (!await file.exists()) {
      throw Exception('Không tìm thấy tệp ảnh để sao chép.');
    }

    final bytes = await file.readAsBytes();
    await Pasteboard.writeImage(bytes);
  }
}
