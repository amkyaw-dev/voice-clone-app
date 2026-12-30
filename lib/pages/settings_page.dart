import 'package:flutter/material.dart';
import 'package:flutter/services.dart';

import '../state.dart';
import '../theme.dart';
import '../widgets/ant_background.dart';

class SettingsPage extends StatelessWidget {
  const SettingsPage({super.key, required this.state});
  final StudioState state;

  @override
  Widget build(BuildContext context) {
    return Scaffold(
      appBar: AppBar(
        backgroundColor: Theme.of(context).scaffoldBackgroundColor,
        title: Text(state.t('settings.title'),
            style: const TextStyle(fontSize: 24, fontWeight: FontWeight.w700)),
      ),
      body: Stack(
        children: [
          const Positioned.fill(
            child: IgnorePointer(child: AntBackground(count: 6)),
          ),
          AnimatedBuilder(
        animation: state,
        builder: (context, _) {
          return ListView(
            padding: const EdgeInsets.fromLTRB(16, 4, 16, 28),
            children: [
              _SectionTitle(state.t('settings.section')),
              _ChoiceCard(
                label: state.t('settings.language'),
                icon: Icons.translate_rounded,
                options: [state.t('settings.myanmar'), state.t('settings.english')],
                selectedIndex: state.lang == 'my' ? 0 : 1,
                onSelected: (int i) => state.setLang(i == 0 ? 'my' : 'en'),
              ),
              const SizedBox(height: 10),
              _ChoiceCard(
                label: state.t('settings.nightMode'),
                icon: Icons.dark_mode_outlined,
                options: [state.t('settings.black'), state.t('settings.gray')],
                selectedIndex: state.grayMode ? 1 : 0,
                onSelected: (int i) => state.setGrayMode(i == 1),
              ),
              const SizedBox(height: 10),
              _PermissionCard(state: state),
              const SizedBox(height: 18),
              _SectionTitle(state.t('settings.documents')),
              _NavRow(
                icon: Icons.graphic_eq_rounded,
                title: state.t('settings.nara'),
                onTap: () => _open(context, state.t('settings.nara'),
                    'Kokoro-82M ONNX fine-tune for Myanmar + English.\n\n'
                    'Voices: Shoon · Thazin · Ko Banyar · Htet Myat\n'
                    'Size: ~190 MB per voice (encoder 78 MB + decoder 112 MB)\n'
                    'License: Apache 2.0\n'
                    'Source: huggingface.co/YeeNyunn/nara-mini-v1'),
              ),
              _NavRow(
                icon: Icons.record_voice_over_rounded,
                title: state.t('settings.myanmarTts'),
                onTap: () => _open(context, state.t('settings.myanmarTts'),
                    'StableTTS (DiT + flow matching) with Vocos vocoder.\n\n'
                    'Params: 31M\n'
                    'Files: model_fp16 63 MB · vocos 57 MB · vocab · config\n'
                    'License: CC0 1.0\n'
                    'Source: huggingface.co/freococo/MyanmarTTS'),
              ),
              _NavRow(
                icon: Icons.mic_none_rounded,
                title: state.t('settings.cloneSystem'),
                onTap: () => _open(context, state.t('settings.cloneSystem'),
                    'OpenVoice converter + EN base speaker checkpoints (~292 MB).\n\n'
                    '1. Upload or record a reference clip (max 15 s)\n'
                    '2. Type the Myanmar text\n'
                    '3. Generate Cloned Voice\n\n'
                    'Engine: OpenVoice tone-colour converter.'),
              ),
              _NavRow(
                icon: Icons.palette_outlined,
                title: state.t('settings.uiDesign'),
                onTap: () => _open(context, state.t('settings.uiDesign'),
                    '3 colours only — Black · Gray · Ocean Blue\n\n'
                    'Background #000000, card #151515, hairline #2A2A2A\n'
                    'Radius 28 cards · 999 pills · white primary button\n'
                    'Type: title 32 / card 16 / caption 12\n'
                    'Navigation: floating pill bar with 5 icons'),
              ),
              const SizedBox(height: 18),
              _SectionTitle(state.t('settings.admin')),
              _NavRow(
                icon: Icons.info_outline_rounded,
                title: state.t('settings.appAbout'),
                onTap: () => _open(context, state.t('settings.appAbout'),
                    'Amkyaw AI Studio — Myanmar voice studio.\n\n'
                    'TTS: Nara Mini v1 · Myanmar TTS\n'
                    'Voice Clone: OpenVoice\n'
                    'Video Downloader · HTML to MP4\n\n'
                    'Version 1.0.0'),
              ),
              const _InfoRow(icon: Icons.person_outline_rounded, title: 'Aung Myo Kyaw'),
              const _InfoRow(icon: Icons.business_center_outlined, title: 'AmkyawDev'),
              _CopyRow(
                icon: Icons.send_rounded,
                label: state.t('settings.telegram'),
                copyValue: '@amkyawdev',
              ),
              _CopyRow(
                icon: Icons.music_note_rounded,
                label: state.t('settings.tiktok'),
                copyValue: '@amkyaw.dev1',
              ),
            ],
          );
        },
      ),
        ],
      ),
    );
  }

