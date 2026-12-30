import 'package:flutter/material.dart';

import '../state.dart';
import '../theme.dart';

class SettingsPage extends StatelessWidget {
  const SettingsPage({super.key, required this.state});
  final StudioState state;

  @override
  Widget build(BuildContext context) {
    return Scaffold(
      appBar: AppBar(
        backgroundColor: C.bg,
        title: const Text('Settings',
            style: TextStyle(fontSize: 24, fontWeight: FontWeight.w700)),
      ),
      body: AnimatedBuilder(
        animation: state,
        builder: (context, _) {
          return ListView(
            padding: const EdgeInsets.fromLTRB(16, 4, 16, 24),
            children: [
              const Padding(
                padding: EdgeInsets.only(left: 4, bottom: 10),
                child: Text('Models',
                    style: TextStyle(fontSize: 13, fontWeight: FontWeight.w600, color: C.muted)),
              ),
              for (final ModelPack pack in kModelPacks) ...[
                _ModelRow(pack: pack, onDownload: () => state.downloadPack(pack)),
                const SizedBox(height: 10),
              ],
            ],
          );
        },
      ),
    );
  }
}

class _ModelRow extends StatelessWidget {
  const _ModelRow({required this.pack, required this.onDownload});
  final ModelPack pack;
  final VoidCallback onDownload;

  @override
  Widget build(BuildContext context) {
    final bool busy = pack.progress > 0;
    return StudioCard(
      padding: const EdgeInsets.all(14),
      radius: 22,
      child: Column(
        children: [
          Row(
            children: [
              Expanded(
                child: Column(
                  crossAxisAlignment: CrossAxisAlignment.start,
                  children: [
                    Text(pack.title,
                        style: const TextStyle(fontSize: 14, fontWeight: FontWeight.w600)),
                    const SizedBox(height: 2),
                    Text('${pack.subtitle} · ${pack.sizeLabel}',
                        style: const TextStyle(fontSize: 12, color: C.muted)),
                  ],
                ),
              ),
              const SizedBox(width: 10),
              if (pack.installed)
                const Icon(Icons.check_circle_rounded, color: C.ocean)
              else if (busy)
                SizedBox(
                  width: 36,
                  height: 36,
                  child: CircularProgressIndicator(
                    value: pack.progress,
                    strokeWidth: 3,
                    color: C.ocean,
                    backgroundColor: C.cardHigh,
                  ),
                )
              else
                FilledButton(
                  onPressed: onDownload,
                  style: FilledButton.styleFrom(
                    padding: const EdgeInsets.symmetric(horizontal: 16, vertical: 10),
                    textStyle: const TextStyle(fontSize: 13, fontWeight: FontWeight.w600),
                  ),
                  child: const Text('Download'),
                ),
            ],
          ),
          if (busy) ...[
            const SizedBox(height: 10),
            ClipRRect(
              borderRadius: BorderRadius.circular(999),
              child: LinearProgressIndicator(
                value: pack.progress,
                minHeight: 5,
                backgroundColor: C.cardHigh,
                color: C.ocean,
              ),
            ),
          ],
        ],
      ),
    );
  }
}
