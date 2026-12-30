import 'package:flutter/material.dart';

import 'pages/clone_page.dart';
import 'pages/downloader_page.dart';
import 'pages/home_page.dart';
import 'pages/more_page.dart';
import 'pages/onboarding_page.dart';
import 'pages/tts_page.dart';
import 'state.dart';
import 'theme.dart';

void main() => runApp(const StudioApp());

class StudioApp extends StatefulWidget {
  const StudioApp({super.key});

  @override
  State<StudioApp> createState() => _StudioAppState();
}

class _StudioAppState extends State<StudioApp> {
  final StudioState _state = StudioState();

  @override
  void initState() {
    super.initState();
    const Map<String, int> screens = {
      'home': 0,
      'downloader': 1,
      'tts': 2,
      'clone': 3,
      'more': 4,
    };
    final String screen = Uri.base.queryParameters['screen'] ?? '';
    final int? tab = screens[screen];
    if (tab != null) {
      _state.onboarded = true;
      _state.tab = tab;
    }
  }

  @override
  void dispose() {
    _state.dispose();
    super.dispose();
  }

  @override
  Widget build(BuildContext context) {
    return MaterialApp(
      title: 'Amkyaw AI Studio',
      debugShowCheckedModeBanner: false,
      theme: studioTheme(),
      home: AnimatedBuilder(
        animation: _state,
        builder: (context, _) {
          if (!_state.onboarded) return OnboardingPage(state: _state);
          return _PhoneShell(
            child: Scaffold(
              backgroundColor: C.bg,
              body: SafeArea(
                bottom: false,
                child: IndexedStack(
                  index: _state.tab,
                  children: [
                    HomePage(state: _state),
                    DownloaderPage(state: _state),
                    TtsPage(state: _state),
                    ClonePage(state: _state),
                    MorePage(state: _state),
                  ],
                ),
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
