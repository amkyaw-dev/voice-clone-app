import 'package:flutter/foundation.dart';
import 'package:flutter/material.dart';

import '../services/pronunciation.dart';
import '../state.dart';
import '../theme.dart';
import '../tutorial.dart';
import 'models_page.dart';
import 'recents_page.dart';

class TtsPage extends StatefulWidget {
  const TtsPage({super.key, required this.state});
  final StudioState state;

  @override
  State<TtsPage> createState() => _TtsPageState();
}

class _TtsPageState extends State<TtsPage> {
  late final TextEditingController _controller =
      TextEditingController(text: widget.state.ttsText);

  @override
  void dispose() {
    _controller.dispose();
    super.dispose();
  }

  String _languageBadge(List<SpeechSegment> segments) {
    final int my = segments.where((SpeechSegment s) => s.lang == 'my').length;
    final int en = segments.length - my;
    if (my == 0) return 'EN voice';
    if (en == 0) return 'MY voice';
    return '$my MY · $en EN';
  }

  Future<void> _pickFile() async {
    final bool picked = await widget.state.pickSubtitleMedia();
    if (!picked) return;
    _controller.text = widget.state.ttsText;
    setState(() {});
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
            _MenuItem(
              icon: Icons.play_arrow_rounded,
              label: 'Play voice preview',
              onTap: () => Navigator.pop(context, 'preview'),
            ),
            _MenuItem(
              icon: Icons.folder_outlined,
              label: 'Recent audio',
              onTap: () => Navigator.pop(context, 'recents'),
            ),
            _MenuItem(
              icon: Icons.delete_outline_rounded,
              label: 'Clear text',
              onTap: () => Navigator.pop(context, 'clear'),
            ),
          ],
        ),
      ),
    );
    if (!mounted || action == null) return;
    switch (action) {
      case 'preview':
        await state.previewVoice();
      case 'recents':
        if (!mounted) return;
        await Navigator.of(context).push(
          MaterialPageRoute<void>(
            builder: (_) => RecentsPage(state: state, audioOnly: true),
          ),
        );
      case 'clear':
        _controller.clear();
        state.setTtsText('');
    }
  }

  @override
  Widget build(BuildContext context) {
    final StudioState state = widget.state;
    final TtsModel model = state.currentTtsModel;
    return ListView(
      padding: const EdgeInsets.only(bottom: 8),
      children: [
        PageHeader(
          title: state.t('tts.title'),
          actions: [
            RoundIconButton(icon: Icons.more_horiz_rounded, onTap: _menu),
          ],
        ),
        Padding(
          padding: const EdgeInsets.symmetric(horizontal: 16),
          child: StudioCard(
            padding: const EdgeInsets.symmetric(horizontal: 16, vertical: 6),
            radius: 24,
            child: Row(
              children: [
                Icon(Icons.graphic_eq_rounded, color: C.text, size: 22),
                const SizedBox(width: 10),
                Expanded(
                  child: DropdownButtonHideUnderline(
                    child: DropdownButton<String>(
                      value: state.ttsModel,
                      isExpanded: true,
                      dropdownColor: C.cardHigh,
                      icon: Icon(Icons.keyboard_arrow_down_rounded,
                          color: C.muted),
                      style: TextStyle(
                          color: C.text,
                          fontSize: 15,
                          fontWeight: FontWeight.w600),
                      items: [
                        for (final TtsModel m in kTtsModels)
                          DropdownMenuItem<String>(
                            value: m.name,
                            child: Column(
                              mainAxisAlignment: MainAxisAlignment.center,
                              crossAxisAlignment: CrossAxisAlignment.start,
                              children: [
                                Text(m.name,
                                    style: TextStyle(
                                        fontSize: 15,
                                        fontWeight: FontWeight.w600,
                                        color: C.text)),
                                Text(m.tagline,
                                    style: TextStyle(
                                        fontSize: 11, color: C.muted)),
                              ],
                            ),
                          ),
                      ],
                      onChanged: (v) {
                        if (v == null) return;
                        state.setTtsModel(v);
                        setState(() {});
                      },
                    ),
                  ),
                ),
              ],
            ),
          ),
        ),
        const SizedBox(height: 12),
        Padding(
          padding: const EdgeInsets.symmetric(horizontal: 16),
          child: Wrap(
            spacing: 8,
            runSpacing: 8,
            children: [
              for (final String voice in model.voices)
                GestureDetector(
                  onTap: () => state.setVoice(voice),
                  child: AnimatedContainer(
                    duration: const Duration(milliseconds: 200),
                    curve: Curves.easeOutCubic,
                    padding:
                        const EdgeInsets.symmetric(horizontal: 16, vertical: 9),
                    decoration: BoxDecoration(
                      color: state.ttsVoice == voice ? C.text : C.card,
                      borderRadius: BorderRadius.circular(999),
                      border: Border.all(
                          color: state.ttsVoice == voice ? C.text : C.stroke),
                    ),
                    child: Text(
                      voice,
                      style: TextStyle(
                        fontSize: 13,
                        fontWeight: FontWeight.w600,
                        color: state.ttsVoice == voice ? C.bg : C.text,
                      ),
                    ),
                  ),
                ),
            ],
          ),
        ),
        if (kIsWeb)
          Padding(
            padding: const EdgeInsets.fromLTRB(16, 12, 16, 0),
            child: Text(
              'Web မှာ browser အသံသာ ထွက်သည်။ Nara Mini v1 (ONNX) အသံကို '
              'Android APK မှာ စမ်းပါ။',
              style: TextStyle(fontSize: 11, color: C.muted, height: 1.5),
            ),
          ),
        const SizedBox(height: 14),
        Padding(
          padding: const EdgeInsets.symmetric(horizontal: 16),
          child: StudioCard(
            padding: const EdgeInsets.fromLTRB(16, 6, 8, 14),
            radius: 26,
            child: Column(
              children: [
                if (state.uploadedKind != null)
                  Align(
                    alignment: Alignment.centerLeft,
                    child: Padding(
                      padding: const EdgeInsets.only(top: 8, left: 2),
                      child: _FormatBadge(kind: state.uploadedKind!),
                    ),
                  ),
                Row(
                  children: [
                    Expanded(
                      child: TextField(
                        controller: _controller,
                        maxLines: 5,
                        maxLength: 1000,
                        onChanged: state.setTtsText,
                        style: const TextStyle(fontSize: 16, height: 1.4),
                        decoration: InputDecoration(
                          hintText: state.t('tts.hint'),
                          filled: false,
                          border: InputBorder.none,
                          counterText: '',
                        ),
                      ),
                    ),
                    IconButton(
                      icon:
                          Icon(Icons.cancel_rounded, color: C.muted, size: 20),
                      onPressed: () {
                        _controller.clear();
                        state.setTtsText('');
                      },
                    ),
                  ],
                ),
                Align(
                  alignment: Alignment.centerRight,
                  child: Padding(
                    padding: const EdgeInsets.only(right: 10),
                    child: Text('${state.ttsText.characters.length} / 1000',
                        style: TextStyle(fontSize: 12, color: C.muted)),
                  ),
                ),
              ],
            ),
          ),
        ),
        if (state.ttsSpokenText != state.ttsText.trim()) ...[
          const SizedBox(height: 10),
          Padding(
            padding: const EdgeInsets.symmetric(horizontal: 16),
            child: StudioCard(
              padding: const EdgeInsets.fromLTRB(14, 12, 14, 13),
              radius: 20,
              child: Column(
                crossAxisAlignment: CrossAxisAlignment.start,
                children: [
                  Row(
                    children: [
                      Icon(Icons.record_voice_over_rounded,
                          size: 15, color: C.muted),
                      const SizedBox(width: 8),
                      Text(
                        'Pronunciation',
                        style: TextStyle(
                          fontSize: 12,
                          fontWeight: FontWeight.w600,
                          letterSpacing: 0.2,
                          color: C.muted,
                        ),
                      ),
                      const Spacer(),
                      Text(
                        _languageBadge(state.ttsSegments),
                        style: TextStyle(fontSize: 11, color: C.muted),
                      ),
                    ],
                  ),
                  const SizedBox(height: 8),
                  Text(
                    state.ttsSpokenText,
                    maxLines: 4,
                    overflow: TextOverflow.ellipsis,
                    style: TextStyle(
                      fontSize: 13,
                      height: 1.65,
                      color: C.text.withOpacity(0.88),
                    ),
                  ),
                ],
              ),
            ),
          ),
        ],
        const SizedBox(height: 12),
        Padding(
          padding: const EdgeInsets.symmetric(horizontal: 16),
          child: Row(
            children: [
              Expanded(
                child: OutlinedButton.icon(
                  onPressed: _pickFile,
                  icon: const Icon(Icons.upload_file_rounded, size: 18),
                  label: Text(state.t('tts.upload')),
                  style: OutlinedButton.styleFrom(
                    foregroundColor: C.text,
                    side: BorderSide(color: C.stroke),
                    backgroundColor: C.card,
                    shape: const StadiumBorder(),
                    padding: const EdgeInsets.symmetric(vertical: 14),
                  ),
                ),
              ),
              const SizedBox(width: 10),
              Text('.srt · .vtt · .txt',
                  style: TextStyle(fontSize: 12, color: C.muted)),
            ],
          ),
        ),
        if (state.uploadedName != null) ...[
          const SizedBox(height: 10),
          Padding(
            padding: const EdgeInsets.symmetric(horizontal: 16),
            child: StudioCard(
              padding: const EdgeInsets.symmetric(horizontal: 14, vertical: 8),
              radius: 18,
              child: Row(
                children: [
                  Icon(
                    state.uploadedKind == 'srt' || state.uploadedKind == 'vtt'
                        ? Icons.subtitles_rounded
                        : Icons.description_outlined,
                    size: 18,
                    color: C.ocean,
                  ),
                  const SizedBox(width: 8),
                  Expanded(
                    child: Text(state.uploadedName!,
                        overflow: TextOverflow.ellipsis,
                        style: const TextStyle(fontSize: 13)),
                  ),
                  IconButton(
                    icon: Icon(Icons.close_rounded, size: 16, color: C.muted),
                    onPressed: () {
                      _controller.clear();
                      state.clearUpload();
                    },
                  ),
                ],
              ),
            ),
          ),
        ],
        const SizedBox(height: 12),
        Padding(
          padding: const EdgeInsets.symmetric(horizontal: 16),
          child: Row(
            children: [
              PillDropdown<String>(
                value: state.speed,
                items: const ['0.8x', '1.0x', '1.2x', '1.5x'],
                onChanged: state.setSpeed,
                icon: Icons.speed_rounded,
              ),
              const SizedBox(width: 10),
              PillDropdown<String>(
                value: state.ttsFormat,
                items: const ['MP3', 'WAV', 'SRT', 'TXT'],
                onChanged: state.setTtsFormat,
                icon: Icons.description_outlined,
              ),
            ],
          ),
        ),
        const SizedBox(height: 16),
        if (state.generating)
          Padding(
            padding: const EdgeInsets.fromLTRB(16, 0, 16, 12),
            child: ClipRRect(
              borderRadius: BorderRadius.circular(999),
              child: LinearProgressIndicator(
                value: state.generateProgress,
                minHeight: 6,
                backgroundColor: C.cardHigh,
                color: C.ocean,
              ),
            ),
          ),
        if (state.generatedPath != null)
          Padding(
            padding: const EdgeInsets.fromLTRB(16, 0, 16, 12),
            child: StudioCard(
              onTap: () => state.playAudio(state.generatedPath!),
              padding: const EdgeInsets.symmetric(horizontal: 14, vertical: 10),
              radius: 20,
              child: Row(
                children: [
                  Icon(Icons.check_circle_rounded, color: C.ocean, size: 18),
                  const SizedBox(width: 8),
                  Expanded(
                    child: Text(state.generatedPath!.split('/').last,
                        style: const TextStyle(fontSize: 13),
                        overflow: TextOverflow.ellipsis),
                  ),
                  Icon(
                    state.playing && state.playingPath == state.generatedPath
                        ? Icons.stop_circle_rounded
                        : Icons.play_circle_rounded,
                    color: C.text,
                    size: 20,
                  ),
                ],
              ),
            ),
          ),
        if (state.ttsNote != null)
          Padding(
            padding: const EdgeInsets.fromLTRB(16, 0, 16, 10),
            child: Text(state.ttsNote!,
                style: TextStyle(fontSize: 12, color: C.muted)),
          ),
        if (state.ttsError != null)
          Padding(
            padding: const EdgeInsets.fromLTRB(16, 0, 16, 10),
            child: Text(state.ttsError!,
                style: const TextStyle(fontSize: 12, color: Color(0xFFFF6B6B))),
          ),
        if (state.ttsNeedsModel)
          Padding(
            padding: const EdgeInsets.fromLTRB(16, 0, 16, 12),
            child: Builder(builder: (BuildContext context) {
              final ModelPack? pack = state.voiceModelPack;
              final bool busy = pack?.downloading ?? false;
              return Column(
                crossAxisAlignment: CrossAxisAlignment.stretch,
                children: [
                  FilledButton.icon(
                    onPressed: busy || pack == null
                        ? null
                        : () => state.downloadVoiceModel(),
                    icon: busy
                        ? const SizedBox(
                            width: 16,
                            height: 16,
                            child: CircularProgressIndicator(strokeWidth: 2),
                          )
                        : const Icon(Icons.download_rounded, size: 18),
                    label: Text(
                      busy
                          ? '${(pack!.progress * 100).round()}% Download လုပ်နေသည်…'
                          : 'Model မထည့်ရသေးပါ — Download လုပ်ရန်',
                      style: const TextStyle(fontSize: 13),
                    ),
                  ),
                  if (!busy)
                    TextButton(
                      onPressed: () => Navigator.of(context).push(
                        MaterialPageRoute(
                          builder: (_) =>
                              ModelsPage(state: state, engine: 'Nara Mini v1'),
                        ),
                      ),
                      child: Text(
                        'Models ကို ဖွင့်ရန်',
                        style: TextStyle(fontSize: 12, color: C.muted),
                      ),
                    ),
                ],
              );
            }),
          ),
        Padding(
          padding: const EdgeInsets.symmetric(horizontal: 16),
          child: Row(
            children: [
              DarkIconButton(
                icon: state.playing
                    ? Icons.stop_rounded
                    : Icons.play_arrow_rounded,
                onTap: () => state.playGenerated(),
              ),
              const SizedBox(width: 12),
              Expanded(
                child: KeyedSubtree(
                  key: TutorialKeys.ttsGenerate,
                  child: PillButton(
                    label: state.t('tts.generate'),
                    busy: state.generating,
                    onTap: state.runGenerate,
                  ),
                ),
              ),
            ],
          ),
        ),
      ],
    );
  }
}

