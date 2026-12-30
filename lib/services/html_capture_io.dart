import 'dart:io' show Platform;
import 'dart:typed_data';

import 'package:flutter/services.dart';

const MethodChannel _channel = MethodChannel('amkyaw/system');

Future<Uint8List?> captureBrowserPng() async {
  if (!Platform.isAndroid) return null;
  try {
    return await _channel.invokeMethod<Uint8List>('captureWebView');
  } catch (_) {
    return null;
  }
}
