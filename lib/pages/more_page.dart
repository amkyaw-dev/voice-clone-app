import 'package:flutter/material.dart';

import '../state.dart';
import '../theme.dart';
import '../widgets/ant_background.dart';
import 'settings_page.dart';

class MorePage extends StatelessWidget {
  const MorePage({super.key, required this.state});
  final StudioState state;

  @override
  Widget build(BuildContext context) {
    return ListView(
      padding: const EdgeInsets.only(bottom: 8),
      children: [
        PageHeader(
          title: state.t('more.title'),
          actions: [RoundIconButton(icon: Icons.search_rounded, onTap: () {})],
        ),
        _Row(
          icon: Icons.folder_outlined,
          title: state.t('more.projects'),
          onTap: () => _open(context, 'Projects', 'No projects yet. Create one from the Home screen.'),
        ),
        _Row(
          icon: Icons.tune_rounded,
          title: state.t('more.settings'),
          onTap: () => Navigator.of(context).push(
            MaterialPageRoute<void>(builder: (_) => SettingsPage(state: state)),
          ),
        ),
        _Row(
          icon: Icons.help_outline_rounded,
          title: state.t('more.docs'),
          onTap: () => _open(context, 'Help & Docs',
              'Nara Mini v1 (Apache 2.0) · Myanmar TTS (CC0) · OpenVoice'),
        ),
        _Row(
          icon: Icons.info_outline_rounded,
          title: state.t('more.about'),
          onTap: () => _open(context, 'About', 'Amkyaw AI Studio\nMyanmar voice studio — TTS, voice cloning and video tools.'),
        ),
      ],
    );
  }

  void _open(BuildContext context, String title, String body) {
    Navigator.of(context).push(
      MaterialPageRoute<void>(
        builder: (_) => Scaffold(
          appBar: AppBar(
            backgroundColor: C.bg,
            title: Text(title, style: const TextStyle(fontSize: 22, fontWeight: FontWeight.w700)),
          ),
          body: Stack(
            children: [
              const Positioned.fill(
                child: IgnorePointer(child: AntBackground(count: 5)),
              ),
              Padding(
                padding: const EdgeInsets.all(20),
                child: Text(body, style: const TextStyle(color: C.muted, height: 1.6)),
              ),
            ],
          ),
        ),
      ),
    );
  }
}

class _Row extends StatelessWidget {
  const _Row({required this.icon, required this.title, required this.onTap});
  final IconData icon;
  final String title;
  final VoidCallback onTap;

  @override
  Widget build(BuildContext context) {
    return Padding(
      padding: const EdgeInsets.fromLTRB(16, 0, 16, 12),
      child: StudioCard(
        onTap: onTap,
        padding: const EdgeInsets.symmetric(horizontal: 16, vertical: 16),
        radius: 22,
        child: Row(
          children: [
            Icon(icon, size: 20, color: C.text),
            const SizedBox(width: 14),
            Expanded(
              child: Text(title, style: const TextStyle(fontSize: 15, fontWeight: FontWeight.w600)),
            ),
            const Icon(Icons.chevron_right_rounded, color: C.muted),
          ],
        ),
      ),
    );
  }
}