  void _open(BuildContext context, String title, String body) {
    Navigator.of(context).push(
      MaterialPageRoute<void>(
        builder: (_) => Scaffold(
          appBar: AppBar(
            backgroundColor: Theme.of(context).scaffoldBackgroundColor,
            title: Text(title, style: const TextStyle(fontSize: 20, fontWeight: FontWeight.w700)),
          ),
          body: Stack(
            children: [
              const Positioned.fill(
                child: IgnorePointer(child: AntBackground(count: 5)),
              ),
              SingleChildScrollView(
                padding: const EdgeInsets.all(20),
                child: Text(body,
                    style: const TextStyle(fontSize: 14, color: C.muted, height: 1.7)),
              ),
            ],
          ),
        ),
      ),
    );
  }
}

class _SectionTitle extends StatelessWidget {
  const _SectionTitle(this.text);
  final String text;

  @override
  Widget build(BuildContext context) {
    return Padding(
      padding: const EdgeInsets.only(left: 4, bottom: 10, top: 8),
      child: Text(text,
          style: const TextStyle(fontSize: 13, fontWeight: FontWeight.w600, color: C.muted)),
    );
  }
}

class _ChoiceCard extends StatelessWidget {
  const _ChoiceCard({
    required this.label,
    required this.icon,
    required this.options,
    required this.selectedIndex,
    required this.onSelected,
  });

  final String label;
  final IconData icon;
  final List<String> options;
  final int selectedIndex;
  final ValueChanged<int> onSelected;

  @override
  Widget build(BuildContext context) {
    return StudioCard(
      padding: const EdgeInsets.all(14),
      radius: 22,
      child: Column(
        crossAxisAlignment: CrossAxisAlignment.start,
        children: [
          Row(
            children: [
              Icon(icon, size: 18, color: C.text),
              const SizedBox(width: 10),
              Text(label, style: const TextStyle(fontSize: 14, fontWeight: FontWeight.w600)),
            ],
          ),
          const SizedBox(height: 12),
          Row(
            children: [
              for (int i = 0; i < options.length; i++) ...[
                if (i > 0) const SizedBox(width: 10),
                Expanded(
                  child: GestureDetector(
                    onTap: () => onSelected(i),
                    child: AnimatedContainer(
                      duration: const Duration(milliseconds: 200),
                      curve: Curves.easeOutCubic,
                      height: 42,
                      alignment: Alignment.center,
                      decoration: BoxDecoration(
                        color: i == selectedIndex ? C.text : C.cardHigh,
                        borderRadius: BorderRadius.circular(999),
                        border: Border.all(
                            color: i == selectedIndex ? C.text : Theme.of(context).dividerColor),
                      ),
                      child: Text(
                        options[i],
                        style: TextStyle(
                          fontSize: 14,
                          fontWeight: FontWeight.w600,
                          color: i == selectedIndex ? C.bg : C.text,
                        ),
                      ),
                    ),
                  ),
                ),
              ],
            ],
          ),
        ],
      ),
    );
  }
}

class _PermissionCard extends StatelessWidget {
  const _PermissionCard({required this.state});
  final StudioState state;

