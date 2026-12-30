import 'package:flutter/material.dart';

import '../state.dart';
import '../theme.dart';
import '../tutorial.dart';
import 'models_page.dart';
import 'recents_page.dart';
import 'render_page.dart';

class HomePage extends StatefulWidget {
  const HomePage({super.key, required this.state});
  final StudioState state;

  @override
  State<HomePage> createState() => _HomePageState();
}

class _HomePageState extends State<HomePage> {
  @override
  void initState() {
    super.initState();
    WidgetsBinding.instance
        .addPostFrameCallback((_) => widget.state.refreshOutputs());
  }

  @override
  Widget build(BuildContext context) {
    final StudioState state = widget.state;
    return ListView(
      padding: const EdgeInsets.only(bottom: 16),
      children: [
        Padding(
          padding: const EdgeInsets.fromLTRB(20, 8, 20, 16),
          child: Row(
            crossAxisAlignment: CrossAxisAlignment.start,
            children: [
              Expanded(
                child: Text('ANT\nStudio App',
                    style: TextStyle(
                        fontSize: 32,
                        fontWeight: FontWeight.w700,
                        height: 1.1)),
              ),
              RoundIconButton(
                icon: Icons.workspace_premium_rounded,
                onTap: () => Navigator.of(context).push(
                  MaterialPageRoute<void>(
                    builder: (_) => ModelsPage(state: state),
                  ),
                ),
              ),
              const SizedBox(width: 10),
              RoundIconButton(
                  icon: Icons.settings_rounded, onTap: () => state.go(4)),
            ],
          ),
        ),
        Padding(
          padding: const EdgeInsets.symmetric(horizontal: 16),
          child: GridView.count(
            crossAxisCount: 2,
            shrinkWrap: true,
            physics: const NeverScrollableScrollPhysics(),
            mainAxisSpacing: 14,
            crossAxisSpacing: 14,
            childAspectRatio: 1.05,
            children: [
              _FeatureCard(
                key: TutorialKeys.homeDownloader,
                icon: Icons.download_rounded,
                title: state.t('home.downloader'),
                subtitle: state.t('home.downloaderSub'),
                onTap: () => state.go(1),
              ),
              _FeatureCard(
                key: TutorialKeys.homeTts,
                icon: Icons.graphic_eq_rounded,
                title: state.t('home.tts'),
                subtitle: state.t('home.ttsSub'),
                onTap: () => state.go(2),
              ),
              _FeatureCard(
                key: TutorialKeys.homeClone,
                icon: Icons.mic_none_rounded,
                title: state.t('home.clone'),
                subtitle: state.t('home.cloneSub'),
                onTap: () => state.go(3),
              ),
              _FeatureCard(
                icon: Icons.movie_creation_outlined,
                title: state.t('home.render'),
                subtitle: state.t('home.renderSub'),
                onTap: () => Navigator.of(context).push(
                  MaterialPageRoute<void>(
                      builder: (_) => RenderPage(state: state)),
                ),
              ),
            ],
          ),
        ),
        const SizedBox(height: 18),
        Padding(
          padding: const EdgeInsets.symmetric(horizontal: 16),
          child: StudioCard(
            onTap: () => Navigator.of(context).push(
              MaterialPageRoute<void>(
                builder: (_) => RecentsPage(state: state),
              ),
            ),
            padding: const EdgeInsets.all(12),
            child: Row(
              children: [
                Container(
                  width: 56,
                  height: 56,
                  decoration: BoxDecoration(
                    borderRadius: BorderRadius.circular(16),
                    gradient: LinearGradient(
                      colors: [C.oceanDeep, C.ocean],
                      begin: Alignment.topLeft,
                      end: Alignment.bottomRight,
                    ),
                  ),
                  child: Icon(Icons.video_library_rounded,
                      color: C.text, size: 26),
                ),
                const SizedBox(width: 14),
                Expanded(
                  child: Column(
                    crossAxisAlignment: CrossAxisAlignment.start,
                    children: [
                      Text(state.t('home.recent'),
                          style: const TextStyle(
                              fontSize: 15, fontWeight: FontWeight.w600)),
                      const SizedBox(height: 2),
                      Text(
                          state.outputsLoaded
                              ? '${state.outputs.length} files'
                              : state.t('home.items'),
                          style: TextStyle(fontSize: 12, color: C.muted)),
                    ],
                  ),
                ),
                Icon(Icons.chevron_right_rounded, color: C.muted),
              ],
            ),
          ),
        ),
      ],
    );
  }
}

class _FeatureCard extends StatelessWidget {
  const _FeatureCard({
    super.key,
    required this.icon,
    required this.title,
    required this.subtitle,
    required this.onTap,
  });

  final IconData icon;
  final String title;
  final String subtitle;
  final VoidCallback onTap;

  @override
  Widget build(BuildContext context) {
    return StudioCard(
      onTap: onTap,
      padding: const EdgeInsets.all(16),
      child: Column(
        crossAxisAlignment: CrossAxisAlignment.start,
        children: [
          Row(
            children: [
              Icon(icon, size: 26, color: C.text),
              const Spacer(),
              Icon(Icons.chevron_right_rounded, color: C.muted),
            ],
          ),
          const Spacer(),
          Text(title,
              style: const TextStyle(
                  fontSize: 16, fontWeight: FontWeight.w600, height: 1.2)),
          const SizedBox(height: 4),
          Text(subtitle, style: TextStyle(fontSize: 12, color: C.muted)),
        ],
      ),
    );
  }
}
