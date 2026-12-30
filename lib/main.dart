import 'package:flutter/material.dart';

import 'pages/clone_page.dart';
import 'pages/downloader_page.dart';
import 'pages/home_page.dart';
import 'pages/more_page.dart';
import 'pages/onboarding_page.dart';
import 'pages/permission_gate_page.dart';
import 'pages/settings_page.dart';
import 'pages/tts_page.dart';
import 'state.dart';
import 'theme.dart';
import 'widgets/ant_background.dart';

void main() => runApp(const StudioApp());

class StudioApp extends StatefulWidget {
  const StudioApp({super.key});

  @override
  State<StudioApp> createState() => _StudioAppState();
}

class _StudioAppState extends State<StudioApp> {
  final StudioState _state = StudioState();
  late final PageController _pages;
  int _shownTab = 0;

  @override
  void initState() {
    super.initState();
    const Map<String, int> screens = {
      'home': 0,
      'downloader': 1,
      'tts': 2,
      'clone': 3,
      'more': 4,
      'settings': 4,
    };
    final String screen = Uri.base.queryParameters['screen'] ?? '';
    final int? tab = screens[screen];
    if (screen == 'onboarding') {
      // Deep link straight to the Get Started screen.
      _state.permissionsDone = true;
      _state.notificationsGranted = true;
      _state.storageGranted = true;
    } else if (tab != null) {
      // Deep links are a demo aid: they jump straight past the gate.
      _state.permissionsDone = true;
      _state.notificationsGranted = true;
      _state.storageGranted = true;
      _state.onboarded = true;
      _state.tab = tab;
      _shownTab = tab;
      _state.settingsAsRoot = screen == 'settings';
    }
    _pages = PageController(initialPage: _shownTab);
    _state.addListener(_onStateChanged);
  }

  void _onStateChanged() {
    if (_state.tab == _shownTab) return;
    _shownTab = _state.tab;
    if (_pages.hasClients) {
      _pages.animateToPage(
        _shownTab,
        duration: const Duration(milliseconds: 280),
        curve: Curves.easeOutCubic,
      );
    }
  }

  @override
  void dispose() {
    _state.removeListener(_onStateChanged);
    _pages.dispose();
    _state.dispose();
    super.dispose();
  }

  @override
  Widget build(BuildContext context) {
    return MaterialApp(
      title: 'Amkyaw AI Studio',
      debugShowCheckedModeBanner: false,
      theme: studioTheme(gray: _state.grayMode),
      home: AnimatedBuilder(
        animation: _state,
        builder: (context, _) {
          if (!_state.permissionsDone) return PermissionGatePage(state: _state);
          if (!_state.onboarded) return OnboardingPage(state: _state);
          if (_state.settingsAsRoot) {
            return _PhoneShell(child: SettingsPage(state: _state));
          }
          return _PhoneShell(
            child: Scaffold(
              body: Stack(
                children: [
                  const Positioned.fill(
                    child: IgnorePointer(child: AntBackground()),
                  ),
                  SafeArea(
                    bottom: false,
                    child: PageView(
                  controller: _pages,
                  physics: const NeverScrollableScrollPhysics(),
                  children: [
                    HomePage(state: _state),
                    DownloaderPage(state: _state),
                    TtsPage(state: _state),
                    ClonePage(state: _state),
                    MorePage(state: _state),
                  ],
                ),
              ),
                ],
              ),
              bottomNavigationBar: SafeArea(
                top: false,
                child: StudioBottomNav(index: _state.tab, onChanged: _state.go),
              ),
            ),
          );
        },
      ),
    );
  }
}

/// Centres the app in a phone-width column on wide screens.
class _PhoneShell extends StatelessWidget {
  const _PhoneShell({required this.child});
  final Widget child;

  @override
  Widget build(BuildContext context) {
    return ColoredBox(
      color: C.bg,
      child: Center(
        child: SizedBox(
          width: 430,
          height: MediaQuery.of(context).size.height,
          child: child,
        ),
      ),
    );
  }
}
