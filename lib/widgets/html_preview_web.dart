// ignore_for_file: avoid_web_libraries_in_flutter, deprecated_member_use
import 'dart:html' as html;
import 'dart:ui_web' as ui_web;

import 'package:flutter/widgets.dart';

import '../services/html_document.dart';

int _views = 0;

/// Browsers already ship a browser: the HTML goes into an `<iframe>` so the
/// page renders, animates and plays media exactly as the hosted page would.
Widget buildHtmlPreview(String html) => _HtmlFrame(html: html);

class _HtmlFrame extends StatefulWidget {
  const _HtmlFrame({required this.html});
  final String html;

  @override
  State<_HtmlFrame> createState() => _HtmlFrameState();
}

class _HtmlFrameState extends State<_HtmlFrame> {
  late final String _viewType = 'amkyaw-html-preview-${_views++}';
  late final html.IFrameElement _frame = html.IFrameElement()
    ..setAttribute('allow', 'autoplay; encrypted-media; fullscreen')
    ..style.border = 'none'
    ..style.width = '100%'
    ..style.height = '100%'
    ..style.backgroundColor = '#0A0F1A'
    ..setAttribute('srcdoc', browserDocument(widget.html));

  @override
  void initState() {
    super.initState();
    ui_web.platformViewRegistry
        .registerViewFactory(_viewType, (int _) => _frame);
  }

  @override
  void didUpdateWidget(covariant _HtmlFrame oldWidget) {
    super.didUpdateWidget(oldWidget);
    if (oldWidget.html != widget.html) {
      _frame.setAttribute('srcdoc', browserDocument(widget.html));
    }
  }

  @override
  Widget build(BuildContext context) => HtmlElementView(viewType: _viewType);
}
