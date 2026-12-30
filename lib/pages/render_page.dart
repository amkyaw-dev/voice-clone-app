import 'package:flutter/material.dart';

import '../state.dart';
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

  @override
  void dispose() {
    _url.dispose();
    super.dispose();
  }

  Future<void> _editHtml() async {
    final TextEditingController controller =
        TextEditingController(text: widget.state.htmlCode);
    final bool? ok = await showDialog<bool>(
      context: context,
      builder: (BuildContext context) => AlertDialog(
        title: const Text('HTML'),
        content: SizedBox(
          width: 320,
          child: TextField(
            controller: controller,
            maxLines: 10,
            style: const TextStyle(fontSize: 12),
            decoration: const InputDecoration(border: OutlineInputBorder()),
          ),
        ),
        actions: <Widget>[
          TextButton(
            onPressed: () => Navigator.pop(context, false),
            child: const Text('Cancel'),
          ),
          TextButton(
            onPressed: () => Navigator.pop(context, true),
            child: const Text('Save'),
          ),
        ],
      ),
    );
    if (ok == true) widget.state.setHtml(controller.text);
    controller.dispose();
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
                  if (state.renderError != null)
                    Padding(
                      padding: const EdgeInsets.only(bottom: 12),
                      child: Text(
                        state.renderError!,
                        style: TextStyle(
                            fontSize: 12, color: C.muted, height: 1.5),
                      ),
                    ),
                  PillButton(
                    label: state.t('render.run'),
                    onTap: state.runRender,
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
