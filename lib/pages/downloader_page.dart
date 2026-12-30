import 'package:flutter/material.dart';

import '../state.dart';
import '../theme.dart';

class DownloaderPage extends StatelessWidget {
  const DownloaderPage({super.key, required this.state});
  final StudioState state;

  @override
  Widget build(BuildContext context) {
    final bool hasUrl = state.videoUrl.trim().isNotEmpty;
    return ListView(
      padding: const EdgeInsets.only(bottom: 8),
      children: [
        PageHeader(
          title: state.t('downloader.title'),
          actions: [RoundIconButton(icon: Icons.more_horiz_rounded, onTap: () {})],
        ),
        Padding(
          padding: const EdgeInsets.symmetric(horizontal: 16),
          child: Row(
            children: [
              Expanded(
                child: _PlatformToggle(
                  active: state.platform == 0,
                  icon: Icons.music_note_rounded,
                  label: 'TikTok',
                  onTap: () => state.setPlatform(0),
                ),
              ),
              const SizedBox(width: 10),
              Expanded(
                child: _PlatformToggle(
                  active: state.platform == 1,
                  icon: Icons.play_arrow_rounded,
                  label: 'YouTube',
                  onTap: () => state.setPlatform(1),
                ),
              ),
            ],
          ),
        ),
        const SizedBox(height: 14),
        Padding(
          padding: const EdgeInsets.symmetric(horizontal: 16),
          child: StudioCard(
            padding: const EdgeInsets.symmetric(horizontal: 14, vertical: 4),
            radius: 20,
            child: Row(
              children: [
                const Icon(Icons.link_rounded, color: C.muted),
                const SizedBox(width: 10),
                Expanded(
                  child: TextField(
                    onChanged: state.setUrl,
                    style: const TextStyle(fontSize: 14),
                    decoration: InputDecoration(
                      hintText: state.t('downloader.hint'),
                      filled: false,
                      border: InputBorder.none,
                      contentPadding: const EdgeInsets.symmetric(vertical: 14),
                    ),
                  ),
                ),
                IconButton(
                  icon: const Icon(Icons.content_copy_rounded, size: 18, color: C.muted),
                  onPressed: () {},
                ),
              ],
            ),
          ),
        ),
        const SizedBox(height: 14),
        Padding(
          padding: const EdgeInsets.symmetric(horizontal: 16),
          child: StudioCard(
            padding: const EdgeInsets.all(10),
            radius: 24,
            child: Row(
              children: [
                Stack(
                  alignment: Alignment.center,
                  children: [
                    Container(
                      width: 92,
                      height: 68,
                      decoration: BoxDecoration(
                        borderRadius: BorderRadius.circular(16),
                        gradient: const LinearGradient(
                          colors: [C.oceanDeep, C.ocean],
                          begin: Alignment.topLeft,
                          end: Alignment.bottomRight,
                        ),
                      ),
                    ),
                    const Icon(Icons.play_circle_fill_rounded, color: C.text, size: 32),
                  ],
                ),
                const SizedBox(width: 12),
                Expanded(
                  child: Column(
                    crossAxisAlignment: CrossAxisAlignment.start,
                    children: [
                      Text(
                        hasUrl ? state.t('downloader.ready') : 'Beautiful Sunset',
                        maxLines: 1,
                        overflow: TextOverflow.ellipsis,
                        style: const TextStyle(fontSize: 15, fontWeight: FontWeight.w600),
                      ),
                      const SizedBox(height: 2),
                      const Text('@nature_official',
                          style: TextStyle(fontSize: 12, color: C.muted)),
                      const SizedBox(height: 4),
                      Text(state.downloaded ? state.t('downloader.justNow') : '00:00:30',
                          style: const TextStyle(fontSize: 12, color: C.muted)),
                    ],
                  ),
                ),
              ],
            ),
          ),
        ),
        const SizedBox(height: 14),
        Padding(
          padding: const EdgeInsets.symmetric(horizontal: 16),
          child: Row(
            children: [
              PillDropdown<String>(
                value: state.resolution,
                items: const ['720p', '1080p', '480p', 'Audio only'],
                onChanged: state.setResolution,
              ),
              const SizedBox(width: 10),
              PillDropdown<String>(
                value: state.container,
                items: const ['MP4', 'MP3', 'SRT', 'TXT'],
                onChanged: state.setContainer,
              ),
            ],
          ),
        ),
        const SizedBox(height: 16),
        if (state.downloading)
          Padding(
            padding: const EdgeInsets.symmetric(horizontal: 16),
            child: ClipRRect(
              borderRadius: BorderRadius.circular(999),
              child: LinearProgressIndicator(
                value: state.downloadProgress,
                minHeight: 6,
                backgroundColor: C.cardHigh,
                color: C.ocean,
              ),
            ),
          ),
        if (state.downloading || state.downloaded) const SizedBox(height: 12),
        Padding(
          padding: const EdgeInsets.symmetric(horizontal: 16),
          child: Row(
            children: [
              DarkIconButton(icon: Icons.settings_rounded, onTap: () => state.go(4)),
              const SizedBox(width: 12),
              Expanded(
                child: PillButton(
                  label: state.downloaded ? state.t('downloader.done') : state.t('downloader.download'),
                  busy: state.downloading,
                  onTap: state.runDownload,
                ),
              ),
            ],
          ),
        ),
      ],
    );
  }
}

class _PlatformToggle extends StatelessWidget {
  const _PlatformToggle({
    required this.active,
    required this.icon,
    required this.label,
    required this.onTap,
  });

  final bool active;
  final IconData icon;
  final String label;
  final VoidCallback onTap;

  @override
  Widget build(BuildContext context) {
    return GestureDetector(
      onTap: onTap,
      child: AnimatedContainer(
        duration: const Duration(milliseconds: 200),
        curve: Curves.easeOutCubic,
        height: 46,
        decoration: BoxDecoration(
          color: active ? C.text : C.card,
          borderRadius: BorderRadius.circular(999),
          border: Border.all(color: active ? C.text : C.stroke),
        ),
        child: Row(
          mainAxisAlignment: MainAxisAlignment.center,
          children: [
            Icon(icon, size: 18, color: active ? C.bg : C.text),
            const SizedBox(width: 6),
            Text(label,
                style: TextStyle(
                    fontSize: 14,
                    fontWeight: FontWeight.w600,
                    color: active ? C.bg : C.text)),
          ],
        ),
      ),
    );
  }
}
