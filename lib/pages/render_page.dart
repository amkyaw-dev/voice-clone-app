import 'package:flutter/material.dart';

import '../services/html_snippet.dart';
import '../state.dart';
import '../widgets/html_preview.dart';
import '../theme.dart';
import '../widgets/ant_background.dart';

class RenderPage extends StatefulWidget {
  const RenderPage({super.key, required this.state});
  final StudioState state;

  @override
  State<RenderPage> createState() => _RenderPageState();
}

class _RenderPageState extends State<RenderPage> {
  late final TextEditingController _url =
      TextEditingController(text: widget.state.renderUrl);
  final GlobalKey _previewKey = GlobalKey();

  @override
  void dispose() {
    _url.dispose();
    super.dispose();
  }

  Future<void> _editHtml() async {
    final String? html = await showDialog<String>(
      context: context,
      builder: (BuildContext context) =>
          _HtmlEditorDialog(initial: widget.state.htmlCode),
    );
    if (html != null) widget.state.setHtml(html);
  }

  Future<void> _openPreview() async {
    final StudioState state = widget.state;
    final String emptyHint = state.renderSource == 1
        ? state.renderUrl.trim().isEmpty
            ? 'URL ထည့်ပြီး render လုပ်ပါ'
            : 'URL Import — loading…'
        : 'HTML မထည့်ရသေးပါ';
    await showModalBottomSheet<void>(
      context: context,
      isScrollControlled: true,
      backgroundColor: C.card,
      shape: const RoundedRectangleBorder(
        borderRadius: BorderRadius.vertical(top: Radius.circular(28)),
      ),
      builder: (BuildContext context) => SafeArea(
        child: Padding(
          padding: const EdgeInsets.fromLTRB(16, 10, 16, 16),
          child: Column(
            mainAxisSize: MainAxisSize.min,
            children: [
              Row(
                children: [
                  const Text('Preview',
                      style:
                          TextStyle(fontSize: 16, fontWeight: FontWeight.w700)),
                  const Spacer(),
                  RoundIconButton(
                    icon: Icons.close_rounded,
                    onTap: () => Navigator.pop(context),
                  ),
                ],
              ),
              const SizedBox(height: 10),
              Flexible(
                child: SingleChildScrollView(
                  child: _SlidePreview(
                    html: state.htmlCode,
                    emptyHint: emptyHint,
                    width: 300,
                  ),
                ),
              ),
              const SizedBox(height: 12),
              PillButton(
                label: state.rendering ? 'Rendering…' : state.t('render.run'),
                busy: state.rendering,
                onTap: () {
                  Navigator.pop(context);
                  state.runRender(this.context, _previewKey);
                },
              ),
            ],
          ),
        ),
      ),
    );
  }

  Future<void> _renderSettings() async {
    final StudioState s = widget.state;
    await showModalBottomSheet<void>(
      context: context,
      backgroundColor: C.card,
      shape: const RoundedRectangleBorder(
        borderRadius: BorderRadius.vertical(top: Radius.circular(28)),
      ),
      builder: (BuildContext context) => Padding(
        padding: const EdgeInsets.fromLTRB(20, 20, 20, 32),
        child: StatefulBuilder(
          builder: (BuildContext context, StateSetter setSheet) => Column(
            mainAxisSize: MainAxisSize.min,
            crossAxisAlignment: CrossAxisAlignment.start,
            children: <Widget>[
              Text('Render settings',
                  style: TextStyle(fontSize: 16, fontWeight: FontWeight.w700)),
              const SizedBox(height: 16),
              Text('Resolution',
                  style: TextStyle(fontSize: 12, color: C.muted)),
              const SizedBox(height: 8),
              Wrap(
                spacing: 8,
                children: <Widget>[
                  for (final String r in <String>['720 × 1280', '1080 × 1920'])
                    _Chip(
                      label: r,
                      active: s.renderResolution == r,
                      onTap: () {
                        s.setRenderResolution(r);
                        setSheet(() {});
                      },
                    ),
                ],
              ),
              const SizedBox(height: 16),
              Text('FPS', style: TextStyle(fontSize: 12, color: C.muted)),
              const SizedBox(height: 8),
              Wrap(
                spacing: 8,
                children: <Widget>[
                  for (final int f in <int>[24, 30, 60])
                    _Chip(
                      label: '$f',
                      active: s.renderFps == f,
                      onTap: () {
                        s.setRenderFps(f);
                        setSheet(() {});
                      },
                    ),
                ],
              ),
              const SizedBox(height: 16),
              Text('Duration', style: TextStyle(fontSize: 12, color: C.muted)),
              const SizedBox(height: 8),
              Wrap(
                spacing: 8,
                children: <Widget>[
                  for (final int d in <int>[15, 30, 70])
                    _Chip(
                      label: '${d}s',
                      active: s.renderSeconds == d,
                      onTap: () {
                        s.setRenderSeconds(d);
                        setSheet(() {});
                      },
                    ),
                ],
              ),
            ],
          ),
        ),
      ),
    );
  }

