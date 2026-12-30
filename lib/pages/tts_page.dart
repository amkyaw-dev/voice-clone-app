import 'package:flutter/material.dart';

import '../state.dart';
import '../theme.dart';
import '../upload_picker.dart';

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

  Future<void> _pickFile() async {
    final PickedText? picked = await pickTextFile(const <String>['srt', 'txt']);
    if (picked == null) return;
    widget.state.applyUpload(picked.name, picked.content);
    _controller.text = widget.state.ttsText;
    setState(() {});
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
          actions: [RoundIconButton(icon: Icons.more_horiz_rounded, onTap: () {})],
        ),
        Padding(
          padding: const EdgeInsets.symmetric(horizontal: 16),
          child: StudioCard(
            padding: const EdgeInsets.symmetric(horizontal: 16, vertical: 6),
            radius: 24,
            child: Row(
              children: [
                const Icon(Icons.graphic_eq_rounded, color: C.text, size: 22),
                const SizedBox(width: 10),
                Expanded(
                  child: DropdownButtonHideUnderline(
                    child: DropdownButton<String>(
                      value: state.ttsModel,
                      isExpanded: true,
                      dropdownColor: C.cardHigh,
                      icon: const Icon(Icons.keyboard_arrow_down_rounded, color: C.muted),
                      style: const TextStyle(color: C.text, fontSize: 15, fontWeight: FontWeight.w600),
                      items: [
                        for (final TtsModel m in kTtsModels)
                          DropdownMenuItem<String>(
                            value: m.name,
                            child: Column(
                              mainAxisAlignment: MainAxisAlignment.center,
                              crossAxisAlignment: CrossAxisAlignment.start,
                              children: [
                                Text(m.name,
                                    style: const TextStyle(
                                        fontSize: 15, fontWeight: FontWeight.w600, color: C.text)),
                                Text(m.tagline,
                                    style: const TextStyle(fontSize: 11, color: C.muted)),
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
                    padding: const EdgeInsets.symmetric(horizontal: 16, vertical: 9),
                    decoration: BoxDecoration(
                      color: state.ttsVoice == voice ? C.text : C.card,
                      borderRadius: BorderRadius.circular(999),
                      border: Border.all(color: state.ttsVoice == voice ? C.text : C.stroke),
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
        const SizedBox(height: 14),
        Padding(
          padding: const EdgeInsets.symmetric(horizontal: 16),
          child: StudioCard(
            padding: const EdgeInsets.fromLTRB(16, 6, 8, 14),
            radius: 26,
            child: Column(
              children: [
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
                      icon: const Icon(Icons.cancel_rounded, color: C.muted, size: 20),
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
                        style: const TextStyle(fontSize: 12, color: C.muted)),
                  ),
                ),
              ],
            ),
          ),
        ),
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
                    side: const BorderSide(color: C.stroke),
                    backgroundColor: C.card,
                    shape: const StadiumBorder(),
                    padding: const EdgeInsets.symmetric(vertical: 14),
                  ),
                ),
              ),
              const SizedBox(width: 10),
              const Text('.srt · .txt',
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
                    state.uploadedKind == 'srt'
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
                    icon: const Icon(Icons.close_rounded, size: 16, color: C.muted),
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
              padding: const EdgeInsets.symmetric(horizontal: 14, vertical: 10),
              radius: 20,
              child: Row(
                children: [
                  const Icon(Icons.check_circle_rounded, color: C.ocean, size: 18),
                  const SizedBox(width: 8),
                  Expanded(
                    child: Text(state.generatedPath!,
                        style: const TextStyle(fontSize: 13),
                        overflow: TextOverflow.ellipsis),
                  ),
                ],
              ),
            ),
          ),
        Padding(
          padding: const EdgeInsets.symmetric(horizontal: 16),
          child: Row(
            children: [
              DarkIconButton(icon: Icons.play_arrow_rounded, onTap: () {}),
              const SizedBox(width: 12),
              Expanded(
                child: PillButton(
                  label: state.t('tts.generate'),
                  busy: state.generating,
                  onTap: state.runGenerate,
                ),
              ),
            ],
          ),
        ),
      ],
    );
  }
}
