import 'dart:async';
import 'dart:io' show File;

import 'package:flutter/material.dart';
import 'package:record/record.dart';

import '../services/asr_service.dart';
import '../services/file_store.dart' show outputDirectory;
import '../services/model_specs.dart';
import '../services/model_store_io.dart' show isModelPackInstalled, modelPackPath;
import '../services/notes_store.dart';
import '../permissions.dart' show requestMicrophonePermission;
import '../state.dart';
import '../theme.dart';
import '../tutorial.dart';
import '../widgets/ant_background.dart';
import 'models_page.dart';

/// Auto Writing: record your voice and it becomes a dated note.
///
/// Speech is turned into text on-device with the omniASR-CTC-300M ONNX pack.
/// Notes are kept in a sheet grouped by the day they were recorded.
class AutoWritePage extends StatefulWidget {
  const AutoWritePage({super.key, required this.state});

  final StudioState state;

  @override
  State<AutoWritePage> createState() => _AutoWritePageState();
}

class _AutoWritePageState extends State<AutoWritePage> {
  final TextEditingController _text = TextEditingController();

  AudioRecorder? _recorder;
  AudioRecorder get _rec => _recorder ??= AudioRecorder();

  List<Note> _notes = <Note>[];
  bool _recording = false;
  bool _busy = false;
  bool _modelChecked = false;
  bool _modelReady = false;
  int _seconds = 0;
  String _status = '';
  Timer? _ticker;

  @override
  void initState() {
    super.initState();
    _checkModel();
    _reloadNotes();
  }

  @override
  void dispose() {
    _ticker?.cancel();
    _recorder?.dispose();
    _text.dispose();
    super.dispose();
  }

  Future<void> _checkModel() async {
    try {
      final ModelPackSpec spec = kModelPackSpecs[kAsrPackId]!;
      final bool installed = await isModelPackInstalled(spec);
      if (!mounted) return;
      setState(() {
        _modelReady = installed;
        _modelChecked = true;
      });
    } catch (_) {
      if (!mounted) return;
      setState(() {
        _modelReady = false;
        _modelChecked = true;
      });
    }
  }

  Future<void> _reloadNotes() async {
    final List<Note> notes = await loadNotes();
    if (mounted) setState(() => _notes = notes);
  }

  void _sack(String message) {
    if (!mounted) return;
    ScaffoldMessenger.of(context)
      ..hideCurrentSnackBar()
      ..showSnackBar(SnackBar(content: Text(message)));
  }

  Future<void> _toggleRecord() async {
    if (!asrSupported) {
      _sack('Speech to text runs on the Android app.');
      return;
    }
    if (_recording) {
      await _stopRecord();
    } else {
      await _startRecord();
    }
  }

  Future<void> _startRecord() async {
    if (_busy || _recording) return;
    if (!_modelReady) {
      _openModels();
      return;
    }
    final bool granted = await requestMicrophonePermission();
    if (!mounted) return;
    if (!granted) {
      _sack('Microphone permission is required to record.');
      return;
    }
    try {
      final String dir = await outputDirectory();
      final String path =
          '$dir/autowrite_${DateTime.now().millisecondsSinceEpoch}.wav';
      await _rec.start(
        const RecordConfig(
          encoder: AudioEncoder.wav,
          sampleRate: 16000,
          numChannels: 1,
        ),
        path: path,
      );
      setState(() {
        _recording = true;
        _seconds = 0;
        _status = '';
      });
      _ticker?.cancel();
      _ticker = Timer.periodic(const Duration(seconds: 1), (Timer t) {
        if (!mounted) return;
        setState(() => _seconds++);
      });
    } catch (e) {
      _sack('Could not start recording: $e');
    }
  }

  Future<void> _stopRecord() async {
    _ticker?.cancel();
    _ticker = null;
    setState(() => _recording = false);
    String? path;
    try {
      path = await _rec.stop();
    } catch (_) {}
    if (path == null) {
      setState(() => _status = 'Recording was empty.');
      return;
    }
    await _transcribe(path);
  }

