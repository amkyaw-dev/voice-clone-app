import 'dart:io';

import 'package:permission_handler/permission_handler.dart';

/// Native Android permission prompts. Every call degrades to `false` when the
/// platform has no permission model (desktop/tests) so the UI stays testable.
Future<bool> requestNotificationPermission() async {
  if (!Platform.isAndroid && !Platform.isIOS) return false;
  try {
    if (await Permission.notification.isGranted) return true;
    final PermissionStatus status = await Permission.notification.request();
    return status.isGranted;
  } catch (_) {
    return false;
  }
}

Future<bool> requestStoragePermission() async {
  if (!Platform.isAndroid && !Platform.isIOS) return false;
  try {
    if (await Permission.storage.isGranted) return true;
    final PermissionStatus storage = await Permission.storage.request();
    if (storage.isGranted) return true;

    // Android 13+: legacy storage is gone, media permissions are the
    // equivalent the user can actually grant.
    if (await Permission.videos.isGranted || await Permission.audio.isGranted) {
      return true;
    }
    final PermissionStatus videos = await Permission.videos.request();
    if (videos.isGranted) return true;
    final PermissionStatus audio = await Permission.audio.request();
    return audio.isGranted;
  } catch (_) {
    return false;
  }
}

Future<bool> checkNotificationPermission() async {
  if (!Platform.isAndroid && !Platform.isIOS) return false;
  try {
    return await Permission.notification.isGranted;
  } catch (_) {
    return false;
  }
}

Future<bool> checkStoragePermission() async {
  if (!Platform.isAndroid && !Platform.isIOS) return false;
  try {
    if (await Permission.storage.isGranted) return true;
    return await Permission.videos.isGranted ||
        await Permission.audio.isGranted;
  } catch (_) {
    return false;
  }
}

Future<bool> requestMicrophonePermission() async {
  if (!Platform.isAndroid && !Platform.isIOS) return false;
  try {
    if (await Permission.microphone.isGranted) return true;
    final PermissionStatus status = await Permission.microphone.request();
    return status.isGranted;
  } catch (_) {
    return false;
  }
}

Future<bool> checkMicrophonePermission() async {
  if (!Platform.isAndroid && !Platform.isIOS) return false;
  try {
    return await Permission.microphone.isGranted;
  } catch (_) {
    return false;
  }
}
