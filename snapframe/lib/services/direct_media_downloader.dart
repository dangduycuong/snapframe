import 'dart:io';

import 'package:http/http.dart' as http;
import 'package:path_provider/path_provider.dart';

import 'tiktok_download_service.dart';

extension DirectMediaDownloadExtension on TikTokDownloadService {
  Future<File> downloadDirectMediaFile(
    String directMediaUrl, {
    String? refererUrl,
    String filePrefix = 'sniffed',
    void Function(double progress)? onDownloadProgress,
  }) async {
    if (directMediaUrl.toLowerCase().contains('.m3u8')) {
      throw Exception(
        'Luồng video HLS (.m3u8) chưa hỗ trợ tải trực tiếp. Hãy chọn luồng MP4 nếu trang có hỗ trợ.',
      );
    }

    final request = http.Request('GET', Uri.parse(directMediaUrl));
    request.headers.addAll({
      'User-Agent':
          'Mozilla/5.0 (iPhone; CPU iPhone OS 17_4 like Mac OS X) AppleWebKit/605.1.15 (KHTML, like Gecko) Version/17.4 Mobile/15E148 Safari/604.1',
      'Accept': '*/*',
      'Accept-Language': 'vi-VN,vi;q=0.9,en-US;q=0.8,en;q=0.7',
      if (refererUrl != null && refererUrl.isNotEmpty) 'Referer': refererUrl,
    });

    final client = http.Client();
    try {
      final streamedResponse = await client.send(request);
      if (streamedResponse.statusCode != 200 &&
          streamedResponse.statusCode != 206) {
        throw Exception(
          'Tải file video thất bại (Mã lỗi: ${streamedResponse.statusCode}).',
        );
      }

      final contentLength = streamedResponse.contentLength ?? 0;
      final tempDir = await getTemporaryDirectory();
      final filePath =
          '${tempDir.path}/${filePrefix}_${DateTime.now().millisecondsSinceEpoch}.mp4';
      final file = File(filePath);
      final sink = file.openWrite();

      int receivedBytes = 0;
      await for (final chunk in streamedResponse.stream) {
        sink.add(chunk);
        receivedBytes += chunk.length;
        if (contentLength > 0 && onDownloadProgress != null) {
          onDownloadProgress(receivedBytes / contentLength);
        }
      }

      await sink.flush();
      await sink.close();
      return file;
    } finally {
      client.close();
    }
  }
}