  Future<void> _transcribe(String wavPath) async {
    setState(() {
      _busy = true;
      _status = widget.state.t('autowrite.transcribing');
    });
    try {
      final String modelDir =
          await modelPackPath(kModelPackSpecs[kAsrPackId]!);
      final String text = await transcribeWav(
        modelDir: modelDir,
        wavBytes: await File(wavPath).readAsBytes(),
      );
      if (!mounted) return;
      setState(() {
        _busy = false;
        _status = text.isEmpty ? widget.state.t('autowrite.nothing') : '';
        if (text.isNotEmpty) _text.text = text;
      });
    } catch (e) {
      if (!mounted) return;
      setState(() {
        _busy = false;
        _status = 'Error: $e';
      });
    }
  }

  void _openModels() {
    Navigator.of(context).push(
      MaterialPageRoute<void>(
        builder: (_) => ModelsPage(state: widget.state, engine: 'Auto Write'),
      ),
    );
  }

  Future<void> _saveNote() async {
    final String text = _text.text.trim();
    if (text.isEmpty) {
      _sack(widget.state.t('autowrite.nothing'));
      return;
    }
    await saveNote(Note(
      id: DateTime.now().microsecondsSinceEpoch.toString(),
      text: text,
      createdAt: DateTime.now(),
    ));
    _text.clear();
    await _reloadNotes();
    _sack(widget.state.t('autowrite.saved'));
  }

  void _openNotes() {
    showModalBottomSheet<void>(
      context: context,
      backgroundColor: C.card,
      isScrollControlled: true,
      shape: const RoundedRectangleBorder(
        borderRadius: BorderRadius.vertical(top: Radius.circular(24)),
      ),
      builder: (_) => _NotesSheet(
        notes: _notes,
        onDelete: _deleteNote,
        title: widget.state.t('autowrite.notes'),
        emptyLabel: widget.state.t('autowrite.emptyNotes'),
        deleteLabel: widget.state.t('autowrite.delete'),
      ),
    );
  }

  Future<void> _deleteNote(Note note) async {
    await deleteNote(note.id);
    if (!mounted) return;
    Navigator.of(context).pop();
    await _reloadNotes();
    _openNotes();
  }

