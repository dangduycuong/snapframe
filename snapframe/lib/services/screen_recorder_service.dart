import 'dart:io';
import 'package:flutter/services.dart';

class ScreenRecorderService {
  static const MethodChannel _channel = MethodChannel('com.snapframe/screen_recorder');

  static bool get isSupported => Platform.isIOS || Platform.isAndroid;

  static void setFloatingHandlers({
    void Function(bool isRecording, bool isPaused, int seconds)? onStateChanged,
    VoidCallback? onStopRequested,
  }) {
    if (!isSupported) return;
    _channel.setMethodCallHandler((call) async {
      if (call.method == 'onFloatingStateChanged') {
        final args = call.arguments as Map?;
        final rec = args?['isRecording'] == true;
        final paused = args?['isPaused'] == true;
        final sec = (args?['seconds'] as num?)?.toInt() ?? 0;
        onStateChanged?.call(rec, paused, sec);
      } else if (call.method == 'onFloatingStopRequest') {
        onStopRequested?.call();
      }
    });
  }

  static Future<void> startRecording() async {
    await _channel.invokeMethod<bool>('startRecording');
  }

  static Future<bool> togglePause() async {
    return await _channel.invokeMethod<bool>('togglePause') ?? false;
  }

  static Future<File?> stopRecordingAndCrop({
    Rect? videoScreenRect,
    Size? fullScreenSize,
  }) async {
    Map<String, double>? cropNorm;
    if (videoScreenRect != null &&
        fullScreenSize != null &&
        fullScreenSize.width > 0 &&
        fullScreenSize.height > 0) {
      cropNorm = {
        'x': (videoScreenRect.left / fullScreenSize.width).clamp(0.0, 0.95),
        'y': (videoScreenRect.top / fullScreenSize.height).clamp(0.0, 0.95),
        'w': (videoScreenRect.width / fullScreenSize.width).clamp(0.05, 1.0),
        'h': (videoScreenRect.height / fullScreenSize.height).clamp(0.05, 1.0),
      };
    }
    final path = await _channel.invokeMethod<String>(
      'stopRecordingAndCrop',
      {'cropNorm': cropNorm},
    );
    if (path == null || path.isEmpty) return null;
    final file = File(path);
    return await file.exists() ? file : null;
  }

  static Future<void> cancelRecording() async {
    try {
      await _channel.invokeMethod<bool>('cancelRecording');
    } catch (_) {}
  }
}
