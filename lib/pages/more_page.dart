import 'package:flutter/material.dart';
import 'package:url_launcher/url_launcher.dart';

import '../state.dart';
import '../tutorial.dart';
import '../theme.dart';
import '../widgets/ant_background.dart';
import 'models_page.dart';
import 'recents_page.dart';
import 'settings_page.dart';

class _Entry {
  const _Entry(this.icon, this.title, this.onTap);
  final IconData icon;
  final String title;
  final void Function(BuildContext) onTap;
}

class MorePage extends StatefulWidget {
  const MorePage({super.key, required this.state});
  final StudioState state;

  @override
  State<MorePage> createState() => _MorePageState();
}

class _MorePageState extends State<MorePage> {
  bool _searching = false;
  String _query = '';

  List<_Entry> _entries() {
    final StudioState state = widget.state;
    return <_Entry>[
      _Entry(
        Icons.folder_outlined,
        state.t('more.projects'),
        (BuildContext context) => Navigator.of(context).push(
          MaterialPageRoute<void>(
            builder: (_) => RecentsPage(state: state),
          ),
        ),
      ),
      _Entry(
        Icons.tune_rounded,
        state.t('more.settings'),
        (BuildContext context) => Navigator.of(context).push(
          MaterialPageRoute<void>(
            builder: (_) => SettingsPage(state: state),
          ),
        ),
      ),
      _Entry(
        Icons.cloud_download_outlined,
        state.t('models.title'),
        (BuildContext context) => Navigator.of(context).push(
          MaterialPageRoute<void>(
            builder: (_) => ModelsPage(state: state),
          ),
        ),
      ),
      _Entry(
        Icons.help_outline_rounded,
        state.t('more.docs'),
        (BuildContext context) => _open(
          context,
          'Help & Docs',
          'Model weights — Settings → Model Weights မှာ HuggingFace ကနေ '
              'download လုပ်နိုင်ပါသည်။\n\n'
              'Nara Mini v1 (Apache 2.0) · Myanmar TTS (CC0) · OpenVoice\n\n'
              'Video download — TikTok / YouTube link ထည့်ပြီး Download နှိပ်ပါ။ '
              'ဖိုင်များ Home → Recent Projects မှာ ဝင်ကြည့်နိုင်ပါသည်။\n\n'
              'Text to speech — Nara Mini v1 on-device engine ဖြင့် WAV ဖိုင်ထုတ်ပြီး နားထောင်နိုင်ပါသည်။',
        ),
      ),
      _Entry(
        Icons.auto_awesome_rounded,
        'Tutorial',
        (BuildContext context) => state.startTutorial(),
      ),
      _Entry(
        Icons.info_outline_rounded,
        state.t('more.about'),
        (BuildContext context) => Navigator.of(context).push(
          MaterialPageRoute<void>(builder: (_) => const AboutPage()),
        ),
      ),
    ];
  }

  @override
  Widget build(BuildContext context) {
    final StudioState state = widget.state;
    final List<_Entry> entries = _entries()
        .where((_Entry e) =>
            _query.isEmpty ||
            e.title.toLowerCase().contains(_query.toLowerCase()))
        .toList();
    return ListView(
      padding: const EdgeInsets.only(bottom: 8),
      children: [
        PageHeader(
          title: state.t('more.title'),
          actions: [
            RoundIconButton(
              icon: _searching ? Icons.close_rounded : Icons.search_rounded,
              onTap: () => setState(() {
                _searching = !_searching;
                if (!_searching) _query = '';
              }),
            ),
          ],
        ),
        if (_searching)
          Padding(
            padding: const EdgeInsets.fromLTRB(16, 0, 16, 12),
            child: StudioCard(
              padding: const EdgeInsets.symmetric(horizontal: 14, vertical: 2),
              radius: 20,
              child: TextField(
                autofocus: true,
                onChanged: (String v) => setState(() => _query = v),
                style: const TextStyle(fontSize: 14),
                decoration: InputDecoration(
                  hintText: 'Search',
                  filled: false,
                  border: InputBorder.none,
                  prefixIcon:
                      Icon(Icons.search_rounded, size: 18, color: C.muted),
                ),
              ),
            ),
          ),
        KeyedSubtree(
          key: TutorialKeys.moreList,
          child: Column(
            children: [
              for (final _Entry e in entries)
                _Row(
                  icon: e.icon,
                  title: e.title,
                  onTap: () => e.onTap(context),
                ),
            ],
          ),
        ),
        if (entries.isEmpty)
          Padding(
            padding: const EdgeInsets.all(24),
            child: Text('ဘာမှ မတွေ့ပါ။',
                textAlign: TextAlign.center,
                style: TextStyle(color: C.muted, fontSize: 13)),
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
            title: Text(title,
                style:
                    const TextStyle(fontSize: 22, fontWeight: FontWeight.w700)),
          ),
          body: Stack(
            children: [
              const Positioned.fill(
                child: IgnorePointer(child: AntBackground(count: 5)),
              ),
              Padding(
                padding: const EdgeInsets.all(20),
                child: SingleChildScrollView(
                  child:
                      Text(body, style: TextStyle(color: C.muted, height: 1.6)),
                ),
              ),
            ],
          ),
        ),
      ),
    );
  }
}

