import 'package:flutter/foundation.dart';
import 'package:flutter/material.dart';

import '../state.dart';
import '../theme.dart';
import '../widgets/ant_background.dart';

/// Real model weight downloads (HuggingFace) with live progress per pack.
class ModelsPage extends StatefulWidget {
  const ModelsPage({super.key, required this.state, this.engine});

  final StudioState state;

  /// When set, only packs of that engine are listed.
  final String? engine;

  @override
  State<ModelsPage> createState() => _ModelsPageState();
}

class _ModelsPageState extends State<ModelsPage> {
  @override
  void initState() {
    super.initState();
    widget.state.refreshModelPacks();
  }

  @override
  Widget build(BuildContext context) {
    final List<ModelPack> packs = kModelPacks
        .where((ModelPack p) =>
            widget.engine == null || p.engineId == widget.engine)
        .toList();
    return Scaffold(
      appBar: AppBar(
        backgroundColor: Theme.of(context).scaffoldBackgroundColor,
        title: Text(
          widget.engine ?? widget.state.t('models.title'),
          style: const TextStyle(fontSize: 20, fontWeight: FontWeight.w700),
        ),
      ),
      body: Stack(
        children: [
          const Positioned.fill(
            child: IgnorePointer(child: AntBackground(count: 5)),
          ),
          AnimatedBuilder(
            animation: widget.state,
            builder: (BuildContext context, Widget? _) {
              return ListView(
                padding: const EdgeInsets.fromLTRB(16, 4, 16, 28),
                children: [
                  Text(
                    kIsWeb
                        ? 'Weights run on ONNX Runtime, which needs the Android app — '
                            'the web demo cannot download or run them. '
                            'ဒီ website မှာ Model မရ Download နိုင်ပါ — Android APK မှာ သုံးပါ။'
                        : widget.state.t('models.note'),
                    style: TextStyle(fontSize: 12, color: C.muted, height: 1.6),
                  ),
                  const SizedBox(height: 14),
                  for (final ModelPack pack in packs) ...[
                    _PackCard(state: widget.state, pack: pack),
                    const SizedBox(height: 12),
                  ],
                ],
              );
            },
          ),
        ],
      ),
    );
  }
}

class _PackCard extends StatelessWidget {
  const _PackCard({required this.state, required this.pack});

  final StudioState state;
  final ModelPack pack;

  @override
  Widget build(BuildContext context) {
    final bool downloading = pack.downloading;
    final int percent = (pack.progress * 100).round();
    return StudioCard(
      padding: const EdgeInsets.all(16),
      radius: 24,
      child: Column(
        crossAxisAlignment: CrossAxisAlignment.start,
        children: [
          Row(
            children: [
              Expanded(
                child: Column(
                  crossAxisAlignment: CrossAxisAlignment.start,
                  children: [
                    Text(pack.title,
                        style: const TextStyle(
                            fontSize: 15, fontWeight: FontWeight.w600)),
                    const SizedBox(height: 3),
                    Text(pack.subtitle,
                        style: TextStyle(fontSize: 12, color: C.muted)),
                    const SizedBox(height: 2),
                    Text(pack.sizeLabel,
                        style: TextStyle(fontSize: 11, color: C.muted)),
                  ],
                ),
              ),
              if (pack.installed)
                Icon(Icons.check_circle_rounded, color: C.ocean)
              else
                Icon(Icons.cloud_download_outlined, color: C.muted),
            ],
          ),
          if (downloading) ...[
            const SizedBox(height: 12),
            ClipRRect(
              borderRadius: BorderRadius.circular(999),
              child: LinearProgressIndicator(
                value: pack.progress > 0 ? pack.progress : null,
                minHeight: 6,
                backgroundColor: C.cardHigh,
                color: C.ocean,
              ),
            ),
            const SizedBox(height: 8),
            Row(
              children: [
                Expanded(
                  child: Text('$percent%',
                      style: TextStyle(fontSize: 12, color: C.muted)),
                ),
                TextButton(
                  onPressed: () => state.cancelPack(pack),
                  child: Text(state.t('models.cancel'),
                      style: TextStyle(fontSize: 13, color: C.muted)),
                ),
              ],
            ),
          ] else ...[
            if (pack.error != null) ...[
              const SizedBox(height: 8),
              Text(pack.error!, style: TextStyle(fontSize: 11, color: C.ocean)),
            ],
            const SizedBox(height: 12),
            Row(
              children: [
                Expanded(
                  child: FilledButton(
                    onPressed: pack.installed || kIsWeb
                        ? null
                        : () => state.downloadPack(pack),
                    style: FilledButton.styleFrom(
                      padding: const EdgeInsets.symmetric(vertical: 12),
                      textStyle: const TextStyle(
                          fontSize: 14, fontWeight: FontWeight.w600),
                    ),
                    child: Text(
                      pack.installed
                          ? '${state.t('models.installed')} · ${pack.sizeLabel}'
                          : kIsWeb
                              ? 'Android APK မှာ Download လုပ်ပါ'
                              : state.t('models.download'),
                    ),
                  ),
                ),
                if (pack.installed) ...[
                  const SizedBox(width: 10),
                  IconButton(
                    tooltip: state.t('models.delete'),
                    onPressed: () => state.deletePack(pack),
                    icon: Icon(Icons.delete_outline_rounded, color: C.muted),
                  ),
                ],
              ],
            ),
          ],
        ],
      ),
    );
  }
}
