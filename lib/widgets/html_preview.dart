import 'package:flutter/widgets.dart';

import 'html_preview_io.dart' if (dart.library.html) 'html_preview_web.dart'
    as impl;

/// Live preview of [html] painted by the platform browser engine — a WebView
/// on Android/iOS and an `<iframe>` on the web build — so CSS, animations and
/// `<video>` play the way they would in a browser.
class HtmlPreview extends StatelessWidget {
  const HtmlPreview({super.key, required this.html});

  final String html;

  @override
  Widget build(BuildContext context) => impl.buildHtmlPreview(html);
}
