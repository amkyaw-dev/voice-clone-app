import 'dart:io' show Platform;

import 'package:flutter/material.dart';
import 'package:webview_flutter/webview_flutter.dart';

import '../services/html_document.dart';
import '../services/html_snippet.dart';

/// Android/iOS: the HTML runs in a real WebView. Desktop and tests fall back
/// to the text-only renderer because no browser view is available there.
Widget buildHtmlPreview(String html) {
  if (Platform.isAndroid || Platform.isIOS) return _WebHtml(html: html);
  return _SnippetHtml(html: html);
}

class _WebHtml extends StatefulWidget {
  const _WebHtml({required this.html});
  final String html;

  @override
  State<_WebHtml> createState() => _WebHtmlState();
}

class _WebHtmlState extends State<_WebHtml> {
  late final WebViewController _controller = WebViewController()
    ..setJavaScriptMode(JavaScriptMode.unrestricted)
    ..setBackgroundColor(const Color(0xFF0A0F1A))
    ..loadHtmlString(browserDocument(widget.html));

  @override
  void didUpdateWidget(covariant _WebHtml oldWidget) {
    super.didUpdateWidget(oldWidget);
    if (oldWidget.html != widget.html) {
      _controller.loadHtmlString(browserDocument(widget.html));
    }
  }

  @override
  Widget build(BuildContext context) => WebViewWidget(controller: _controller);
}

class _SnippetHtml extends StatelessWidget {
  const _SnippetHtml({required this.html});
  final String html;

  @override
  Widget build(BuildContext context) {
    return ColoredBox(
      color: const Color(0xFF0A0F1A),
      child: Center(
        child: FittedBox(
          fit: BoxFit.scaleDown,
          child: SizedBox(width: 196, child: HtmlSnippetView(html)),
        ),
      ),
    );
  }
}
