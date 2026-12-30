import 'package:flutter/foundation.dart';
import 'package:flutter/material.dart';

import '../state.dart';
import '../theme.dart';
import 'models_page.dart';

class ClonePage extends StatefulWidget {
  const ClonePage({super.key, required this.state});
  final StudioState state;

  @override
  State<ClonePage> createState() => _ClonePageState();
}

String _duration(double seconds) {
  final int total = seconds.round();
  final String m = (total ~/ 60).toString().padLeft(2, '0');
  final String s = (total % 60).toString().padLeft(2, '0');
  return '$m:$s';
}

class _ClonePageState extends State<ClonePage> {
  late final TextEditingController _controller =
      TextEditingController(text: widget.state.cloneText);

  @override
  void dispose() {
    _controller.dispose();
    super.dispose();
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
              leading: Icon(Icons.upload_rounded, color: C.text, size: 20),
              title: const Text('Replace reference audio',
                  style: TextStyle(fontSize: 15)),
              onTap: () => Navigator.pop(context, 'upload'),
            ),
            ListTile(
              leading: Icon(Icons.mic_none_rounded, color: C.text, size: 20),
              title: const Text('Record reference audio',
                  style: TextStyle(fontSize: 15)),
              onTap: () => Navigator.pop(context, 'record'),
            ),
            ListTile(
              leading:
                  Icon(Icons.delete_outline_rounded, color: C.text, size: 20),
              title: const Text('Remove reference audio',
                  style: TextStyle(fontSize: 15)),
              onTap: () => Navigator.pop(context, 'clear'),
            ),
          ],
        ),
      ),
    );
    if (!mounted || action == null) return;
    switch (action) {
      case 'upload':
        await state.pickReferenceAudio();
      case 'record':
        await state.toggleReferenceRecording();
      case 'clear':
        state.clearReference();
    }
  }

  void _playReference() {
    final StudioState state = widget.state;
    if (state.refAudioPath == null) {
      ScaffoldMessenger.of(context).showSnackBar(
        const SnackBar(content: Text('Reference audio မရှိသေးပါ။')),
      );
      return;
    }
    state.playAudio(state.refAudioPath!);
  }

  @override
  Widget build(BuildContext context) {
    final StudioState state = widget.state;
    return ListView(
      padding: const EdgeInsets.only(bottom: 8),
      children: [
        PageHeader(
          title: state.t('clone.title'),
          actions: [
            RoundIconButton(icon: Icons.more_horiz_rounded, onTap: _menu),
          ],
        ),
        Padding(
          padding: const EdgeInsets.symmetric(horizontal: 16),
          child: StudioCard(
            padding: const EdgeInsets.fromLTRB(16, 6, 8, 14),
            radius: 26,
            child: Column(
              crossAxisAlignment: CrossAxisAlignment.start,
              children: [
                Text('Base voice (Myanmar TTS)',
                    style: TextStyle(fontSize: 12, color: C.muted)),
                const SizedBox(height: 10),
                Wrap(
                  spacing: 8,
                  runSpacing: 8,
                  children: [
                    for (final String voice
                        in state.currentTtsModel.voices)
                      GestureDetector(
                        onTap: () => state.setVoice(voice),
                        child: AnimatedContainer(
                          duration: const Duration(milliseconds: 200),
                          curve: Curves.easeOutCubic,
                          padding: const EdgeInsets.symmetric(
                              horizontal: 16, vertical: 9),
                          decoration: BoxDecoration(
                            color: state.ttsVoice == voice
                                ? C.text
                                : C.card,
                            borderRadius: BorderRadius.circular(999),
                            border: Border.all(color: C.stroke),
                          ),
                          child: Text(
                            voice,
                            style: TextStyle(
                              fontSize: 13,
                              fontWeight: FontWeight.w600,
                              color: state.ttsVoice == voice
                                  ? C.card
                                  : C.text,
                            ),
                          ),
                        ),
                      ),
                  ],
                ),
              ],
            ),
          ),
        ),
        const SizedBox(height: 14),
        Padding(
          padding: const EdgeInsets.symmetric(horizontal: 16),
          child: StudioCard(
            padding: const EdgeInsets.all(16),
            child: Row(
              children: [
                Expanded(
                  child: Column(
                    crossAxisAlignment: CrossAxisAlignment.start,
                    children: [
                      Text(state.refAudioName ?? state.t('clone.ref'),
                          maxLines: 1,
                          overflow: TextOverflow.ellipsis,
                          style: const TextStyle(
                              fontSize: 15, fontWeight: FontWeight.w600)),
                      const SizedBox(height: 4),
                      Text(
                        '00:00 / ${_duration(state.refSeconds)}',
                        style: TextStyle(fontSize: 12, color: C.muted),
                      ),
                      if (state.refAudioStatus != null) ...[
                        const SizedBox(height: 2),
                        Text(state.refAudioStatus!,
                            maxLines: 2,
                            overflow: TextOverflow.ellipsis,
                            style: TextStyle(fontSize: 11, color: C.muted)),
                      ],
                    ],
                  ),
                ),
                DarkIconButton(
                  icon: state.playing && state.playingPath == state.refAudioPath
                      ? Icons.stop_rounded
                      : Icons.play_arrow_rounded,
                  size: 40,
                  onTap: _playReference,
                ),
                const SizedBox(width: 8),
                DarkIconButton(
                  icon: Icons.more_horiz_rounded,
                  size: 40,
                  onTap: _menu,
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
              Expanded(
                child: OutlinedButton.icon(
                  onPressed: state.refLoading
                      ? null
                      : () => state.pickReferenceAudio(),
                  icon: const Icon(Icons.upload_rounded, size: 18),
                  label: Text(state.t('clone.upload')),
                  style: OutlinedButton.styleFrom(
                    foregroundColor: C.text,
                    side: BorderSide(color: C.stroke),
                    backgroundColor: C.card,
                    shape: const StadiumBorder(),
                    padding: const EdgeInsets.symmetric(vertical: 14),
                  ),
                ),
              ),
              const SizedBox(width: 12),
              Expanded(
                child: OutlinedButton.icon(
                  onPressed: state.refLoading
                      ? null
                      : () => state.toggleReferenceRecording(),
                  icon: Icon(
                    state.recording
                        ? Icons.stop_rounded
                        : Icons.mic_none_rounded,
                    size: 18,
                    color: state.recording ? C.ocean : C.text,
                  ),
                  label: Text(
                    state.recording
                        ? '${_duration(state.recordingSeconds.toDouble())} / ${_duration(15)}'
                        : state.t('clone.record'),
                  ),
                  style: OutlinedButton.styleFrom(
                    foregroundColor: C.text,
                    side: BorderSide(color: C.stroke),
                    backgroundColor: C.card,
                    shape: const StadiumBorder(),
                    padding: const EdgeInsets.symmetric(vertical: 14),
                  ),
                ),
              ),
            ],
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
                TextField(
                  controller: _controller,
                  maxLines: 5,
                  maxLength: 1000,
                  onChanged: state.setCloneText,
                  style: const TextStyle(fontSize: 16, height: 1.4),
                  decoration: InputDecoration(
                    hintText: state.t('clone.hint'),
                    filled: false,
                    border: InputBorder.none,
                    counterText: '',
                  ),
                ),
                Align(
                  alignment: Alignment.centerRight,
                  child: Padding(
                    padding: const EdgeInsets.only(right: 10),
                    child: Text('${state.cloneText.characters.length} / 1000',
                        style: TextStyle(fontSize: 12, color: C.muted)),
                  ),
                ),
              ],
            ),
          ),
        ),
        const SizedBox(height: 16),
        if (state.cloning)
          Padding(
            padding: const EdgeInsets.fromLTRB(16, 0, 16, 12),
            child: ClipRRect(
              borderRadius: BorderRadius.circular(999),
              child: LinearProgressIndicator(
                value: state.cloneProgress,
                minHeight: 6,
                backgroundColor: C.cardHigh,
                color: C.ocean,
              ),
            ),
          ),
        if (state.cloneNeedsModel)
          Padding(
            padding: const EdgeInsets.fromLTRB(16, 0, 16, 10),
            child: Row(
              children: [
                Expanded(
                  child: FilledButton.icon(
                    onPressed: () => Navigator.of(context).push(
                      MaterialPageRoute(
                        builder: (_) => ModelsPage(
                            state: state, engine: 'Voice Clone'),
                      ),
                    ),
                    icon: const Icon(Icons.download_rounded, size: 18),
                    label: const Text(
                        'OpenVoice model မထည့်ရသေးပါ — Download လုပ်ရန်',
                        style: TextStyle(fontSize: 13)),
                  ),
                ),
              ],
            ),
          ),
        Padding(
          padding: const EdgeInsets.symmetric(horizontal: 16),
          child: PillButton(
            label: state.cloned
                ? state.t('clone.done')
                : state.t('clone.generate'),
            busy: state.cloning,
            onTap: state.runClone,
          ),
        ),
        if (kIsWeb)
          Padding(
            padding: const EdgeInsets.fromLTRB(16, 12, 16, 0),
            child: Text(
              'Voice clone (OpenVoice ONNX) ကို browser မှာ မရပါ — '
              'Android APK မှာ စမ်းပါ။',
              style: TextStyle(fontSize: 11, color: C.muted, height: 1.5),
            ),
          ),
        if (state.cloneError != null)
          Padding(
            padding: const EdgeInsets.fromLTRB(16, 12, 16, 0),
            child: Text(
              state.cloneError!,
              style: const TextStyle(
                  fontSize: 12, color: Color(0xFFFF6B6B), height: 1.5),
            ),
          ),
        if (state.cloneNeedsModel)
          Padding(
            padding: const EdgeInsets.fromLTRB(16, 12, 16, 0),
            child: Builder(builder: (BuildContext context) {
              final ModelPack? pack = state.cloneModelPack;
              if (pack == null) return const SizedBox.shrink();
              final bool busy = pack.downloading;
              return Column(
                crossAxisAlignment: CrossAxisAlignment.stretch,
                children: [
                  FilledButton.icon(
                    onPressed:
                        busy ? null : () => state.downloadCloneModel(),
                    icon: busy
                        ? const SizedBox(
                            width: 16,
                            height: 16,
                            child: CircularProgressIndicator(strokeWidth: 2),
                          )
                        : const Icon(Icons.download_rounded, size: 18),
                    label: Text(
                      busy
                          ? '${(pack.progress * 100).round()}% Download လုပ်နေသည်…'
                          : '${pack.title} — Download လုပ်ရန်',
                      style: const TextStyle(fontSize: 13),
                    ),
                  ),
                  TextButton(
                    onPressed: () => Navigator.of(context).push(
                      MaterialPageRoute(
                        builder: (_) => ModelsPage(
                            state: state, engine: pack.engineId),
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
        if (state.cloned && state.clonePath != null) ...[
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
                      DarkIconButton(
                        icon:
                            state.playing && state.playingPath == state.clonePath
                                ? Icons.stop_rounded
                                : Icons.play_arrow_rounded,
                        size: 40,
                        onTap: () => state.playAudio(state.clonePath!),
                      ),
                      const SizedBox(width: 12),
                      Expanded(
                        child: Column(
                          crossAxisAlignment: CrossAxisAlignment.start,
                          children: [
                            const Text('Clone result',
                                style: TextStyle(
                                    fontSize: 14,
                                    fontWeight: FontWeight.w600)),
                            if (state.cloneNote != null) ...[
                              const SizedBox(height: 2),
                              Text(
                                state.cloneNote!,
                                maxLines: 2,
                                overflow: TextOverflow.ellipsis,
                                style: TextStyle(fontSize: 11, color: C.muted),
                              ),
                            ],
                          ],
                        ),
                      ),
                    ],
                  ),
                  const SizedBox(height: 12),
                  Row(
                    children: [
                      Expanded(
                        child: OutlinedButton.icon(
                          onPressed: state.cloneExporting
                              ? null
                              : () => state.exportClone(mp3: false),
                          icon: const Icon(Icons.download_rounded, size: 18),
                          label: const Text('Save WAV'),
                          style: OutlinedButton.styleFrom(
                            foregroundColor: C.text,
                            side: BorderSide(color: C.stroke),
                            backgroundColor: C.card,
                            shape: const StadiumBorder(),
                            padding: const EdgeInsets.symmetric(vertical: 12),
                          ),
                        ),
                      ),
                      const SizedBox(width: 10),
                      Expanded(
                        child: OutlinedButton.icon(
                          onPressed: state.cloneExporting
                              ? null
                              : () => state.exportClone(mp3: true),
                          icon: const Icon(Icons.download_rounded, size: 18),
                          label: const Text('Save MP3'),
                          style: OutlinedButton.styleFrom(
                            foregroundColor: C.text,
                            side: BorderSide(color: C.stroke),
                            backgroundColor: C.card,
                            shape: const StadiumBorder(),
                            padding: const EdgeInsets.symmetric(vertical: 12),
                          ),
                        ),
                      ),
                    ],
                  ),
                  if (state.cloneExportNote != null) ...[
                    const SizedBox(height: 8),
                    Text(
                      state.cloneExportNote!,
                      style: TextStyle(fontSize: 11, color: C.muted, height: 1.4),
                    ),
                  ],
                ],
              ),
            ),
          ),
        ],
      ],
    );
  }
}
