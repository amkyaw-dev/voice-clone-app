# AGENTS.md — Amkyaw AI Studio (myanmar_voice_studio)

## Stack
- Flutter 3.50.4 (Dart 3.14), Android minSdk 24, compileSdk 37, JDK 21.
- Repo remote: `origin` -> github.com/amkyaw-dev/voice-clone-app (branch `main`).

## Key code
- `lib/services/downloader*.dart` — yt-dlp downloader (YouTube + TikTok) via
  `MethodChannel('amkyaw/ytdlp')`; native side is
  `android/app/src/main/kotlin/com/amkyawdev/myanmar_voice_studio/YtDlpChannel.kt`
  using `io.github.junkfood02.youtubedl-android:library:0.18.1` (+ ffmpeg).
  Subtitles: `--write-subs --write-auto-subs --convert-subs srt`.
- `lib/services/ffmpeg_service*.dart` — FFmpegKit (`ffmpeg_kit_flutter_new`),
  used for audio conversion and duration probing.
- `lib/services/media_picker.dart` — `file_picker`; every upload goes through it.
- `lib/services/subtitles.dart` — SRT/VTT helpers (pure Dart, unit tested).
- `lib/state.dart` — `StudioState` ChangeNotifier holds all screen state.
- Flow: Get Started -> PermissionGate -> Home (`lib/main.dart`).
  Deep links: `?screen=downloader|tts|clone|more|settings`.
- Web build is a demo only (downloader/FFmpeg stubs); Android is the target.

## Build / verify
```bash
export ANDROID_HOME=$HOME/android-sdk JAVA_HOME=/usr/lib/jvm/java-21-openjdk-amd64
export PATH="$JAVA_HOME/bin:$HOME/sdk/flutter/bin:$PATH"
flutter test && flutter analyze
flutter build apk --release --split-per-abi
```
Avoid `ndk { abiFilters }` in app gradle: it conflicts with `--split-per-abi`.