  @override
  Widget build(BuildContext context) {
    final StudioState state = widget.state;
    return Stack(
      children: [
        const Positioned.fill(
          child: IgnorePointer(child: AntBackground(count: 6)),
        ),
        SafeArea(
          bottom: false,
          child: ListView(
            padding: const EdgeInsets.only(bottom: 24),
            children: [
              PageHeader(
                title: state.t('autowrite.title'),
                actions: [
                  RoundIconButton(
                    icon: Icons.notes_rounded,
                    onTap: _openNotes,
                  ),
                  RoundIconButton(
                    icon: Icons.settings_rounded,
                    onTap: _openModels,
                  ),
                ],
              ),
              Padding(
                padding: const EdgeInsets.symmetric(horizontal: 16),
                child: _ModelBanner(
                  checked: _modelChecked,
                  ready: _modelReady,
                  canAsr: asrSupported,
                  onInstall: _openModels,
                  missingLabel: state.t('autowrite.needModel'),
                  installLabel: state.t('models.download'),
                ),
              ),
              const SizedBox(height: 16),
              Padding(
                padding: const EdgeInsets.symmetric(horizontal: 16),
                child: _RecordMeter(
                  supported: asrSupported,
                  recording: _recording,
                  seconds: _seconds,
                  onTap: _toggleRecord,
                  label: state.t(
                      _recording ? 'autowrite.stop' : 'autowrite.record'),
                ),
              ),
              if (_status.isNotEmpty)
                Padding(
                  padding: const EdgeInsets.fromLTRB(24, 14, 24, 0),
                  child: Row(
                    children: [
                      if (_busy) ...[
                        const SizedBox(
                            width: 14,
                            height: 14,
                            child: CircularProgressIndicator(
                                strokeWidth: 2, color: C.ocean)),
                        const SizedBox(width: 10),
                      ],
                      Expanded(
                        child: Text(
                          _status,
                          style: TextStyle(
                              fontSize: 13, color: C.muted, height: 1.4),
                        ),
                      ),
                    ],
                  ),
                ),
              const SizedBox(height: 16),
              Padding(
                padding: const EdgeInsets.symmetric(horizontal: 16),
                child: StudioCard(
                  padding: const EdgeInsets.fromLTRB(16, 6, 8, 12),
                  radius: 26,
                  child: Column(
                    crossAxisAlignment: CrossAxisAlignment.stretch,
                    children: [
                      TextField(
                        controller: _text,
                        maxLines: 7,
                        minLines: 3,
                        style: TextStyle(
                            fontSize: 16, height: 1.5, color: C.text),
                        decoration: InputDecoration(
                          hintText: state.t('autowrite.hint'),
                          hintStyle: const TextStyle(fontSize: 13),
                          border: InputBorder.none,
                        ),
                      ),
                      const SizedBox(height: 2),
                      Row(
                        children: [
                          Expanded(
                            child: PillButton(
                              label: state.t('autowrite.save'),
                              icon: Icons.save_rounded,
                              onTap: _busy ? null : _saveNote,
                            ),
                          ),
                        ],
                      ),
                    ],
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

class _ModelBanner extends StatelessWidget {
  const _ModelBanner({
    required this.checked,
    required this.ready,
    required this.canAsr,
    required this.onInstall,
    required this.missingLabel,
    required this.installLabel,
  });

  final bool checked;
  final bool ready;
  final bool canAsr;
  final VoidCallback onInstall;
  final String missingLabel;
  final String installLabel;

  @override
  Widget build(BuildContext context) {
    if (!canAsr) {
      return _banner(
        Icons.info_outline_rounded,
        'Speech to text is available in the Android app.',
        null,
      );
    }
    if (!checked) return const SizedBox.shrink();
    if (!ready) {
      return _banner(Icons.download_rounded, missingLabel, onInstall);
    }
    return const SizedBox.shrink();
  }

  Widget _banner(IconData icon, String message, VoidCallback? action) {
    return StudioCard(
      padding: const EdgeInsets.fromLTRB(14, 10, 14, 10),
      radius: 18,
      child: Row(
        children: [
          Icon(icon, size: 20, color: C.ocean),
          const SizedBox(width: 10),
          Expanded(
            child: Text(
              message,
              style: TextStyle(fontSize: 12.5, height: 1.4, color: C.text),
            ),
          ),
          if (action != null) ...[
            const SizedBox(width: 6),
            TextButton(
              onPressed: action,
              style: TextButton.styleFrom(
                padding: const EdgeInsets.symmetric(horizontal: 10),
                minimumSize: const Size(0, 32),
                tapTargetSize: MaterialTapTargetSize.shrinkWrap,
              ),
              child: Text(installLabel, style: const TextStyle(fontSize: 13)),
            ),
          ],
        ],
      ),
    );
  }
}

class _RecordMeter extends StatelessWidget {
  const _RecordMeter({
    required this.supported,
    required this.recording,
    required this.seconds,
    required this.onTap,
    required this.label,
  });

  final bool supported;
  final bool recording;
  final int seconds;
  final VoidCallback onTap;
  final String label;

  String _two(int v) => v.toString().padLeft(2, '0');

  @override
  Widget build(BuildContext context) {
    return StudioCard(
      padding: const EdgeInsets.symmetric(vertical: 20),
      radius: 28,
      child: Column(
        children: [
          if (supported) ...[
            GestureDetector(
              key: TutorialKeys.autoWriteRecord,
              onTap: onTap,
              child: Container(
                width: 88,
                height: 88,
                decoration: BoxDecoration(
                  shape: BoxShape.circle,
                  color: recording ? C.ocean : C.cardHigh,
                  border: Border.all(color: C.stroke, width: 1),
                ),
                child: Icon(
                  recording
                      ? Icons.stop_rounded
                      : Icons.mic_rounded,
                  size: 38,
                  color: recording ? C.onText : C.text,
                ),
              ),
            ),
            const SizedBox(height: 14),
            Text(
              recording
                  ? '${_two(seconds ~/ 60)}:${_two(seconds % 60)}'
                  : label,
              style: TextStyle(
                fontSize: recording ? 26 : 16,
                fontWeight: FontWeight.w700,
                color: recording ? C.ocean : C.text,
              ),
            ),
            if (recording)
              Padding(
                padding: const EdgeInsets.only(top: 6),
                child: Text(
                  'Listening…',
                  style: TextStyle(fontSize: 12, color: C.muted),
                ),
              ),
          ] else
            Text(
              'Voice recording is unavailable on the web demo — type your note below.',
              textAlign: TextAlign.center,
              style: TextStyle(fontSize: 13, color: C.muted, height: 1.5),
            ),
        ],
      ),
    );
  }
}

class _NotesSheet extends StatelessWidget {
  const _NotesSheet({
    required this.notes,
    required this.onDelete,
    required this.title,
    required this.emptyLabel,
    required this.deleteLabel,
  });

  final List<Note> notes;
  final void Function(Note note) onDelete;
  final String title;
  final String emptyLabel;
  final String deleteLabel;

  @override
  Widget build(BuildContext context) {
    final Map<String, List<Note>> byDay = <String, List<Note>>{};
    for (final Note note in notes) {
      final DateTime d = note.createdAt.toLocal();
      final String key =
          '${d.year}-${d.month.toString().padLeft(2, '0')}-${d.day.toString().padLeft(2, '0')}';
      byDay.putIfAbsent(key, () => <Note>[]).add(note);
    }
    return SafeArea(
      child: DraggableScrollableSheet(
        expand: false,
        initialChildSize: 0.7,
        maxChildSize: 0.95,
        builder: (BuildContext context, ScrollController controller) {
          return Column(
            crossAxisAlignment: CrossAxisAlignment.start,
            children: [
              Padding(
                padding: const EdgeInsets.fromLTRB(20, 18, 20, 8),
                child: Row(
                  children: [
                    Expanded(
                      child: Text(
                        title,
                        style: const TextStyle(
                            fontSize: 22, fontWeight: FontWeight.w700),
                      ),
                    ),
                    Text(
                      '${notes.length}',
                      style: TextStyle(
                          fontSize: 14, color: C.muted),
                    ),
                  ],
                ),
              ),
              Divider(color: C.stroke, height: 1),
              Expanded(
                child: notes.isEmpty
                    ? Center(
                        child: Text(
                          emptyLabel,
                          style: TextStyle(color: C.muted),
                        ),
                      )
                    : ListView(
                        controller: controller,
                        padding: const EdgeInsets.fromLTRB(16, 8, 16, 24),
                        children: [
                          for (final MapEntry<String, List<Note>> day
                              in byDay.entries) ...[
                            Padding(
                              padding:
                                  const EdgeInsets.only(top: 14, bottom: 8),
                              child: Text(
                                day.key,
                                style: const TextStyle(
                                    fontSize: 13,
                                    fontWeight: FontWeight.w700,
                                    color: C.ocean),
                              ),
                            ),
                            for (final Note note in day.value)
                              StudioCard(
                                padding: const EdgeInsets.fromLTRB(14, 10, 6, 10),
                                radius: 16,
                                child: Row(
                                  children: [
                                    Text(
                                      _hhmm(note.createdAt),
                                      style: TextStyle(
                                          fontSize: 12, color: C.muted),
                                    ),
                                    const SizedBox(width: 12),
                                    Expanded(
                                      child: Text(
                                        note.text,
                                        style: const TextStyle(
                                            fontSize: 14, height: 1.4),
                                      ),
                                    ),
                                    IconButton(
                                      tooltip: deleteLabel,
                                      icon: const Icon(
                                          Icons.delete_outline_rounded,
                                          size: 20),
                                      color: C.muted,
                                      onPressed: () => onDelete(note),
                                    ),
                                  ],
                                ),
                              ),
                            const SizedBox(height: 6),
                          ],
                        ],
                      ),
              ),
            ],
          );
        },
      ),
    );
  }

  String _hhmm(DateTime t) {
    final DateTime d = t.toLocal();
    return '${d.hour.toString().padLeft(2, '0')}:${d.minute.toString().padLeft(2, '0')}';
  }
}