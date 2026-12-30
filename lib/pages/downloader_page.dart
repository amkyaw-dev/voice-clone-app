import 'package:flutter/material.dart';
import 'package:flutter/services.dart';

import '../state.dart';
import '../theme.dart';
import '../tutorial.dart';
import 'recents_page.dart';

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
  void initState() {
    super.initState();
    WidgetsBinding.instance.addPostFrameCallback((_) => _pullBotJobs());
  }

  Future<void> _menu() async {
    final StudioState state = widget.state;
    final String? action = await showModalBottomSheet<String>(
      context: context,
      backgroundColor: C.card,
      shape: const RoundedRectangleBorder(
        borderRadius: BorderRadius.vertical(top: Radius.circular(28)),
      ),
      builder: (BuildContext context) => SafeArea(
        child: Column(
          mainAxisSize: MainAxisSize.min,
          children: <Widget>[
            ListTile(
              leading:
                  Icon(Icons.content_paste_rounded, color: C.text, size: 20),
              title: const Text('Paste link', style: TextStyle(fontSize: 15)),
              onTap: () => Navigator.pop(context, 'paste'),
            ),
            ListTile(
              leading: Icon(Icons.folder_outlined, color: C.text, size: 20),
              title: const Text('Recent downloads',
                  style: TextStyle(fontSize: 15)),
              onTap: () => Navigator.pop(context, 'recents'),
            ),
            ListTile(
              leading: Icon(Icons.clear_rounded, color: C.text, size: 20),
              title: const Text('Clear link', style: TextStyle(fontSize: 15)),
              onTap: () => Navigator.pop(context, 'clear'),
            ),
          ],
        ),
      ),
    );
    if (!mounted || action == null) return;
    switch (action) {
      case 'paste':
        await _paste();
      case 'recents':
        if (!mounted) return;
        await Navigator.of(context).push(
          MaterialPageRoute<void>(
            builder: (_) => RecentsPage(state: state),
          ),
        );
      case 'clear':
        _url.clear();
        state.setUrl('');
        setState(() {});
    }
  }

  /// Bot jobs arrive in the worker inbox; the app fetches them quietly.
  Future<void> _pullBotJobs() async {
    final int got = await widget.state.pullBotJobs(silent: true);
    if (!mounted || got == 0) return;
    ScaffoldMessenger.of(context).showSnackBar(
      SnackBar(content: Text('Bot ကနေ video $got ခု ရပြီးပါပြီ')),
    );
  }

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
    return ListView(
      padding: const EdgeInsets.only(bottom: 8),
      children: [
        PageHeader(
          title: state.t('downloader.title'),
          actions: [
            RoundIconButton(icon: Icons.more_horiz_rounded, onTap: _menu),
          ],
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
        KeyedSubtree(
          key: TutorialKeys.downloaderInput,
          child: Padding(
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
                        contentPadding:
                            const EdgeInsets.symmetric(vertical: 14),
                      ),
                    ),
                  ),
                  IconButton(
                    icon: Icon(Icons.content_paste_rounded,
                        size: 18, color: C.muted),
                    tooltip: 'Paste link',
                    onPressed: _paste,
                  ),
                ],
              ),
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
                        Icon(Icons.play_circle_fill_rounded,
                            color: C.text, size: 32),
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
                        state.downloadTitle ?? state.t('downloader.ready'),
                        maxLines: 1,
                        overflow: TextOverflow.ellipsis,
                        style: const TextStyle(
                            fontSize: 15, fontWeight: FontWeight.w600),
                      ),
                      if (state.downloadAuthor != null &&
                          state.downloadAuthor!.isNotEmpty) ...[
                        const SizedBox(height: 2),
                        Text(state.downloadAuthor!,
                            maxLines: 1,
                            overflow: TextOverflow.ellipsis,
                            style: TextStyle(fontSize: 12, color: C.muted)),
                      ],
                      if (state.downloaded ||
                          (state.downloadDuration != null &&
                              state.downloadDuration!.isNotEmpty)) ...[
                        const SizedBox(height: 4),
                        Text(
                          state.downloaded
                              ? state.t('downloader.justNow')
                              : state.downloadDuration!,
                          style: TextStyle(fontSize: 12, color: C.muted),
                        ),
                      ],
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
        if (state.subtitlePath != null &&
            state.subtitlePath != state.downloadPath)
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
              DarkIconButton(
                icon: state.playing
                    ? Icons.stop_rounded
                    : Icons.play_arrow_rounded,
                onTap: () {
                  final String? path = state.downloadPath ?? state.subtitlePath;
                  if (path == null) {
                    ScaffoldMessenger.of(context).showSnackBar(
                      const SnackBar(
                          content:
                              Text('Download လုပ်ထားတဲ့ ဖိုင် မရှိသေးပါ။')),
                    );
                    return;
                  }
                  state.playAudio(path);
                },
              ),
              const SizedBox(width: 12),
              Expanded(
                child: PillButton(
                  label: state.downloaded
                      ? state.t('downloader.done')
                      : state.t('downloader.download'),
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
