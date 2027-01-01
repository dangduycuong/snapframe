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

class VideoLoadResult {
  final File? file;
  final String? streamUrl;
  final Map<String, String> streamHeaders;
  final String? fallbackBrowserUrl;
  final VideoPlatform platform;

  const VideoLoadResult({
    this.file,
    this.streamUrl,
    this.streamHeaders = const {},
    this.fallbackBrowserUrl,
    required this.platform,
  });

  bool get hasFile => file != null;
  bool get hasStream => streamUrl != null && streamUrl!.isNotEmpty;
  bool get needsBrowserFallback =>
      !hasFile && !hasStream && fallbackBrowserUrl != null;
}

class TikTokDownloadService {
  static const Map<String, String> _browserHeaders = {
    'User-Agent':
        'Mozilla/5.0 (Linux; Android 14; Pixel 8) AppleWebKit/537.36 (KHTML, like Gecko) Chrome/124.0.0.0 Mobile Safari/537.36',
    'Accept': 'application/json, text/plain, */*',
    'Accept-Language': 'vi-VN,vi;q=0.9,en-US;q=0.8,en;q=0.7',
  };

  String _extractAndSanitizeUrl(String rawInput) {
    final trimmed = rawInput.trim();
    final urlMatch = RegExp(r'https?://[^\s]+').firstMatch(trimmed);
    final extracted = urlMatch?.group(0) ?? trimmed;

    final uri = Uri.tryParse(extracted);
    if (uri == null || !uri.hasScheme) {
      throw Exception('Đường link không hợp lệ.');
    }

    final host = uri.host.toLowerCase();
    if (host.contains('youtube.com') && uri.queryParameters.containsKey('v')) {
      return uri
          .replace(queryParameters: {'v': uri.queryParameters['v']!})
          .toString();
    }

    if (_isDirectMediaOrStreamUrl(extracted)) return extracted;
    return uri.replace(query: '').toString().replaceAll(RegExp(r'\?$'), '');
  }

  bool _isDirectMediaOrStreamUrl(String url) {
    final lower = url.toLowerCase();
    return lower.contains('.mp4') ||
        lower.contains('.m3u8') ||
        lower.contains('.webm') ||
        lower.contains('.mov') ||
        lower.contains('mime_type=video');
  }

  VideoPlatform detectPlatform(String rawInput) {
    final lower = rawInput.toLowerCase();
    if (lower.contains('douyin.com') || lower.contains('iesdouyin.com')) {
      return VideoPlatform.douyin;
    }
    if (lower.contains('tiktok.com')) return VideoPlatform.tiktok;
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
        return 'https://tiktok.com';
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

  Future<VideoLoadResult> resolveAndLoadVideo(
    String rawUrl, {
    void Function(double progress)? onDownloadProgress,
  }) async {
    final cleanUrl = _extractAndSanitizeUrl(rawUrl);
    final platform = detectPlatform(cleanUrl);
    final headers = {
      ..._browserHeaders,
      'Referer': _refererForPlatform(platform),
    };

    String? videoDirectUrl;
    if (_isDirectMediaOrStreamUrl(cleanUrl)) {
      videoDirectUrl = cleanUrl;
    } else {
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
        default:
          videoDirectUrl = await _fetchFromCobalt(cleanUrl);
          break;
      }
    }

    if (videoDirectUrl == null || videoDirectUrl.isEmpty) {
      return VideoLoadResult(fallbackBrowserUrl: cleanUrl, platform: platform);
    }

    if (videoDirectUrl.toLowerCase().contains('.m3u8')) {
      return VideoLoadResult(
        streamUrl: videoDirectUrl,
        streamHeaders: headers,
        platform: platform,
      );
    }

    try {
      final downloadedFile = await _downloadFile(
        videoDirectUrl,
        headers: headers,
        prefix: platform.name,
        onDownloadProgress: onDownloadProgress,
      );
      return VideoLoadResult(file: downloadedFile, platform: platform);
    } catch (_) {
      return VideoLoadResult(
        streamUrl: videoDirectUrl,
        streamHeaders: headers,
        platform: platform,
      );
    }
  }

  Future<File> _downloadFile(
    String mediaUrl, {
    required Map<String, String> headers,
    required String prefix,
    void Function(double progress)? onDownloadProgress,
  }) async {
    final request = http.Request('GET', Uri.parse(mediaUrl));
    request.headers.addAll(headers);
    final client = http.Client();
    try {
      final res = await client.send(request).timeout(const Duration(seconds: 25));
      if (res.statusCode != 200 && res.statusCode != 206) {
        throw Exception('Lỗi tải file (${res.statusCode}).');
      }
      final contentType = res.headers['content-type']?.toLowerCase() ?? '';
      if (contentType.contains('text/html') || contentType.contains('application/json')) {
        throw Exception('Phản hồi không phải luồng video.');
      }
      final total = res.contentLength ?? 0;
      final tempDir = await getTemporaryDirectory();
      final file = File('${tempDir.path}/${prefix}_${DateTime.now().millisecondsSinceEpoch}.mp4');
      final sink = file.openWrite();
      int received = 0;
      await for (final chunk in res.stream) {
        sink.add(chunk);
        received += chunk.length;
        if (total > 0 && onDownloadProgress != null) {
          onDownloadProgress(received / total);
        }
      }
      await sink.flush();
      await sink.close();
      if (received == 0) {
        if (await file.exists()) await file.delete();
        throw Exception('File video rỗng.');
      }
      return file;
    } finally {
      client.close();
    }
  }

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

  Future<String?> _fetchFromCobalt(String cleanUrl) async {
    final endpoints = [
      'https://cobalt.tools',
      'https://kwiatekmiki.com',
    ];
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
            for (final item in (jsonMap['picker'] as List)) {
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
