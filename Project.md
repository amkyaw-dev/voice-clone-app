Wayne, let's build this as a professional Myanmar Voice Studio AI application. 🚀

The architecture will use Flutter + Native Android integration, with a modern AI Studio interface, local model support, and a modular structure that can grow into a production application.

### Myanmar Voice Studio AI

![5259 语音人工智能AI app应用ui界面设计模板 Voice AI – Voice AI UI Kit@GOOODME.COM _ 果觅网（gooodme）](https://images.openai.com/static-rsc-4/CP705bWnUs6_XPk8QSjt22mdL_yfUh9nlJPYyKASoSD4YNY-9R4qCWcj17oa87mhVhthdngWz0I8g9dTySBf7M4WwTxEjhSEAht6Pdg1S2i24Nlo0tZ6JRKJzRFQ_jENH-EDDOrHOIQx6T48pr4tnAiz_aZHVCHtgYgBuWNUqKjrG2HpSlybPvF2BhuI2GbB?purpose=fullsize)

Flutter + NativeNara Mini v1OpenVoiceMyanmar TTS

### 1\. Design system

Visual identity: Black + Ocean Blue.

| Element       | Design                      |
| ------------- | --------------------------- |
| Night mode    | Pure black / dark surfaces  |
| Day mode      | Light gray surfaces         |
| Primary color | Ocean Blue                  |
| Accent        | Cyan Blue                   |
| Buttons       | Smooth rounded buttons      |
| Cards         | Modern glass-style surfaces |
| Animation     | Smooth transitions          |
| Generator     | Animated audio waveform     |

Night Mode

### Voice AI

Ocean Blue interface

Black background · Blue accents

Day Mode

### Voice AI

Ocean Blue interface

Gray background · Blue accents

### 2\. Application pages

![AI语音助手 - 您的智能语音伙伴，让沟通更简单](https://images.openai.com/static-rsc-4/SS8vAtNag8y7QLaczCZombD4CxwveSx33YxMR-lsHulcPzCDHYQy2ajlGBm4n7EAWI39gDnkvuGenDnr5DkjDqk7Q3jwQCVHirbZk7ZN_JcblBrHagPYptPxhUcV0s4IazriT7bgLfRUJ-ZOGSKykdSEWbI6Fsv5_-5sjyPzgZ6hMkOYVrvcP3WWphr1Qxmc?purpose=fullsize)

01 — Get Started

* Smooth animated introduction

* Logo and app branding

* Get Started button

* Motion transitions

![NepVox AI — Free AI Voice Generator | Text to Speech, 500+ Voices](https://images.openai.com/static-rsc-4/oD7JmCLMsnROSn63vXkY9zkRO_yBIiliJxm7imu7xRXn4g9L0M1K12a3pgJ1QKZkukoEFsAMpd7EghrGG0X4tVeRAR9ojN14htRStkXzHhPHYz8KkFW0-rD4CPnJt3sw9In9VrnsSspb3O4j_RQqvOlEH1c_lHv020d7PlFnmeHDcxMb6QtRb4L83kv7T_VT?purpose=fullsize)

02 — TTS Studio

* Myanmar text input

* SRT file import

* Voice/model selection

* Generate MP3

* Read / Preview

* Download MP3

* Generation progress

![Ai Voice Changer - Voices Ai - 使用人工智能语音转换器体验语音技术的未来！人工智](https://images.openai.com/static-rsc-4/UwKtYFsX_xgbBAWRAdFOtqs8qTKnCg0vpVDyurbuQC9Jdp_Ll5hqWU1WuGxWfA8BO88XMhLMB0JE6rLXrCESUqe2z-CAb0qPx0D7sHX7imfefCeG2kgf9rrdy0QfgHW4X4eoc40KBUJzWbiCeTA5n7oa5ZBD90QWcEdkmZI6wCWWZ0m4IgEuCrfIBaFf7U_Q?purpose=fullsize)

03 — Voice Clone

* Voice sample import/record

* OpenVoice processing

* Myanmar text input

* Generate cloned voice

* Preview and download

![Hew Playground - Developer Tools App | MWM](https://images.openai.com/static-rsc-4/6K3KwOnOfSJAdh26Q5xL_e7o50YBZxg7SlusaXwk-JToJerSq5VmjGXfY7UngKLujVROlN-YJBD4S0Yez0lU9ir3HjYJ--1ymovxbDCzB_-_J0JF9EEQW54LtLEjIMNgRFaDbFR8TtuznVD1zgHeMGQ7YPYPY5mcP9uGrBEbLQKui0Pydf207Xkk133g4cA4?purpose=fullsize)

04 — Documentation

* App guide

* Model information

* TTS instructions

* Voice cloning guide

* Troubleshooting

![Screenshot Brain | Devpost](https://images.openai.com/static-rsc-4/U9lnCZD_7XDX_OyaKEbdhbSNKV5Sz1UCnBdaIgJkWDFpYNgro2AUn1ITaWFzt3rKGOQQkkao1iWhp7bAz-p_nwbJGoRYdX2SA5XDm965QSzQ-YAgDRJqAWFcglFYJyJ9tCD8s14yPaTCFKhFArnAtiGx_kaJ6Dj1v9IgvyiMarJlI__FNeVnsu98xoxRk_1C?purpose=fullsize)

05 — Settings

* Myanmar / English

* Day / Night mode

* Storage permission

* Model storage

* App information

### 3\. Recommended project structure

Use a feature-first architecture with clean separation between Flutter UI, native Android services, model engines, and audio processing.

```text
myanmar-voice-studio/
│
├── android/
│   └── app/src/main/
│       ├── kotlin/com/amkyaw/voicestudio/
│       │   ├── MainActivity.kt
│       │   ├── bridge/
│       │   │   ├── VoiceMethodChannel.kt
│       │   │   └── VoiceEventChannel.kt
│       │   ├── engine/
│       │   │   ├── ModelManager.kt
│       │   │   ├── NaraEngine.kt
│       │   │   └── OpenVoiceEngine.kt
│       │   ├── audio/
│       │   │   ├── AudioRecorder.kt
│       │   │   ├── AudioPlayer.kt
│       │   │   └── AudioExporter.kt
│       │   ├── storage/
│       │   │   └── StorageManager.kt
│       │   └── permissions/
│       │       └── PermissionManager.kt
│       └── AndroidManifest.xml
│
├── lib/
│   ├── main.dart
│   │
│   ├── app/
│   │   ├── app.dart
│   │   ├── router.dart
│   │   └── app_lifecycle.dart
│   │
│   ├── core/
│   │   ├── constants/
│   │   ├── errors/
│   │   ├── services/
│   │   ├── utils/
│   │   └── extensions/
│   │
│   ├── theme/
│   │   ├── app_theme.dart
│   │   ├── colors.dart
│   │   ├── typography.dart
│   │   └── spacing.dart
│   │
│   ├── localization/
│   │   ├── app_localizations.dart
│   │   ├── myanmar.json
│   │   └── english.json
│   │
│   ├── features/
│   │   ├── onboarding/
│   │   ├── home/
│   │   ├── tts/
│   │   │   ├── presentation/
│   │   │   ├── application/
│   │   │   ├── domain/
│   │   │   └── data/
│   │   ├── voice_clone/
│   │   │   ├── presentation/
│   │   │   ├── application/
│   │   │   ├── domain/
│   │   │   └── data/
│   │   ├── documentation/
│   │   └── settings/
│   │
│   ├── shared/
│   │   ├── widgets/
│   │   │   ├── ocean_button.dart
│   │   │   ├── waveform_widget.dart
│   │   │   ├── audio_player_widget.dart
│   │   │   ├── loading_animation.dart
│   │   │   └── glass_card.dart
│   │   └── components/
│   │
│   └── native/
│       ├── voice_bridge.dart
│       ├── voice_events.dart
│       └── native_models.dart
│
├── assets/
│   ├── images/
│   ├── icons/
│   ├── animations/
│   ├── fonts/
│   └── sounds/
│
├── models/
│   ├── nara_mini_v1/
│   └── openvoice/
│
├── audio/
│   ├── input/
│   ├── output/
│   ├── samples/
│   └── temporary/
│
├── docs/
│   ├── ARCHITECTURE.md
│   ├── MODEL_INTEGRATION.md
│   ├── TTS_GUIDE.md
│   ├── VOICE_CLONE_GUIDE.md
│   └── API_REFERENCE.md
│
├── test/
│   ├── unit/
│   ├── widget/
│   └── integration/
│
├── pubspec.yaml
├── analysis_options.yaml
├── README.md
└── LICENSE
```

### 4\. AI Engine architecture

Flutter AI Studio UI

TTS · Voice Clone · Docs · Settings

Native Bridge

MethodChannel + EventChannel

Nara Mini v1

TTS Engine

Myanmar speech generation

OpenVoice

Clone Engine

Voice cloning pipeline

Audio Processing Layer

WAV · MP3 · SRT · Playback · Export

Important engineering decision: Flutter should handle the interface; Kotlin should handle Android permissions, audio I/O, file storage and model lifecycle. The actual model inference must use a compatible runtime.

* Nara Mini v1: integrate using its actual model format and inference requirements.

* OpenVoice: its standard pipeline is Python/PyTorch-based. Android deployment will require a compatible mobile conversion/port or a local inference service. Do not assume the original Python package can run directly inside Kotlin.

* Both engines should expose the same generation interface so the UI does not depend on model implementation.

### 5\. Generation workflow

TTS workflow

```text
Input Myanmar Text / SRT
          ↓
Text & SRT Parser
          ↓
Myanmar Text Validation
          ↓
Nara Mini v1
          ↓
Audio Generation
          ↓
Audio Preview
          ↓
MP3 Export
```

Voice Clone workflow

```text
Record / Import Voice
          ↓
Audio Validation
          ↓
OpenVoice Processing
          ↓
Myanmar Text Input
          ↓
Cloned Speech Generation
          ↓
Preview / Download
```

### 6\. Smooth animation requirements

| Component         | Behavior                         |
| ----------------- | -------------------------------- |
| Generate button   | Animated press and loading state |
| Waiting generator | Continuously moving waveform     |
| Audio player      | Live waveform progress           |
| Page navigation   | Smooth fade + slide              |
| Get Started       | Cinematic entrance               |
| Voice recording   | Pulsating microphone             |
| Theme switching   | Animated color transition        |

Generation must have real states: `idle`, `validating`, `loading_model`, `generating`, `completed`, and `error`. The waveform should reflect real audio or generation progress where available, not pretend that generation is happening.

### 7\. Development technology

| Layer            | Technology                        |
| ---------------- | --------------------------------- |
| Frontend         | Flutter / Dart                    |
| Native           | Kotlin                            |
| Android bridge   | MethodChannel / EventChannel      |
| TTS              | Nara Mini v1                      |
| Voice cloning    | OpenVoice                         |
| Audio            | FFmpeg / Android Media APIs       |
| SRT              | Custom SRT parser                 |
| State management | Riverpod                          |
| Local database   | SQLite                            |
| Preferences      | SharedPreferences                 |
| Animation        | Flutter Animation + CustomPainter |
| Fonts            | Noto Sans Myanmar                 |

### 8\. Development milestones

* M1 — Foundation

    Flutter project, routing, theme, localization and Native Bridge.

* M2 — UI Studio

    All five pages, responsive layouts, buttons, waveform and animations.

* M3 — Myanmar TTS

    Nara Mini v1 integration, text/SRT input, preview and MP3 export.

* M4 — Voice Clone

    OpenVoice integration, sample recording, cloning and generation.

* M5 — Production

    Permission handling, storage, error recovery, performance tests and APK/AAB builds.

### 9\. One important decision before implementation

I need to confirm the actual Nara Mini v1 model format so we can build a working inference engine rather than a UI-only prototype.

1\. Nara Mini v1 model format

ONNX

PyTorch (.pt / .pth)

Safetensors

Not sure / Need to inspect model

2\. Target platform

Android only

Android + Desktop

Confirm & Build Project Structure

Project owner: AmkyawDev Product: Myanmar Voice Studio AI Design identity: Black × Ocean Blue Architecture: Flutter + Native Android + Local AI Engines

The goal is a real working AI voice application, not just a beautiful UI prototype.
