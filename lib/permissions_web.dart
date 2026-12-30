// ignore_for_file: avoid_web_libraries_in_flutter, deprecated_member_use
import 'dart:html' as html;

Future<bool> requestNotificationPermission() async {
  try {
    if (html.Notification.permission == 'granted') return true;
    final Object result = await html.Notification.requestPermission();
    return result.toString() == 'granted';
  } catch (_) {
    return false;
  }
}

Future<bool> requestStoragePermission() async {
  // Browsers have no storage permission prompt; the user gesture itself grants it.
  await Future<void>.delayed(const Duration(milliseconds: 120));
  return true;
}

Future<bool> checkNotificationPermission() async {
  try {
    return html.Notification.permission == 'granted';
  } catch (_) {
    return false;
  }
}

Future<bool> checkStoragePermission() async => false;

Future<bool> requestMicrophonePermission() async => true;

Future<bool> checkMicrophonePermission() async => true;
