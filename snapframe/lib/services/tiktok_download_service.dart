import 'dart:convert';
import 'dart:io';

import 'package:http/http.dart' as http;
import 'package:path_provider/path_provider.dart';

enum VideoPlatform {
  tiktok('TikTok'),
  douyin('Douyin'),
  facebook('Facebook'),
  instagram('Instagram'),
  youtube('YouTube'),
  other('Video');

  final String label;
  const VideoPlatform(this.label);
}

class TikTokDownloadService {
  static const Map<String, String> _browserHeaders = {
    'User-Agent': 'Mozilla/5.0 (Linux; Android 14; Pixel 8) AppleWebKit/537.36 (KHTML, like Gecko) Chrome/124.0.0.0 Mobile Safari/537.36',
    'Accept': 'application/json, text/plain, */*',
    'Accept-Language': 'vi-VN,vi;q=0.9,en-US;q=0.8,en;q=0.7',
  };

  /// Trích xuất URL đầu tiên trong chuỗi (xử lý tốt cả text chia sẻ dài từ Douyin/TikTok)
  String _extractAndSanitizeUrl(String rawInput) {
    final trimmed = rawInput.trim();
    final urlMatch = RegExp(r'https?://[^\s]+').firstMatch(trimmed);
    final extracted = urlMatch?.group(0) ?? trimmed;

    final uri = Uri.tryParse(extracted);
    if (uri == null || !uri.hasScheme) {
      throw Exception('Đường link không hợp lệ.');
    }

    // Với YouTube (watch?v=...) cần giữ query param 'v', các nền tảng khác bỏ tracking query
    final host = uri.host.toLowerCase();
    if (host.contains('youtube.com') && uri.queryParameters.containsKey('v')) {
      return uri
          .replace(queryParameters: {'v': uri.queryParameters['v']!})
          .toString();
    }

    return uri.replace(query: '').toString().replaceAll(RegExp(r'\?$'), '');
  }

  VideoPlatform detectPlatform(String rawInput) {
    final lower = rawInput.toLowerCase();
    if (lower.contains('douyin.com') || lower.contains('iesdouyin.com')) {
      return VideoPlatform.douyin;
    }
    if (lower.contains('tiktok.com')) {
      return VideoPlatform.tiktok;
    }
    if (lower.contains('facebook.com') ||
        lower.contains('fb.watch') ||
        lower.contains('fb.com')) {
      return VideoPlatform.facebook;
    }
    if (lower.contains('instagram.com') || lower.contains('instagr.am')) {
      return VideoPlatform.instagram;
    }
    if (lower.contains('youtube.com') || lower.contains('youtu.be')) {
      return VideoPlatform.youtube;
    }
    return VideoPlatform.other;
  }

  String _refererForPlatform(VideoPlatform platform) {
    switch (platform) {
      case VideoPlatform.douyin:
        return 'https://douyin.com';
      case VideoPlatform.tiktok:
        return 'https://www.tiktok.com/';
      case VideoPlatform.facebook:
        return 'https://facebook.com';
      case VideoPlatform.instagram:
        return 'https://instagram.com';
      case VideoPlatform.youtube:
        return 'https://youtube.com';
      case VideoPlatform.other:
        return 'https://google.com';
    }
  }

  Future<File> downloadVideoFromUrl(
    String rawUrl, {
    void Function(double progress)? onDownloadProgress,
  }) async {
    final cleanUrl = _extractAndSanitizeUrl(rawUrl);
    final platform = detectPlatform(cleanUrl);

    String? videoDirectUrl;

    switch (platform) {
      case VideoPlatform.tiktok:
        videoDirectUrl = await _fetchFromTikWm(cleanUrl);
        videoDirectUrl ??= await _fetchFromTiklyDown(cleanUrl);
        videoDirectUrl ??= await _fetchFromCobalt(cleanUrl);
        break;
      case VideoPlatform.douyin:
        videoDirectUrl = await _fetchFromTikWm(cleanUrl);
        videoDirectUrl ??= await _fetchFromCobalt(cleanUrl);
        break;
      case VideoPlatform.facebook:
      case VideoPlatform.instagram:
      case VideoPlatform.youtube:
      case VideoPlatform.other:
        videoDirectUrl = await _fetchFromCobalt(cleanUrl);
        break;
    }

    if (videoDirectUrl == null || videoDirectUrl.isEmpty) {
      throw Exception(
        'Không thể lấy được link video ${platform.label} (Video riêng tư hoặc máy chủ từ chối truy cập).',
      );
    }

    final request = http.Request('GET', Uri.parse(videoDirectUrl));
    request.headers.addAll({
      ..._browserHeaders,
      'Referer': _refererForPlatform(platform),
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
      final prefix = platform.name;
      final filePath =
          '${tempDir.path}/${prefix}_${DateTime.now().millisecondsSinceEpoch}.mp4';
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

  /// Nguồn 1 (TikTok & Douyin): TikWM API - ưu tiên HD không watermark
  Future<String?> _fetchFromTikWm(String cleanUrl) async {
    try {
      const baseUrl = 'https://tikwm.com';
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

  /// Nguồn 2 (Dự phòng TikTok): TiklyDown API
  Future<String?> _fetchFromTiklyDown(String cleanUrl) async {
    try {
      final uri = Uri.parse('https://eu.org')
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

  /// Nguồn 3 (Đa nền tảng: Facebook, Instagram, YouTube Shorts, Douyin...): Cobalt API
  Future<String?> _fetchFromCobalt(String cleanUrl) async {
    final endpoints = ['https://cobalt.tools', 'https://kwiatekmiki.com'];

    for (final endpoint in endpoints) {
      try {
        final response = await http.post(
          Uri.parse(endpoint),
          headers: {
            'Accept': 'application/json',
            'Content-Type': 'application/json',
            'User-Agent': _browserHeaders['User-Agent']!,
          },
          body: jsonEncode({
            'url': cleanUrl,
            'videoQuality': 'max',
            'filenameStyle': 'basic',
            'downloadMode': 'auto',
          }),
        );

        if (response.statusCode == 200) {
          final jsonMap = jsonDecode(response.body) as Map<String, dynamic>;
          final status = jsonMap['status']?.toString();
          if (status == 'tunnel' || status == 'redirect') {
            final url = jsonMap['url']?.toString().trim();
            if (url != null && url.isNotEmpty) return url;
          } else if (status == 'picker' && jsonMap['picker'] is List) {
            final pickerList = jsonMap['picker'] as List;
            for (final item in pickerList) {
              if (item is Map && item['type'] == 'video') {
                final url = item['url']?.toString().trim();
                if (url != null && url.isNotEmpty) return url;
              }
            }
          }
        }
      } catch (_) {}
    }
    return null;
  }
}
