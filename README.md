# ANT Studio App (Myanmar Voice Studio AI)

Flutter app for Myanmar speech synthesis, voice cloning, video download and
render tools. Dark "Ocean Blue" studio UI, Myanmar / English interface.

## Features

| Screen | What it does |
| --- | --- |
| Get Started | Intro motion video (`assets/intro_motion.html`) as page background, then **Get Started → Permissions → Home** |
| Home | Studio dashboard with animated ant background; animated bottom nav (ant badge + sliding notch) |
| Video Downloader | Real **yt-dlp** engine for **YouTube + TikTok**, built-in subtitle (`.srt` / `.txt`) saving |
| Text To Speech | Script upload through the **media picker** (`.srt` / `.vtt` / `.txt`) |
| Voice Clone | Reference audio via media picker **or the microphone record button**, FFprobe duration + FFmpeg 16 kHz mono WAV |
| HTML to MP4 | HTML source from the media picker or URL |
| Settings | Language, night/gray mode, permissions (notifications, storage, microphone), model weight downloads, about |
| Model Weights | Real resumable **HuggingFace** downloads (Nara Mini v1 voices, Myanmar TTS, OpenVoice) with live progress |

## Engines

- **yt-dlp** — `io.github.junkfood02.youtubedl-android:library:0.18.1` (bundled
  Python, runtime-updatable yt-dlp, FFmpeg) exposed to Dart through the
  `amkyaw/ytdlp` method channel (`android/app/src/main/kotlin/.../YtDlpChannel.kt`).
  Handles both YouTube and TikTok downloads, progress, merging, MP3 extraction
  and subtitle writing (`--write-subs --write-auto-subs --convert-subs srt`).
- **FFmpeg** — `ffmpeg_kit_flutter_new` (`FfmpegService`) for audio conversion
  and probing.
- **Media picker** — `file_picker` (`MediaPicker`) replaces every file upload
  in the app (audio, video, subtitles, HTML).
- **Permissions** — `permission_handler` for notification + storage/media +
  microphone (`RECORD_AUDIO`); the first-run gate only shows once because
  onboarding, permissions, language and night mode are stored in
  `SharedPreferences` (`StudioPrefs`).
- **Voice recording** — `record` package writes a 16 kHz mono WAV reference clip.
- **Model weights** — `lib/services/model_specs.dart` + `model_store_io.dart`
  stream files from `huggingface.co/<repo>/resolve/main/...` into
  `AmkyawAIStudio/models/<packId>/` (resumable via HTTP Range, byte-verified).

Downloads are written to `Android/data/com.amkyawdev.myanmar_voice_studio/files/AmkyawAIStudio`.

## Build

```bash
flutter pub get
flutter test
flutter build apk --release --split-per-abi   # arm64-v8a ~85 MB
```

Requires Flutter 3.50+, Android SDK 37 (`compileSdk = 37`), minSdk 24, JDK 21.