/// App info page: icon, version, features and the developer's links.
class AboutPage extends StatelessWidget {
  const AboutPage({super.key});

  static const String version = '1.4.5';

  Future<void> _openLink(BuildContext context, String url) async {
    final Uri uri = Uri.parse(url);
    final bool ok = await launchUrl(uri, mode: LaunchMode.externalApplication);
    if (!ok && context.mounted) {
      ScaffoldMessenger.of(context).showSnackBar(
        SnackBar(content: Text('Could not open $url')),
      );
    }
  }

  @override
  Widget build(BuildContext context) {
    return Scaffold(
      appBar: AppBar(
        backgroundColor: C.bg,
        title: Text('About',
            style: const TextStyle(fontSize: 22, fontWeight: FontWeight.w700)),
      ),
      body: Stack(
        children: [
          const Positioned.fill(
            child: IgnorePointer(child: AntBackground(count: 5)),
          ),
          ListView(
            padding: const EdgeInsets.fromLTRB(20, 12, 20, 32),
            children: [
              Center(
                child: ClipRRect(
                  borderRadius: BorderRadius.circular(24),
                  child: Image.asset(
                    'assets/ant_icon.png',
                    width: 88,
                    height: 88,
                    color: Colors.white,
                    colorBlendMode: BlendMode.srcIn,
                  ),
                ),
              ),
              const SizedBox(height: 14),
              const Center(
                child: Text('ANT Studio App',
                    style:
                        TextStyle(fontSize: 20, fontWeight: FontWeight.w700)),
              ),
              const SizedBox(height: 4),
              Center(
                child: Text('Version $version',
                    style: TextStyle(fontSize: 12, color: C.muted)),
              ),
              const SizedBox(height: 20),
              StudioCard(
                padding: const EdgeInsets.all(16),
                radius: 22,
                child: Column(
                  crossAxisAlignment: CrossAxisAlignment.start,
                  children: [
                    const Text('ပါဝင်သည့် စနစ်များ',
                        style: TextStyle(
                            fontSize: 14, fontWeight: FontWeight.w600)),
                    const SizedBox(height: 8),
                    Text(
                      'Video Downloader — TikTok & YouTube\n'
                      'Text to Speech — Nara Mini v1 on-device engine\n'
                      'Voice Clone — reference audio + voice sample\n'
                      'Model Weights — HuggingFace download\n'
                      'HTML to MP4 — on-device FFmpeg render studio',
                      style: TextStyle(
                          fontSize: 12.5, color: C.muted, height: 1.7),
                    ),
                  ],
                ),
              ),
              const SizedBox(height: 14),
              StudioCard(
                padding: const EdgeInsets.all(16),
                radius: 22,
                child: Column(
                  crossAxisAlignment: CrossAxisAlignment.start,
                  children: [
                    const Text('Developer',
                        style: TextStyle(
                            fontSize: 14, fontWeight: FontWeight.w600)),
                    const SizedBox(height: 8),
                    Text('Aung Myo Kyaw · AmkyawDev',
                        style: TextStyle(fontSize: 12.5, color: C.muted)),
                    const SizedBox(height: 10),
                    Wrap(
                      spacing: 8,
                      runSpacing: 8,
                      children: [
                        OutlinedButton.icon(
                          onPressed: () =>
                              _openLink(context, 'https://t.me/amkyawdev'),
                          icon: const Icon(Icons.send_rounded, size: 16),
                          label: const Text('Telegram'),
                        ),
                        OutlinedButton.icon(
                          onPressed: () => _openLink(
                              context, 'https://www.tiktok.com/@amkyaw.dev1'),
                          icon: const Icon(Icons.music_note_rounded, size: 16),
                          label: const Text('TikTok'),
                        ),
                      ],
                    ),
                  ],
                ),
              ),
            ],
          ),
        ],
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
              child: Text(title,
                  style: const TextStyle(
                      fontSize: 15, fontWeight: FontWeight.w600)),
            ),
            Icon(Icons.chevron_right_rounded, color: C.muted),
          ],
        ),
      ),
    );
  }
}
