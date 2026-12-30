import 'dart:typed_data';

import 'html_capture_io.dart' if (dart.library.html) 'html_capture_web.dart'
    as impl;

/// PNG of the live browser view (Android WebView) as it is on screen, so the
/// HTML → MP4 renderer can capture what the browser actually painted.
/// Returns null when no browser view is available; callers fall back to a
/// Flutter-layer capture.
Future<Uint8List?> captureBrowserPng() => impl.captureBrowserPng();