  @override
  Widget build(BuildContext context) {
    return StudioCard(
      padding: const EdgeInsets.symmetric(horizontal: 14, vertical: 6),
      radius: 22,
      child: Column(
        children: [
          _PermissionRow(
            icon: Icons.notifications_none_rounded,
            title: state.t('settings.notifications'),
            granted: state.notificationsGranted,
            grantedLabel: state.t('settings.granted'),
            deniedLabel: state.t('settings.denied'),
            onChanged: state.setNotifications,
          ),
          Divider(height: 1, color: Theme.of(context).dividerColor),
          _PermissionRow(
            icon: Icons.folder_outlined,
            title: state.t('settings.storage'),
            granted: state.storageGranted,
            grantedLabel: state.t('settings.granted'),
            deniedLabel: state.t('settings.denied'),
            onChanged: state.setStorage,
          ),
        ],
      ),
    );
  }
}

class _PermissionRow extends StatelessWidget {
  const _PermissionRow({
    required this.icon,
    required this.title,
    required this.granted,
    required this.grantedLabel,
    required this.deniedLabel,
    required this.onChanged,
  });

  final IconData icon;
  final String title;
  final bool granted;
  final String grantedLabel;
  final String deniedLabel;
  final ValueChanged<bool> onChanged;

  @override
  Widget build(BuildContext context) {
    return Padding(
      padding: const EdgeInsets.symmetric(vertical: 8),
      child: Row(
        children: [
          Icon(icon, size: 20, color: C.text),
          const SizedBox(width: 12),
          Expanded(
            child: Column(
              crossAxisAlignment: CrossAxisAlignment.start,
              children: [
                Text(title, style: const TextStyle(fontSize: 14, fontWeight: FontWeight.w600)),
                const SizedBox(height: 2),
                Text(granted ? grantedLabel : deniedLabel,
                    style: const TextStyle(fontSize: 11, color: C.muted)),
              ],
            ),
          ),
          Switch(
            value: granted,
            onChanged: onChanged,
            activeColor: C.ocean,
            activeTrackColor: C.ocean,
            inactiveThumbColor: C.muted,
            inactiveTrackColor: C.cardHigh,
          ),
        ],
      ),
    );
  }
}

class _NavRow extends StatelessWidget {
  const _NavRow({required this.icon, required this.title, required this.onTap});
  final IconData icon;
  final String title;
  final VoidCallback onTap;

  @override
  Widget build(BuildContext context) {
    return Padding(
      padding: const EdgeInsets.only(bottom: 10),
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

class _InfoRow extends StatelessWidget {
  const _InfoRow({required this.icon, required this.title});
  final IconData icon;
  final String title;

  @override
  Widget build(BuildContext context) {
    return Padding(
      padding: const EdgeInsets.only(bottom: 10),
      child: StudioCard(
        padding: const EdgeInsets.symmetric(horizontal: 16, vertical: 16),
        radius: 22,
        child: Row(
          children: [
            Icon(icon, size: 20, color: C.text),
            const SizedBox(width: 14),
            Expanded(
              child: Text(title, style: const TextStyle(fontSize: 15, fontWeight: FontWeight.w600)),
            ),
          ],
        ),
      ),
    );
  }
}

class _CopyRow extends StatelessWidget {
  const _CopyRow({required this.icon, required this.label, required this.copyValue});
  final IconData icon;
  final String label;
  final String copyValue;

  @override
  Widget build(BuildContext context) {
    return Padding(
      padding: const EdgeInsets.only(bottom: 10),
      child: StudioCard(
        onTap: () async {
          await Clipboard.setData(ClipboardData(text: copyValue));
          if (!context.mounted) return;
          ScaffoldMessenger.of(context).showSnackBar(
            const SnackBar(content: Text('Copied'), duration: Duration(seconds: 1)),
          );
        },
        padding: const EdgeInsets.symmetric(horizontal: 16, vertical: 16),
        radius: 22,
        child: Row(
          children: [
            Icon(icon, size: 20, color: C.text),
            const SizedBox(width: 14),
            Expanded(
              child: Text(label, style: const TextStyle(fontSize: 15, fontWeight: FontWeight.w600)),
            ),
            const Icon(Icons.copy_rounded, size: 16, color: C.muted),
          ],
        ),
      ),
    );
  }
}
