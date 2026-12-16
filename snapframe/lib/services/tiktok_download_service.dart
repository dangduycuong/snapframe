import 'dart:convert';
import 'dart:io';

import 'package:http/http.dart' as http;
import 'package:path_provider/path_provider.dart';

class TikTokDownloadService {
  static const Map<String, String> _browserHeaders = {
    'User-Agent': 'Mozilla/5.0 (Linux; Android 14; Pixel 8) AppleWebKit/537.36 (KHTML, like Gecko) Chrome/124.0.0.0 Mobile Safari/537.36',
    'Accept': 'application/json, text/plain, */*',
    'Accept-Language': 'vi-VN,vi;q=0.9,en-US;q=0.8,en;q=0.7',
  };

  /// Làm sạch đường link TikTok, bỏ các tham số tracking thừa phía sau dấu ?
  String _sanitizeTikTokUrl(String rawUrl) {
    final trimmed = rawUrl.trim();
    final uri = Uri.tryParse(trimmed);
    if (uri == null || !uri.hasScheme) {
      throw Exception('Đường link không hợp lệ.');
    }
    return uri.replace(query: '').toString().replaceAll(RegExp(r'\?$'), '');
  }

  Future<File> downloadVideoFromUrl(
    String tiktokUrl, {
    void Function(double progress)? onDownloadProgress,
  }) async {
    final cleanUrl = _sanitizeTikTokUrl(tiktokUrl);

    String? videoDirectUrl = await _fetchFromTikWm(cleanUrl);
    videoDirectUrl ??= await _fetchFromTiklyDown(cleanUrl);

    if (videoDirectUrl == null || videoDirectUrl.isEmpty) {
      throw Exception(
        'Không thể lấy được link video (Máy chủ từ chối truy cập 403).',
      );
    }

    final tiktokOrigin =
        'https://'
        'www.tiktok'
        '.com/';
    final request = http.Request('GET', Uri.parse(videoDirectUrl));
    request.headers.addAll({..._browserHeaders, 'Referer': tiktokOrigin});

    final client = http.Client();
    try {
      final streamedResponse = await client.send(request);

      if (streamedResponse.statusCode != 200) {
        throw Exception(
          'Tải file video thất bại (Mã lỗi: ${streamedResponse.statusCode}).',
        );
      }

      final contentLength = streamedResponse.contentLength ?? 0;
      final tempDir = await getTemporaryDirectory();
      final filePath =
          '${tempDir.path}/tiktok_${DateTime.now().millisecondsSinceEpoch}.mp4';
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

  /// Nguồn 1: TikWM API
  Future<String?> _fetchFromTikWm(String cleanUrl) async {
    try {
      final baseUrl =
          'https://'
          'www.tikwm'
          '.com';
      final response = await http.post(
        Uri.parse('$baseUrl/api/'),
        headers: {
          ..._browserHeaders,
          'Content-Type': 'application/x-www-form-urlencoded; charset=UTF-8',
          'Origin': baseUrl,
          'Referer': '$baseUrl/',
        },
        body: {'url': cleanUrl, 'hd': '1'},
      );

      if (response.statusCode == 200) {
        final jsonMap = jsonDecode(response.body) as Map<String, dynamic>;
        if (jsonMap['code'] == 0 && jsonMap['data'] != null) {
          final data = jsonMap['data'] as Map<String, dynamic>;
          final hdPlay = data['hdplay']?.toString().trim();
          final play = data['play']?.toString().trim();
          if (hdPlay != null && hdPlay.isNotEmpty) return hdPlay;
          if (play != null && play.isNotEmpty) return play;
        }
      }
    } catch (_) {}
    return null;
  }

  /// Nguồn 2 (Dự phòng): TiklyDown API
  Future<String?> _fetchFromTiklyDown(String cleanUrl) async {
    try {
      final endpoint =
          'https://'
          'api.tiklydown'
          '.eu.org/api/download';
      final uri = Uri.parse(endpoint)
          .replace(queryParameters: {'url': cleanUrl});
      final response = await http.get(uri, headers: _browserHeaders);

      if (response.statusCode == 200) {
        final jsonMap = jsonDecode(response.body) as Map<String, dynamic>;
        final video = jsonMap['video'] as Map<String, dynamic>?;
        final candidates = [
          video?['noWatermarkHd'],
          video?['noWatermark'],
          video?['watermark'],
        ];
        for (final url in candidates) {
          final value = url?.toString().trim();
          if (value != null && value.isNotEmpty) return value;
        }
      }
    } catch (_) {}
    return null;
  }
}
