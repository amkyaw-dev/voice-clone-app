import 'package:flutter/material.dart';
import 'package:flutter/services.dart';

import '../services/dlp_service.dart';
import '../state.dart';
import '../theme.dart';
import '../widgets/animated_bottom_nav.dart';
import '../widgets/ant_mark.dart';

class DownloaderPage extends StatefulWidget {
  const DownloaderPage({super.key, required this.state});
  final StudioState state;

  @override
  State<DownloaderPage> createState() => _DownloaderPageState();
}

class _DownloaderPageState extends State<DownloaderPage> {
  late final TextEditingController _url =
      TextEditingController(text: widget.state.videoUrl);

  @override
  void dispose() {
    _url.dispose();
    super.dispose();
  }

  Future<void> _paste() async {
    final ClipboardData? data = await Clipboard.getData(Clipboard.kTextPlain);
    final String text = (data?.text ?? '').trim();
    if (text.isEmpty) return;
    _url.text = text;
    widget.state.setUrl(text);
    setState(() {});
    await widget.state.probeVideo();
  }

  @override
  Widget build(BuildContext context) {
    final StudioState state = widget.state;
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
                Icon(Icons.link_rounded, color: C.muted),
                const SizedBox(width: 10),
                Expanded(
                  child: TextField(
                    controller: _url,
                    onChanged: state.setUrl,
                    onSubmitted: (_) => state.probeVideo(),
                    keyboardType: TextInputType.url,
                    textInputAction: TextInputAction.go,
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
                  icon: Icon(Icons.content_paste_rounded, size: 18, color: C.muted),
                  tooltip: 'Paste link',
                  onPressed: _paste,
                ),
              ],
            ),
          ),
        ),
        const SizedBox(height: 14),
        Padding(
          padding: const EdgeInsets.symmetric(horizontal: 16),
          child: StudioCard(
            padding: const EdgeInsets.all(14),
            radius: 22,
            child: Column(
              crossAxisAlignment: CrossAxisAlignment.start,
              children: [
                Row(
                  children: [
                    Container(
                      width: 40,
                      height: 40,
                      decoration: const BoxDecoration(
                        shape: BoxShape.circle,
                        color: Color(0xFF101114),
                      ),
                      padding: const EdgeInsets.all(9),
                      child: const AntMark(color: Colors.white, size: 22),
                    ),
                    const SizedBox(width: 12),
                    Expanded(
                      child: Column(
                        crossAxisAlignment: CrossAxisAlignment.start,
                        children: [
                          const Text(
                            'Telegram Bot',
                            style: TextStyle(fontSize: 15, fontWeight: FontWeight.w700),
                          ),
                          const SizedBox(height: 2),
                          Text(
                            '@${DlpService.botUsername} • link ပို့ → bot download → app ထဲ ရောက်မည်',
                            style: TextStyle(fontSize: 11.5, color: C.muted),
                          ),
                        ],
                      ),
                    ),
                    IconButton(
                      tooltip: 'Copy bot link',
                      icon: Icon(Icons.copy_rounded, size: 18, color: C.muted),
                      onPressed: () async {
                        final ScaffoldMessengerState messenger = ScaffoldMessenger.of(context);
                        await Clipboard.setData(ClipboardData(text: DlpService.botLink));
                        messenger.showSnackBar(
                          SnackBar(content: Text('Bot link copied: t.me/${DlpService.botUsername}')),
                        );
                      },
                    ),
                  ],
                ),
                const SizedBox(height: 12),
                if (state.botPulling)
                  ClipRRect(
                    borderRadius: BorderRadius.circular(999),
                    child: LinearProgressIndicator(
                      value: state.botProgress == 0 ? null : state.botProgress,
                      minHeight: 6,
                      backgroundColor: C.cardHigh,
                      color: AnimatedBottomNav.accent,
                    ),
                  ),
                if (state.botStatus != null)
                  Padding(
                    padding: const EdgeInsets.only(top: 8),
                    child: Text(
                      state.botStatus!,
                      style: TextStyle(fontSize: 12, color: C.muted),
                    ),
                  ),
                if (state.botError != null)
                  Padding(
                    padding: const EdgeInsets.only(top: 8),
                    child: Text(
                      state.botError!,
                      style: const TextStyle(fontSize: 12, color: Color(0xFFFF6B6B)),
                    ),
                  ),
                if (state.botPath != null)
                  Padding(
                    padding: const EdgeInsets.only(top: 6),
                    child: Text(
                      state.botPath!,
                      maxLines: 2,
                      overflow: TextOverflow.ellipsis,
                      style: TextStyle(fontSize: 11, color: C.muted),
                    ),
                  ),
                const SizedBox(height: 12),
                PillButton(
                  label: 'Bot ကလာတာစစ်ပါ',
                  icon: Icons.cloud_download_rounded,
                  busy: state.botPulling,
                  height: 46,
                  onTap: state.pullBotJobs,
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
                ClipRRect(
                  borderRadius: BorderRadius.circular(16),
                  child: SizedBox(
                    width: 92,
                    height: 68,
                    child: Stack(
                      alignment: Alignment.center,
                      fit: StackFit.expand,
                      children: [
                        if (state.downloadThumbnail != null &&
                            state.downloadThumbnail!.isNotEmpty)
                          Image.network(
                            state.downloadThumbnail!,
                            fit: BoxFit.cover,
                            errorBuilder: (_, __, ___) => DecoratedBox(
                              decoration: BoxDecoration(
                                gradient: LinearGradient(
                                  colors: [C.oceanDeep, C.ocean],
                                  begin: Alignment.topLeft,
                                  end: Alignment.bottomRight,
                                ),
                              ),
                            ),
                          )
                        else
                          DecoratedBox(
                            decoration: BoxDecoration(
                              gradient: LinearGradient(
                                colors: [C.oceanDeep, C.ocean],
                                begin: Alignment.topLeft,
                                end: Alignment.bottomRight,
                              ),
                            ),
                          ),
                        Icon(Icons.play_circle_fill_rounded, color: C.text, size: 32),
                      ],
                    ),
                  ),
                ),
                const SizedBox(width: 12),
                Expanded(
                  child: Column(
                    crossAxisAlignment: CrossAxisAlignment.start,
                    children: [
                      Text(
                        state.downloadTitle ??
                            (hasUrl ? state.t('downloader.ready') : 'Beautiful Sunset'),
                        maxLines: 1,
                        overflow: TextOverflow.ellipsis,
                        style: const TextStyle(fontSize: 15, fontWeight: FontWeight.w600),
                      ),
                      const SizedBox(height: 2),
                      Text(state.downloadAuthor ?? '@nature_official',
                          maxLines: 1,
                          overflow: TextOverflow.ellipsis,
                          style: TextStyle(fontSize: 12, color: C.muted)),
                      const SizedBox(height: 4),
                      Text(
                        state.downloaded
                            ? state.t('downloader.justNow')
                            : (state.downloadDuration ?? '00:00:30'),
                        style: TextStyle(fontSize: 12, color: C.muted),
                      ),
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
        if (state.downloadStatus != null || state.probing)
          Padding(
            padding: const EdgeInsets.fromLTRB(16, 8, 16, 0),
            child: Text(
              state.downloadStatus ?? 'Reading video info…',
              style: TextStyle(fontSize: 12, color: C.muted),
            ),
          ),
        if (state.downloadError != null)
          Padding(
            padding: const EdgeInsets.fromLTRB(16, 8, 16, 0),
            child: Text(
              state.downloadError!,
              style: const TextStyle(fontSize: 12, color: Color(0xFFFF6B6B)),
            ),
          ),
        if (state.downloaded && state.downloadNote != null)
          Padding(
            padding: const EdgeInsets.fromLTRB(16, 8, 16, 0),
            child: Text(
              state.downloadNote!,
              style: TextStyle(fontSize: 12, color: C.ocean),
            ),
          ),
        if (state.downloadPath != null)
          Padding(
            padding: const EdgeInsets.fromLTRB(16, 6, 16, 0),
            child: Text(
              state.downloadPath!,
              maxLines: 2,
              overflow: TextOverflow.ellipsis,
              style: TextStyle(fontSize: 11, color: C.muted),
            ),
          ),
        if (state.subtitlePath != null && state.subtitlePath != state.downloadPath)
          Padding(
            padding: const EdgeInsets.fromLTRB(16, 4, 16, 0),
            child: Text(
              state.subtitlePath!,
              maxLines: 2,
              overflow: TextOverflow.ellipsis,
              style: TextStyle(fontSize: 11, color: C.muted),
            ),
          ),
        if (state.downloading ||
            state.downloaded ||
            state.downloadError != null ||
            state.downloadStatus != null)
          const SizedBox(height: 12),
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