  @override
  Widget build(BuildContext context) {
    final StudioState state = widget.state;
    return Scaffold(
      appBar: AppBar(
        backgroundColor: C.bg,
        title: Text(state.t('render.title'),
            style: const TextStyle(fontSize: 24, fontWeight: FontWeight.w700)),
        actions: [
          Padding(
            padding: const EdgeInsets.only(right: 16),
            child: RoundIconButton(
              icon: Icons.settings_rounded,
              onTap: _renderSettings,
            ),
          ),
        ],
      ),
      body: Stack(
        children: [
          const Positioned.fill(
            child: IgnorePointer(child: AntBackground(count: 6)),
          ),
          AnimatedBuilder(
            animation: state,
            builder: (BuildContext context, Widget? _) {
              return ListView(
                padding: const EdgeInsets.symmetric(horizontal: 16),
                children: [
                  Container(
                    height: 48,
                    decoration: BoxDecoration(
                      color: C.card,
                      borderRadius: BorderRadius.circular(999),
                      border: Border.all(color: C.stroke),
                    ),
                    child: Row(
                      children: [
                        Expanded(
                            child: _Segment(
                                active: state.renderSource == 0,
                                label: state.t('render.html'),
                                onTap: () => state.setRenderSource(0))),
                        Expanded(
                            child: _Segment(
                                active: state.renderSource == 1,
                                label: state.t('render.url'),
                                onTap: () => state.setRenderSource(1))),
                      ],
                    ),
                  ),
                  const SizedBox(height: 16),
                  if (state.renderSource == 0)
                    StudioCard(
                      onTap: _editHtml,
                      padding: const EdgeInsets.all(16),
                      radius: 24,
                      child: Column(
                        crossAxisAlignment: CrossAxisAlignment.start,
                        children: [
                          Row(
                            children: [
                              Icon(Icons.code_rounded, size: 18, color: C.text),
                              const SizedBox(width: 8),
                              Expanded(
                                child: Text(
                                    state.htmlFileName ??
                                        state.t('render.html'),
                                    maxLines: 1,
                                    overflow: TextOverflow.ellipsis,
                                    style: const TextStyle(
                                        fontSize: 14,
                                        fontWeight: FontWeight.w600)),
                              ),
                              IconButton(
                                icon: Icon(Icons.file_open_rounded,
                                    size: 18, color: C.muted),
                                tooltip: 'Pick HTML file',
                                onPressed: () => state.pickHtmlFile(),
                              ),
                              Icon(Icons.edit_rounded,
                                  size: 18, color: C.muted),
                            ],
                          ),
                          const SizedBox(height: 10),
                          Text(
                            state.htmlCode.isEmpty
                                ? 'No HTML yet — tap to edit or pick a file.'
                                : state.htmlCode,
                            maxLines: 4,
                            overflow: TextOverflow.ellipsis,
                            style: TextStyle(
                                fontSize: 12, color: C.muted, height: 1.5),
                          ),
                        ],
                      ),
                    )
                  else
                    StudioCard(
                      padding: const EdgeInsets.symmetric(
                          horizontal: 14, vertical: 4),
                      radius: 20,
                      child: TextField(
                        controller: _url,
                        onChanged: state.setRenderUrl,
                        keyboardType: TextInputType.url,
                        style: const TextStyle(fontSize: 14),
                        decoration: InputDecoration(
                          hintText: 'https://',
                          filled: false,
                          border: InputBorder.none,
                          contentPadding:
                              const EdgeInsets.symmetric(vertical: 14),
                        ),
                      ),
                    ),
                  const SizedBox(height: 14),
                  GestureDetector(
                    onTap: _openPreview,
                    behavior: HitTestBehavior.opaque,
                    child: _SlidePreview(
                      html: state.htmlCode,
                      captureKey: _previewKey,
                      emptyHint: state.renderSource == 1
                          ? state.renderUrl.trim().isEmpty
                              ? 'URL ထည့်ပြီး render လုပ်ပါ'
                              : 'URL Import — loading…'
                          : 'HTML မထည့်ရသေးပါ',
                    ),
                  ),
                  const SizedBox(height: 8),
                  Center(
                    child: TextButton.icon(
                      onPressed: _openPreview,
                      icon: const Icon(Icons.zoom_in_rounded, size: 16),
                      label: const Text('Preview sheet',
                          style: TextStyle(fontSize: 12)),
                    ),
                  ),
                  const SizedBox(height: 14),
                  StudioCard(
                    padding: const EdgeInsets.fromLTRB(16, 6, 8, 12),
                    radius: 22,
                    child: Column(
                      crossAxisAlignment: CrossAxisAlignment.start,
                      children: [
                        Text('Soundtrack',
                            style:
                                TextStyle(fontSize: 12, color: C.muted)),
                        const SizedBox(height: 8),
                        Wrap(
                          spacing: 8,
                          children: <Widget>[
                            _Chip(
                              label: 'Silent',
                              active: state.renderAudioSource == 0,
                              onTap: () =>
                                  state.setRenderAudioSource(0),
                            ),
                            _Chip(
                              label: 'Generated Voice',
                              active: state.renderAudioSource == 1,
                              onTap: () =>
                                  state.setRenderAudioSource(1),
                            ),
                            _Chip(
                              label: 'Clone Voice',
                              active: state.renderAudioSource == 2,
                              onTap: () =>
                                  state.setRenderAudioSource(2),
                            ),
                          ],
                        ),
                      ],
                    ),
                  ),
                  const SizedBox(height: 14),
                  Row(
                    children: [
                      Expanded(
                          child: _StatCard(
                              icon: Icons.desktop_windows_rounded,
                              value: state.renderResolution,
                              label: state.t('render.resolution'))),
                      const SizedBox(width: 10),
                      Expanded(
                          child: _StatCard(
                              icon: Icons.layers_rounded,
                              value: '${state.renderFps} FPS',
                              label: state.t('render.fps'))),
                      const SizedBox(width: 10),
                      Expanded(
                          child: _StatCard(
                              icon: Icons.timer_outlined,
                              value: '${state.renderSeconds} s',
                              label: state.t('render.duration'))),
                    ],
                  ),
                  const SizedBox(height: 18),
                  if (state.rendering)
                    Padding(
                      padding: const EdgeInsets.only(bottom: 12),
                      child: ClipRRect(
                        borderRadius: BorderRadius.circular(999),
                        child: LinearProgressIndicator(
                          value: null,
                          minHeight: 6,
                          backgroundColor: C.cardHigh,
                          color: C.ocean,
                        ),
                      ),
                    ),
                  if (state.renderNote != null)
                    Padding(
                      padding: const EdgeInsets.only(bottom: 8),
                      child: Text(
                        state.renderNote!,
                        style:
                            TextStyle(fontSize: 12, color: C.muted, height: 1.5),
                      ),
                    ),
                  if (state.renderError != null)
                    Padding(
                      padding: const EdgeInsets.only(bottom: 12),
                      child: Text(
                        state.renderError!,
                        style: TextStyle(
                            fontSize: 12,
                            color: const Color(0xFFFF6B6B),
                            height: 1.5),
                      ),
                    ),
                  if (state.rendered && state.renderPath != null)
                    Padding(
                      padding: const EdgeInsets.only(bottom: 12),
                      child: Row(
                        children: [
                          Icon(Icons.check_circle_rounded,
                              color: C.ocean, size: 20),
                          const SizedBox(width: 8),
                          Expanded(
                            child: Text(
                              'MP4 အသင့်ဖြစ်ပါပြီ — Recent Projects တွင် ကြည့်နိုင်သည်။',
                              style: TextStyle(
                                  fontSize: 13, color: C.text, height: 1.4),
                            ),
                          ),
                        ],
                      ),
                    ),
                  PillButton(
                    label: state.rendering
                        ? 'Rendering…'
                        : state.t('render.run'),
                    busy: state.rendering,
                    onTap: () => state.runRender(context, _previewKey),
                  ),
                  const SizedBox(height: 12),
                ],
              );
            },
          ),
        ],
      ),
    );
  }
}

