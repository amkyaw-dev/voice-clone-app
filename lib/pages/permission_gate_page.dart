import 'package:flutter/material.dart';

import '../state.dart';
import '../theme.dart';
import '../widgets/ant_background.dart';

/// First screen after install: Notification + Storage must be granted before
/// the rest of the app unlocks.
class PermissionGatePage extends StatelessWidget {
  const PermissionGatePage({super.key, required this.state});
  final StudioState state;

  @override
  Widget build(BuildContext context) {
    final bool ready = state.allPermissionsGranted;
    return Scaffold(
      body: Stack(
        children: [
          const Positioned.fill(
            child: IgnorePointer(child: AntBackground(count: 5)),
          ),
          Center(
            child: SizedBox(
              width: 430,
              child: SingleChildScrollView(
                padding: const EdgeInsets.all(24),
                child: Column(
                  children: [
                    const SizedBox(height: 48),
                    Container(
                      width: 84,
                      height: 84,
                      decoration: BoxDecoration(
                        shape: BoxShape.circle,
                        color: C.cardHigh,
                        border:
                            Border.all(color: Theme.of(context).dividerColor),
                      ),
                      child: Icon(Icons.verified_user_outlined,
                          size: 38, color: C.text),
                    ),
                    const SizedBox(height: 20),
                    Text('Permissions',
                        style: TextStyle(
                            fontSize: 28, fontWeight: FontWeight.w700)),
                    const SizedBox(height: 8),
                    Text(
                      'ANT Studio App needs Notification, Storage and Microphone access before it can start.',
                      textAlign: TextAlign.center,
                      style:
                          TextStyle(fontSize: 13, color: C.muted, height: 1.5),
                    ),
                    const SizedBox(height: 24),
                    _PermissionTile(
                      icon: Icons.notifications_none_rounded,
                      title: 'Notification permission',
                      subtitle:
                          'Alerts for finished downloads and generated audio',
                      granted: state.notificationsGranted,
                      onAllow: () => state.setNotifications(true),
                    ),
                    const SizedBox(height: 12),
                    _PermissionTile(
                      icon: Icons.folder_outlined,
                      title: 'Storage permission',
                      subtitle:
                          'Save models, audio and video files on this device',
                      granted: state.storageGranted,
                      onAllow: () => state.setStorage(true),
                    ),
                    const SizedBox(height: 12),
                    _PermissionTile(
                      icon: Icons.mic_none_rounded,
                      title: 'Microphone permission',
                      subtitle: 'Record your voice for Voice Clone',
                      granted: state.microphoneGranted,
                      onAllow: () => state.setMicrophone(true),
                    ),
                    const SizedBox(height: 28),
                    PillButton(
                      label: 'Continue',
                      busy: false,
                      onTap: ready ? state.finishPermissions : null,
                    ),
                    const SizedBox(height: 8),
                    Text(
                      ready
                          ? 'All permissions granted'
                          : 'Grant all permissions to continue',
                      style: TextStyle(fontSize: 12, color: C.muted),
                    ),
                    const SizedBox(height: 32),
                  ],
                ),
              ),
            ),
          ),
        ],
      ),
    );
  }
}

class _PermissionTile extends StatelessWidget {
  const _PermissionTile({
    required this.icon,
    required this.title,
    required this.subtitle,
    required this.granted,
    required this.onAllow,
  });

  final IconData icon;
  final String title;
  final String subtitle;
  final bool granted;
  final VoidCallback onAllow;

  @override
  Widget build(BuildContext context) {
    return StudioCard(
      padding: const EdgeInsets.all(16),
      radius: 22,
      child: Row(
        children: [
          Icon(icon, size: 22, color: C.text),
          const SizedBox(width: 12),
          Expanded(
            child: Column(
              crossAxisAlignment: CrossAxisAlignment.start,
              children: [
                Text(title,
                    style: const TextStyle(
                        fontSize: 14, fontWeight: FontWeight.w600)),
                const SizedBox(height: 2),
                Text(subtitle, style: TextStyle(fontSize: 11, color: C.muted)),
              ],
            ),
          ),
          const SizedBox(width: 10),
          if (granted)
            Icon(Icons.check_circle_rounded, color: C.ocean)
          else
            FilledButton(
              onPressed: onAllow,
              style: FilledButton.styleFrom(
                padding:
                    const EdgeInsets.symmetric(horizontal: 16, vertical: 10),
                textStyle:
                    const TextStyle(fontSize: 13, fontWeight: FontWeight.w600),
              ),
              child: const Text('Allow'),
            ),
        ],
      ),
    );
  }
}
