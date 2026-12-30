# AGENTS.md — ANT Studio App (myanmar_voice_studio)

## Stack
- Flutter 3.50.4 (Dart 3.14), Android minSdk 24, compileSdk 37, JDK 21.
- Repo remote: `origin` -> github.com/amkyaw-dev/voice-clone-app (branch `main`).

## Key code
- `lib/services/downloader*.dart` — yt-dlp downloader (YouTube + TikTok) via
  `MethodChannel('amkyaw/ytdlp')`; native side is
  `android/app/src/main/kotlin/com/amkyawdev/myanmar_voice_studio/YtDlpChannel.kt`
  using `io.github.junkfood02.youtubedl-android:library:0.18.1` (+ ffmpeg).
  Subtitles: `--write-subs --write-auto-subs --convert-subs srt`.
  Engine reports progress 0..100 (divide by 100 before sending to Dart); the
  output file is found by newest media file in the output dir (do not pass
  `--print`, it implies `--quiet` and kills progress lines).
- `lib/services/ffmpeg_service*.dart` — FFmpegKit (`ffmpeg_kit_flutter_new`),
  used for audio conversion and duration probing.
- `lib/services/media_picker.dart` — `file_picker`; every upload goes through it.
- `lib/services/subtitles.dart` — SRT/VTT helpers (pure Dart, unit tested).
- `lib/state.dart` — `StudioState` ChangeNotifier holds all screen state.
- `lib/services/prefs.dart` — `StudioPrefs` (SharedPreferences): onboarded,
  permissionsDone, lang, grayMode. Persisted so the permission gate only appears
  on first launch; `StudioState.restorePermissions()` re-checks OS grants.
- `lib/services/model_specs.dart` + `model_store*.dart` — HuggingFace weight
  packs (`kModelPackSpecs`), resumable download to `models/<packId>/`.
  UI: `lib/pages/models_page.dart` (Settings → Documents → Model Weights).
- `lib/theme.dart` — `C` palette getters switch on `C.apply(grayMode)`; widgets
  that read `C.*` must NOT be `const` (day/night repaint relies on rebuilds).
- Voice Clone recording: `record` package, `state.toggleReferenceRecording()`.
- Telegram bot: `worker/dlp/worker.js` (Cloudflare worker at
  https://dlp.burme.workers.dev) is the bot webhook + download engine;
  `lib/services/dlp_service.dart` is the app client (`DlpService.inbox()`,
  `DlpService.download()`), and `StudioState.pullBotJobs()` in `lib/state.dart`
  pulls bot jobs into the output folder. Pulled ids are remembered in
  `StudioPrefs.botSeen`.
- Auth gate: after Permissions the app shows `lib/pages/auth_page.dart`
  (follow `@amkyaw.dev1`, paste a post link from `@amkyaw.dev` →
  `GET /api/auth/verify` on the dlp worker → Thank You animation → Login →
  `StudioState.completeAuth(token)` sets `authed`). Deep link: `?screen=auth`.
- Bottom nav: `lib/widgets/animated_bottom_nav.dart` (notch painter + floating
  ant badge, easeOutBack slide) wrapped by `StudioBottomNav` in `theme.dart`.
  Ant mark: `lib/widgets/ant_mark.dart` (also used to render the launcher icons
  and `assets/ant_logo.png`).
- Get Started background: `assets/intro_motion.html` in a `WebViewWidget`
  (`webview_flutter`) on Android/iOS, wave fallback on desktop
  (`lib/pages/onboarding_body_io.dart`); web build uses an iframe.
- Flow: Get Started -> PermissionGate -> Home (`lib/main.dart`).
  Deep links: `?screen=autowrite|tts|clone|more|settings` (`downloader` kept as
  an alias for tab 1); a tab deep link also sets `tutorialDone` so the first-run
  walkthrough does not cover the linked screen.
- Auto Write (tab 1, `lib/pages/auto_write_page.dart`) replaced the old
  Downloader page (deleted). Speech → text on Android via the `asr` model pack
  (`SajayR/omniasr-ctc-300m-forced-aligner`, int8 Wav2Vec2ForCTC):
  `asr_service*.dart` decodes the recorded 16 kHz WAV, normalises it, runs
  `onnx/model_quantized.onnx` in an isolate and greedy-decodes CTC
  (`asr_ctc.dart`, `|` -> space, `<pad>` = blank). Notes live in
  `notes_store*.dart` (`notes.json` in the output dir; in-memory on web).
  The Downloader UI is gone but the dlp worker/`DlpService` and the
  `StudioState` download helpers stay (bot/inbox flow, auth).
- Voice Clone: OpenVoice V2 ONNX from `Hinotsuba/OpenVoice-ONNX-v2` —
  `tone_extract.onnx` (256-d speaker embedding) + `tone_color.onnx`, loaded by
  `lib/services/nara/nara_openvoice.dart`. STFT parity with NumPy (reflect pad
  without edge repeat) is covered by `test/dsp_test.dart`.
- Web build is a demo only (no ONNX/recorder on web; FFmpeg stubs); Android is
  the target. Desktop checks: `ORT_LIBRARY_PATH=... dart run tool/asr_check.dart
  <packDir> <wav>` (the Python `onnxruntime` wheel ships a usable Linux `.so`).

## Build / verify
```bash
export ANDROID_HOME=$HOME/android-sdk JAVA_HOME=/usr/lib/jvm/java-21-openjdk-amd64
export PATH="$JAVA_HOME/bin:$HOME/sdk/flutter/bin:$PATH"
flutter test && flutter analyze
flutter build apk --release --split-per-abi
```
Avoid `ndk { abiFilters }` in app gradle: it conflicts with `--split-per-abi`.

A fresh container has no JDK or Android SDK. Bootstrap:
```bash
sudo apt-get install -y openjdk-21-jdk-headless unzip
mkdir -p ~/android-sdk/cmdline-tools && cd /tmp &&
  curl -sLO https://dl.google.com/android/repository/commandlinetools-linux-11076708_latest.zip &&
  unzip -q commandlinetools-linux-*.zip && mv cmdline-tools ~/android-sdk/cmdline-tools/latest
sdkmanager --licenses && sdkmanager "platform-tools" "platforms;android-37.0" \
  "build-tools;37.0.0" "ndk;28.2.13676358"
```
There is no plain `platforms;android-37` package any more; `compileSdk = 37`
resolves to `platforms;android-37.0`. A cold first Gradle build takes ~7 min.

## Release
- Bump `version:` in `pubspec.yaml`, then build `flutter build apk --release
  --split-per-abi` (outputs in `build/app/outputs/flutter-apk/`). The release
  build type signs with the debug keystore (see `android/app/build.gradle.kts`).
- Publish: `git tag v<ver> && git push origin v<ver>`, then POST
  `/repos/amkyaw-dev/voice-clone-app/releases` and upload the 3 per-ABI APKs to
  `uploads.github.com/.../releases/<id>/assets?name=<file>`. Older releases are
  kept; never delete a previous release.
