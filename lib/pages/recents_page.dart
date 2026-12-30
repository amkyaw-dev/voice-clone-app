import 'package:flutter/material.dart';

import '../services/file_store.dart';
import '../state.dart';
import '../theme.dart';
import '../widgets/ant_background.dart';

/// Files stored in the app output folder (downloads, subtitles, TTS audio).
class RecentsPage extends StatefulWidget {
  const RecentsPage({super.key, required this.state, this.audioOnly = false});

  final StudioState state;
  final bool audioOnly;

  @override
  State<RecentsPage> createState() => _RecentsPageState();
}

class _RecentsPageState extends State<RecentsPage> {
  @override
  void initState() {
    super.initState();
    WidgetsBinding.instance
        .addPostFrameCallback((_) => widget.state.refreshOutputs());
  }

  Future<void> _delete(BuildContext context, OutputFile file) async {
    final ScaffoldMessengerState messenger = ScaffoldMessenger.of(context);
    await widget.state.removeOutput(file);
    messenger.showSnackBar(
      SnackBar(
        behavior: SnackBarBehavior.floating,
        duration: const Duration(seconds: 2),
        content: Text('${file.name} ကို ဖျက်လိုက်ပါပြီ'),
      ),
    );
  }

  @override
  Widget build(BuildContext context) {
    final StudioState state = widget.state;
    return Scaffold(
      appBar: AppBar(
        backgroundColor: C.bg,
        title: Text('Recent files',
            style: const TextStyle(fontSize: 22, fontWeight: FontWeight.w700)),
        actions: [
          Padding(
            padding: const EdgeInsets.only(right: 16),
            child: RoundIconButton(
              icon: Icons.refresh_rounded,
              onTap: state.refreshOutputs,
            ),
          ),
        ],
      ),
      body: Stack(
        children: [
          const Positioned.fill(
            child: IgnorePointer(child: AntBackground(count: 5)),
          ),
          AnimatedBuilder(
            animation: state,
            builder: (BuildContext context, Widget? _) {
              final List<OutputFile> files = widget.audioOnly
                  ? state.outputs.where((OutputFile f) => f.isAudio).toList()
                  : state.outputs;
              if (!state.outputsLoaded) {
                return Center(
                  child: Text('Loading…',
                      style: TextStyle(color: C.muted, fontSize: 13)),
                );
              }
              if (files.isEmpty) {
                return Center(
                  child: Padding(
                    padding: const EdgeInsets.all(24),
                    child: Text(
                      'ဖိုင်မရှိသေးပါ။ Download သို့မဟုတ် TTS ဖြင့် ထုတ်ထားသမျှ ဒီမှာ ပေါ်လာမည်။',
                      textAlign: TextAlign.center,
                      style:
                          TextStyle(color: C.muted, fontSize: 13, height: 1.6),
                    ),
                  ),
                );
              }
              return ListView.separated(
                padding: const EdgeInsets.fromLTRB(16, 8, 16, 24),
                itemCount: files.length,
                separatorBuilder: (_, __) => const SizedBox(height: 10),
                itemBuilder: (BuildContext context, int i) {
                  final OutputFile f = files[i];
                  final bool playing =
                      state.playing && state.playingPath == f.path;
                  return StudioCard(
                    onTap: f.isAudio ? () => state.playAudio(f.path) : null,
                    padding: const EdgeInsets.symmetric(
                        horizontal: 14, vertical: 12),
                    radius: 20,
                    child: Row(
                      children: [
                        Icon(
                          f.isAudio
                              ? (playing
                                  ? Icons.stop_circle_rounded
                                  : Icons.play_circle_rounded)
                              : Icons.insert_drive_file_outlined,
                          color: C.text,
                          size: 22,
                        ),
                        const SizedBox(width: 12),
                        Expanded(
                          child: Column(
                            crossAxisAlignment: CrossAxisAlignment.start,
                            children: [
                              Text(f.name,
                                  maxLines: 1,
                                  overflow: TextOverflow.ellipsis,
                                  style: const TextStyle(
                                      fontSize: 13,
                                      fontWeight: FontWeight.w600)),
                              const SizedBox(height: 2),
                              Text(
                                '${f.sizeLabel} · ${f.modified.toString().substring(0, 16)}',
                                style: TextStyle(fontSize: 11, color: C.muted),
                              ),
                            ],
                          ),
                        ),
                        IconButton(
                          icon: Icon(Icons.delete_outline_rounded,
                              size: 18, color: C.muted),
                          tooltip: 'Delete',
                          onPressed: () => _delete(context, f),
                        ),
                      ],
                    ),
                  );
                },
              );
            },
          ),
        ],
      ),
    );
  }
}