class _Chip extends StatelessWidget {
  const _Chip({required this.label, required this.active, required this.onTap});
  final String label;
  final bool active;
  final VoidCallback onTap;

  @override
  Widget build(BuildContext context) {
    return GestureDetector(
      onTap: onTap,
      child: Container(
        padding: const EdgeInsets.symmetric(horizontal: 16, vertical: 9),
        decoration: BoxDecoration(
          color: active ? C.text : C.cardHigh,
          borderRadius: BorderRadius.circular(999),
        ),
        child: Text(
          label,
          style: TextStyle(
            fontSize: 13,
            fontWeight: FontWeight.w600,
            color: active ? C.bg : C.text,
          ),
        ),
      ),
    );
  }
}

class _Segment extends StatelessWidget {
  const _Segment(
      {required this.active, required this.label, required this.onTap});
  final bool active;
  final String label;
  final VoidCallback onTap;

  @override
  Widget build(BuildContext context) {
    return GestureDetector(
      onTap: onTap,
      child: AnimatedContainer(
        duration: const Duration(milliseconds: 200),
        curve: Curves.easeOutCubic,
        margin: const EdgeInsets.all(4),
        alignment: Alignment.center,
        decoration: BoxDecoration(
          color: active ? C.text : Colors.transparent,
          borderRadius: BorderRadius.circular(999),
        ),
        child: Text(label,
            style: TextStyle(
                fontSize: 14,
                fontWeight: FontWeight.w600,
                color: active ? C.bg : C.muted)),
      ),
    );
  }
}

