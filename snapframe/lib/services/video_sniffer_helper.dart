import '../models/sniffed_video_item.dart';

class VideoSnifferHelper {
  static bool isMediaCandidateUrl(String url, {String? mimeType}) {
    final lowerUrl = url.toLowerCase();
    final lowerMime = (mimeType ?? '').toLowerCase();

    if (lowerUrl.startsWith('blob:') || lowerUrl.startsWith('data:')) {
      return false;
    }

    const ignoredExt = [
      '.js', '.css', '.png', '.jpg', '.jpeg', '.webp', '.gif', '.svg',
      '.woff', '.woff2', '.ttf', '.ico', '.json', '.xml', '.vtt', '.srt',
    ];
    for (final ext in ignoredExt) {
      if (lowerUrl.contains('$ext?') || lowerUrl.endsWith(ext)) {
        return false;
      }
    }

    if (lowerMime.startsWith('video/') ||
        lowerMime.contains('mpegurl') ||
        lowerMime.contains('mp2t')) {
      return true;
    }

    return lowerUrl.contains('.mp4') ||
        lowerUrl.contains('.m3u8') ||
        lowerUrl.contains('.mov') ||
        lowerUrl.contains('.webm') ||
        lowerUrl.contains('mime=video') ||
        lowerUrl.contains('videoplayback');
  }

  static String detectStreamType(String url, {String? mimeType}) {
    final lower = '${url.toLowerCase()} ${(mimeType ?? '').toLowerCase()}';
    if (lower.contains('.m3u8') || lower.contains('mpegurl')) return 'HLS';
    if (lower.contains('.webm')) return 'WEBM';
    if (lower.contains('.mov')) return 'MOV';
    return 'MP4';
  }

  static String extractReadableTitle(String url, {String? pageTitle}) {
    final cleanPage = (pageTitle ?? '').trim();
    if (cleanPage.isNotEmpty) {
      return cleanPage.length > 65
          ? '${cleanPage.substring(0, 65)}...'
          : cleanPage;
    }
    final uri = Uri.tryParse(url);
    if (uri != null && uri.pathSegments.isNotEmpty) {
      final last = uri.pathSegments.last;
      if (last.isNotEmpty) return last;
    }
    return 'Video bắt được từ web';
  }

  static String normalizeBrowserAddress(String input) {
    final trimmed = input.trim();
    if (trimmed.isEmpty) {
      return Uri.https("google.com", "/").toString();
    }
    if (trimmed.startsWith("http:") || trimmed.startsWith("https:")) {
      return trimmed;
    }
    if (trimmed.contains(".") && !trimmed.contains(" ")) {
      return Uri(scheme: "https", host: trimmed).toString();
    }
    return Uri.https("google.com", "/search", {"q": trimmed}).toString();
  }

  static const String jsVideoDetectorScript = r'''
    (function() {
      var found = [];
      var seen = {};
      function add(u) {
        if (!u || typeof u !== 'string') return;
        if (u.indexOf('blob:') === 0 || u.indexOf('data:') === 0) return;
        if (seen[u]) return;
        seen[u] = true;
        found.push(u);
      }
      var videos = document.querySelectorAll('video');
      for (var i = 0; i < videos.length; i++) {
        add(videos[i].currentSrc);
        add(videos[i].src);
        var sources = videos[i].querySelectorAll('source');
        for (var j = 0; j < sources.length; j++) {
          add(sources[j].src);
        }
      }
      return JSON.stringify(found);
    })();
  ''';

  static SniffedVideoItem buildItem({
    required String videoUrl,
    required String pageUrl,
    String? pageTitle,
    String? mimeType,
  }) {
    return SniffedVideoItem(
      videoUrl: videoUrl,
      pageUrl: pageUrl,
      pageTitle: extractReadableTitle(videoUrl, pageTitle: pageTitle),
      formatLabel: detectStreamType(videoUrl, mimeType: mimeType),
      detectedAt: DateTime.now(),
    );
  }
}
