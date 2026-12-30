import 'package:flutter/material.dart';

import 'pages/auth_page.dart';
import 'pages/clone_page.dart';
import 'pages/auto_write_page.dart';
import 'pages/home_page.dart';
import 'pages/more_page.dart';
import 'pages/onboarding_page.dart';
import 'pages/permission_gate_page.dart';
import 'pages/settings_page.dart';
import 'pages/tts_page.dart';
import 'services/prefs.dart';
import 'services/sfx.dart';
import 'state.dart';
import 'theme.dart';
import 'tutorial.dart';
import 'widgets/ant_background.dart';

Future<void> main() async {
  WidgetsFlutterBinding.ensureInitialized();
  final StudioPrefs prefs = await StudioPrefs.load();
  runApp(StudioApp(prefs: prefs));
}

class StudioApp extends StatefulWidget {
  const StudioApp({super.key, this.prefs, this.state});

  /// Loaded in `main()`; `null` in widget tests.
  final StudioPrefs? prefs;

  /// Injected by widget tests; `null` in the real app.
  final StudioState? state;

  @override
  State<StudioApp> createState() => _StudioAppState();
}

class _StudioAppState extends State<StudioApp> with WidgetsBindingObserver {
  late final StudioState _state =
      widget.state ?? StudioState(prefs: widget.prefs);

  /// Mirrors [StudioState.grayMode] so only the theme (MaterialApp) rebuilds
  /// when Black / Gray is switched; the pages repaint from the same frame.
  final ValueNotifier<bool> _gray = ValueNotifier<bool>(false);
  bool _tutorialHandled = false;
  late final PageController _pages;
  int _shownTab = 0;

  @override
  void initState() {
    super.initState();
    const Map<String, int> screens = {
      'home': 0,
      'downloader': 1,
      'autowrite': 1,
      'tts': 2,
      'clone': 3,
      'more': 4,
      'settings': 4,
    };
    final String screen = Uri.base.queryParameters['screen'] ?? '';
    final int? tab = screens[screen];
    if (screen == 'onboarding') {
      // Deep link straight to the start of the flow: Get Started -> Permissions -> Auth -> Home.
    } else if (screen == 'auth') {
      _state.permissionsDone = true;
      _state.notificationsGranted = true;
      _state.storageGranted = true;
      _state.microphoneGranted = true;
      _state.onboarded = true;
      _state.authed = false;
    } else if (screen == 'tutorial') {
      // Deep link: jump past the gate and replay the first-run walkthrough.
      _state.permissionsDone = true;
      _state.notificationsGranted = true;
      _state.storageGranted = true;
      _state.microphoneGranted = true;
      _state.onboarded = true;
      _state.authed = true;
      _state.tutorialDone = false;
      _state.tutorialActive = true;
    } else if (tab != null) {
      // Deep links are a demo aid: they jump straight past the gate.
      _state.permissionsDone = true;
      _state.notificationsGranted = true;
      _state.storageGranted = true;
      _state.microphoneGranted = true;
      _state.onboarded = true;
      _state.authed = true;
      _state.tutorialDone = true;
      _state.tab = tab;
      _shownTab = tab;
      _state.settingsAsRoot = screen == 'settings';
    }
    _pages = PageController(initialPage: _shownTab);
    _gray.value = _state.grayMode;
    _state.addListener(_onStateChanged);
    WidgetsBinding.instance.addObserver(this);
    if (screen != 'onboarding' && _state.permissionsDone) {
      _state.restorePermissions();
    }
  }

  @override
  void didChangeAppLifecycleState(AppLifecycleState lifecycle) {
    if (lifecycle == AppLifecycleState.resumed &&
        _state.authed &&
        _state.permissionsDone) {
      _state.pullBotJobs(silent: true);
    }
  }

  void _onStateChanged() {
    if (_gray.value != _state.grayMode) _gray.value = _state.grayMode;
    if (_state.authed &&
        _state.permissionsDone &&
        !_state.tutorialDone &&
        !_state.tutorialActive &&
        !_tutorialHandled) {
      _tutorialHandled = true;
      _state.startTutorial();
    }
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
    WidgetsBinding.instance.removeObserver(this);
    _state.removeListener(_onStateChanged);
    _pages.dispose();
    _gray.dispose();
    _state.dispose();
    super.dispose();
  }

  @override
  Widget build(BuildContext context) {
    return ValueListenableBuilder<bool>(
      valueListenable: _gray,
      builder: (BuildContext context, bool gray, Widget? _) => MaterialApp(
        title: 'ANT Studio App',
        debugShowCheckedModeBanner: false,
        theme: studioTheme(gray: gray),
        builder: (BuildContext context, Widget? child) =>
            _TapSoundScope(child: child ?? const SizedBox.shrink()),
        home: AnimatedBuilder(
          animation: _state,
          builder: (context, _) {
            if (!_state.onboarded) return OnboardingPage(state: _state);
            if (!_state.permissionsDone)
              return PermissionGatePage(state: _state);
            if (!_state.authed) return AuthPage(state: _state);
            if (_state.settingsAsRoot) {
              return _PhoneShell(child: SettingsPage(state: _state));
            }
            return _PhoneShell(
              child: Stack(
                children: [
                  _homeShell(),
                  if (_state.tutorialActive) TutorialOverlay(state: _state),
                ],
              ),
            );
          },
        ),
      ),
    );
  }

  Widget _homeShell() {
    return Scaffold(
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
                AutoWritePage(state: _state),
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
        child: KeyedSubtree(
          key: TutorialKeys.bottomNav,
          child: StudioBottomNav(index: _state.tab, onChanged: _state.go),
        ),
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

/// Turns a tap into a soft click sound.
///
/// Watches pointer events at the app root: a press released within a short
/// window and without drifting is a tap, so scrolling and long-presses stay
/// silent. [Sfx.click] itself is a no-op in Night mode.
class _TapSoundScope extends StatefulWidget {
  const _TapSoundScope({required this.child});
  final Widget child;

  @override
  State<_TapSoundScope> createState() => _TapSoundScopeState();
}

class _TapSoundScopeState extends State<_TapSoundScope> {
  static const double _dragSlop = 16;
  static const int _maxTapMs = 500;

  Offset _down = Offset.zero;
  DateTime _downAt = DateTime.fromMillisecondsSinceEpoch(0);

  @override
  Widget build(BuildContext context) {
    return Listener(
      behavior: HitTestBehavior.translucent,
      onPointerDown: (PointerDownEvent event) {
        _down = event.position;
        _downAt = DateTime.now();
      },
      onPointerMove: (PointerMoveEvent event) {
        if ((event.position - _down).distance > _dragSlop) {
          _downAt = DateTime.fromMillisecondsSinceEpoch(0);
        }
      },
      onPointerUp: (PointerUpEvent event) {
        final int ms = DateTime.now().difference(_downAt).inMilliseconds;
        final bool drifted = (event.position - _down).distance > _dragSlop;
        if (ms >= 0 && ms <= _maxTapMs && !drifted) {
          Sfx.click();
        }
        _downAt = DateTime.fromMillisecondsSinceEpoch(0);
      },
      child: widget.child,
    );
  }
}