class _StatCard extends StatelessWidget {
  const _StatCard(
      {required this.icon, required this.value, required this.label});
  final IconData icon;
  final String value;
  final String label;

  @override
  Widget build(BuildContext context) {
    return StudioCard(
      padding: const EdgeInsets.all(12),
      radius: 20,
      child: Column(
        crossAxisAlignment: CrossAxisAlignment.start,
        children: [
          Icon(icon, size: 20, color: C.text),
          const SizedBox(height: 10),
          Text(value,
              style:
                  const TextStyle(fontSize: 13, fontWeight: FontWeight.w700)),
          const SizedBox(height: 2),
          Text(label, style: TextStyle(fontSize: 11, color: C.muted)),
        ],
      ),
    );
  }
}

class _SlidePreview extends StatelessWidget {
  const _SlidePreview({
    required this.html,
    required this.emptyHint,
    this.width = 240,
    this.captureKey,
  });

  final String html;
  final String emptyHint;

  /// Design width; height and padding follow the 9:16 portrait ratio.
  final double width;

  /// Marks the Flutter-rendered slide the MP4 renderer captures. It is painted
  /// underneath the live browser preview (a WebView's pixels are not part of
  /// Flutter's layer tree), so the capture also works without a WebView.
  final GlobalKey? captureKey;

  @override
  Widget build(BuildContext context) {
    final bool empty = html.trim().isEmpty;
    final double unit = width / 240;
    return Center(
      child: ClipRRect(
        borderRadius: BorderRadius.circular(24),
        child: Container(
          width: width,
          height: 426.7 * unit,
          color: const Color(0xFF0A0F1A),
          child: empty
              ? Center(
                  child: Text(
                    emptyHint,
                    textAlign: TextAlign.center,
                    style: TextStyle(
                        fontSize: 13 * unit, color: C.muted, height: 1.5),
                  ),
                )
              : Stack(
                  fit: StackFit.expand,
                  children: <Widget>[
                    if (captureKey != null)
                      RepaintBoundary(
                        key: captureKey,
                        child: _CaptureSlide(html: html, unit: unit),
                      ),
                    HtmlPreview(html: html),
                  ],
                ),
        ),
      ),
    );
  }
}

/// Text-rendered slide used when no browser view can be captured.
class _CaptureSlide extends StatelessWidget {
  const _CaptureSlide({required this.html, required this.unit});

  final String html;
  final double unit;

  @override
  Widget build(BuildContext context) {
    return Container(
      decoration: const BoxDecoration(
        gradient: LinearGradient(
          begin: Alignment.topCenter,
          end: Alignment.bottomCenter,
          colors: [Color(0xFF101826), Color(0xFF0A0F1A)],
        ),
      ),
      padding: EdgeInsets.all(22 * unit),
      child: FittedBox(
        fit: BoxFit.scaleDown,
        child: SizedBox(width: 196 * unit, child: HtmlSnippetView(html)),
      ),
    );
  }
}


/// HTML editor dialog. It owns its [TextEditingController] so the field can
/// still rebuild during the dialog's exit animation.
class _HtmlEditorDialog extends StatefulWidget {
  const _HtmlEditorDialog({required this.initial});

  final String initial;

  @override
  State<_HtmlEditorDialog> createState() => _HtmlEditorDialogState();
}

class _HtmlEditorDialogState extends State<_HtmlEditorDialog> {
  late final TextEditingController _controller =
      TextEditingController(text: widget.initial);

  @override
  void dispose() {
    _controller.dispose();
    super.dispose();
  }

  @override
  Widget build(BuildContext context) {
    return AlertDialog(
      title: const Text('HTML'),
      content: SizedBox(
        width: 320,
        child: TextField(
          controller: _controller,
          maxLines: 10,
          style: const TextStyle(fontSize: 12),
          decoration: const InputDecoration(border: OutlineInputBorder()),
        ),
      ),
      actions: <Widget>[
        TextButton(
          onPressed: () => Navigator.pop(context),
          child: const Text('Cancel'),
        ),
        TextButton(
          onPressed: () => Navigator.pop(context, _controller.text),
          child: const Text('Save'),
        ),
      ],
    );
  }
}
