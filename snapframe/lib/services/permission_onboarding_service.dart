import 'dart:io';
import 'package:flutter/services.dart';
import 'package:path_provider/path_provider.dart';

class PermissionOnboardingService {
  static const MethodChannel _recChannel = MethodChannel('com.snapframe/screen_recorder');

  static Future<File> _flagFile() async {
    final dir = await getApplicationSupportDirectory();
    return File('${dir.path}/.permissions_onboarded_v1');
  }

  static Future<bool> isCompleted() async {
    try {
      final f = await _flagFile();
      return await f.exists();
    } catch (_) {
      return true;
    }
  }

  static Future<void> markCompleted() async {
    try {
      final f = await _flagFile();
      await f.parent.create(recursive: true);
      await f.writeAsString('done');
    } catch (_) {}
  }

  static Future<bool> hasPhotoPermission() async {
    if (!Platform.isIOS) return true;
    try {
      return await _recChannel.invokeMethod<bool>('hasPhotoPerm') ?? false;
    } catch (_) {
      return false;
    }
  }

  static Future<bool> requestPhotoPermission() async {
    if (!Platform.isIOS) return true;
    try {
      return await _recChannel.invokeMethod<bool>('requestPhotoPerm') ?? false;
    } catch (_) {
      return false;
    }
  }

  static Future<bool> hasScreenRecordPermission() async {
    if (Platform.isIOS) return false;
    if (!Platform.isAndroid) return true;
    try {
      return await _recChannel.invokeMethod<bool>('hasScreenPerm') ?? false;
    } catch (_) {
      return false;
    }
  }

  static Future<bool> requestScreenRecordPermission() async {
    if (!Platform.isIOS && !Platform.isAndroid) return true;
    try {
      return await _recChannel.invokeMethod<bool>('requestPermission') ?? false;
    } catch (_) {
      return false;
    }
  }
}
