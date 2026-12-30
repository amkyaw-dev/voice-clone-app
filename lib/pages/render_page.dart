import 'package:flutter/material.dart';

import '../state.dart';
import '../theme.dart';
import '../widgets/ant_background.dart';

class RenderPage extends StatelessWidget {
  const RenderPage({super.key, required this.state});
  final StudioState state;

  @override
  Widget build(BuildContext context) {
    return Scaffold(
      appBar: AppBar(
        backgroundColor: C.bg,
        title: Text(state.t('render.title'),
            style: const TextStyle(fontSize: 24, fontWeight: FontWeight.w700)),
        actions: [
          Padding(
            padding: const EdgeInsets.only(right: 16),
            child: RoundIconButton(icon: Icons.settings_rounded, onTap: () {}),
          ),
        ],
      ),
      body: Stack(
        children: [
          const Positioned.fill(
            child: IgnorePointer(child: AntBackground(count: 6)),
          ),
          ListView(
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
                Expanded(child: _Segment(active: state.renderSource == 0, label: state.t('render.html'), onTap: () => state.setRenderSource(0))),
                Expanded(child: _Segment(active: state.renderSource == 1, label: state.t('render.url'), onTap: () => state.setRenderSource(1))),
              ],
            ),
          ),
          const SizedBox(height: 16),
          StudioCard(
            padding: const EdgeInsets.all(16),
            radius: 24,
            child: Column(
              crossAxisAlignment: CrossAxisAlignment.start,
              children: [
                Row(
                  children: [
                    const Icon(Icons.code_rounded, size: 18, color: C.text),
                    const SizedBox(width: 8),
                    Expanded(
                      child: Text(
                          state.htmlFileName ?? state.t('render.html'),
                          maxLines: 1,
                          overflow: TextOverflow.ellipsis,
                          style: const TextStyle(fontSize: 14, fontWeight: FontWeight.w600)),
                    ),
                    IconButton(
                      icon: const Icon(Icons.file_open_rounded, size: 18, color: C.muted),
                      tooltip: 'Pick HTML file',
                      onPressed: () => state.pickHtmlFile(),
                    ),
                    const Icon(Icons.chevron_right_rounded, color: C.muted),
                  ],
                ),
                const SizedBox(height: 10),
                Text(
                  state.renderSource == 0 ? state.htmlCode : 'https://example.com',
                  maxLines: 4,
                  overflow: TextOverflow.ellipsis,
                  style: const TextStyle(fontSize: 12, color: C.muted, height: 1.5),
                ),
              ],
            ),
          ),
          const SizedBox(height: 14),
          Row(
            children: [
              Expanded(child: _StatCard(icon: Icons.desktop_windows_rounded, value: '1080 × 1920', label: state.t('render.resolution'))),
              const SizedBox(width: 10),
              Expanded(child: _StatCard(icon: Icons.layers_rounded, value: '30 FPS', label: state.t('render.fps'))),
              const SizedBox(width: 10),
              Expanded(child: _StatCard(icon: Icons.timer_outlined, value: '70 s', label: state.t('render.duration'))),
            ],
          ),
          const SizedBox(height: 18),
          if (state.rendering)
            Padding(
              padding: const EdgeInsets.only(bottom: 12),
              child: ClipRRect(
                borderRadius: BorderRadius.circular(999),
                child: LinearProgressIndicator(
                  value: state.renderProgress,
                  minHeight: 6,
                  backgroundColor: C.cardHigh,
                  color: C.ocean,
                ),
              ),
            ),
          PillButton(
            label: state.rendered ? state.t('render.done') : state.t('render.run'),
            busy: state.rendering,
            onTap: state.runRender,
          ),
          const SizedBox(height: 12),
        ],
      ),
        ],
      ),
    );
  }
}

class _Segment extends StatelessWidget {
  const _Segment({required this.active, required this.label, required this.onTap});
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
  const _StatCard({required this.icon, required this.value, required this.label});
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
          Text(value, style: const TextStyle(fontSize: 13, fontWeight: FontWeight.w700)),
          const SizedBox(height: 2),
          Text(label, style: const TextStyle(fontSize: 11, color: C.muted)),
        ],
      ),
    );
  }
}