class _MenuItem extends StatelessWidget {
  const _MenuItem(
      {required this.icon, required this.label, required this.onTap});
  final IconData icon;
  final String label;
  final VoidCallback onTap;

  @override
  Widget build(BuildContext context) {
    return ListTile(
      leading: Icon(icon, color: C.text, size: 20),
      title: Text(label, style: const TextStyle(fontSize: 15)),
      onTap: onTap,
    );
  }
}


/// Shows which file the text box was filled from, e.g. `SRT format`.
class _FormatBadge extends StatelessWidget {
  const _FormatBadge({required this.kind});

  /// `srt`, `vtt` or `txt`.
  final String kind;

  @override
  Widget build(BuildContext context) {
    final bool subtitles = kind == 'srt' || kind == 'vtt';
    return Container(
      padding: const EdgeInsets.symmetric(horizontal: 10, vertical: 5),
      decoration: BoxDecoration(
        color: C.ocean.withOpacity(0.12),
        borderRadius: BorderRadius.circular(999),
        border: Border.all(color: C.ocean.withOpacity(0.45)),
      ),
      child: Row(
        mainAxisSize: MainAxisSize.min,
        children: [
          Icon(
            subtitles ? Icons.subtitles_rounded : Icons.description_outlined,
            size: 13,
            color: C.ocean,
          ),
          const SizedBox(width: 6),
          Text(
            '${kind.toUpperCase()} format',
            style: TextStyle(
              fontSize: 11,
              fontWeight: FontWeight.w600,
              letterSpacing: 0.3,
              color: C.ocean,
            ),
          ),
        ],
      ),
    );
  }
}
