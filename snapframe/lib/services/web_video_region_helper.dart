import 'dart:convert';
import 'dart:ui';
import 'package:flutter_inappwebview/flutter_inappwebview.dart';

class WebVideoRegionHelper {
  static const String _jsDetectActiveVideoRect = '''
(function() {
  var videos = Array.from(document.querySelectorAll('video'));
  var best = null;
  var bestArea = 0;
  for (var i = 0; i < videos.length; i++) {
    var v = videos[i];
    if (v.webkitDisplayingFullscreen) { best = v; break; }
    var r = v.getBoundingClientRect();
    var area = r.width * r.height;
    if (r.width > 40 && r.height > 40 && area > bestArea) {
      bestArea = area;
      best = v;
    }
  }
  if (!best) return '';
  var rect = best.getBoundingClientRect();
  var vw = best.videoWidth || rect.width;
  var vh = best.videoHeight || rect.height;
  var isFs = !!(best.webkitDisplayingFullscreen || document.fullscreenElement || document.webkitFullscreenElement);
  var cx = rect.left, cy = rect.top, cw = rect.width, ch = rect.height;
  if (vw > 0 && vh > 0 && cw > 0 && ch > 0) {
    var vRatio = vw / vh;
    var bRatio = cw / ch;
    if (Math.abs(vRatio - bRatio) > 0.02) {
      if (vRatio > bRatio) {
        var realH = cw / vRatio;
        cy += (ch - realH) / 2;
        ch = realH;
      } else {
        var realW = ch * vRatio;
        cx += (cw - realW) / 2;
        cw = realW;
      }
    }
  }
  return JSON.stringify({
    x: cx, y: cy, w: cw, h: ch,
    vpW: window.innerWidth, vpH: window.innerHeight,
    vw: vw, vh: vh, isFs: isFs
  });
})();
''';

  static Future<Rect?> detectVideoScreenRect({
    required InAppWebViewController? controller,
    required Rect webViewGlobalRect,
    required Size fullScreenSize,
  }) async {
    if (controller == null) return null;
    try {
      final raw = await controller.evaluateJavascript(source: _jsDetectActiveVideoRect);
      if (raw is! String || raw.isEmpty) return null;
      final data = jsonDecode(raw) as Map<String, dynamic>;
      final isFs = data['isFs'] == true;
      final vw = (data['vw'] as num?)?.toDouble() ?? 0;
      final vh = (data['vh'] as num?)?.toDouble() ?? 0;

      if (isFs && vw > 0 && vh > 0 && fullScreenSize.width > 0 && fullScreenSize.height > 0) {
        final vRatio = vw / vh;
        final sRatio = fullScreenSize.width / fullScreenSize.height;
        if (vRatio > sRatio) {
          final realH = fullScreenSize.width / vRatio;
          return Rect.fromLTWH(0, (fullScreenSize.height - realH) / 2, fullScreenSize.width, realH);
        } else {
          final realW = fullScreenSize.height * vRatio;
          return Rect.fromLTWH((fullScreenSize.width - realW) / 2, 0, realW, fullScreenSize.height);
        }
      }

      final vpW = (data['vpW'] as num?)?.toDouble() ?? 0;
      final vpH = (data['vpH'] as num?)?.toDouble() ?? 0;
      if (vpW <= 0 || vpH <= 0) return null;

      final scaleX = webViewGlobalRect.width / vpW;
      final scaleY = webViewGlobalRect.height / vpH;
      final left = webViewGlobalRect.left + ((data['x'] as num).toDouble() * scaleX);
      final top = webViewGlobalRect.top + ((data['y'] as num).toDouble() * scaleY);
      final width = (data['w'] as num).toDouble() * scaleX;
      final height = (data['h'] as num).toDouble() * scaleY;
      if (width < 40 || height < 40) return null;
      return Rect.fromLTWH(left, top, width, height);
    } catch (_) {
      return null;
    }
  }
}
