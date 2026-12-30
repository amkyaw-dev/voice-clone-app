အောက်မှာ Myanmar Voice Studio AI အတွက် OpenHands, Codex သို့မဟုတ် AI Coding Agent တွေမှာ တိုက်ရိုက်အသုံးပြုနိုင်မယ့် Professional Design & Build Master Prompts ကို ပြင်ဆင်ပေးထားပါတယ်။

ဒီ Prompt တွေကို Design → Architecture → Implementation → Testing အဆင့်လိုက် ခွဲထားပါတယ်။

### Myanmar Voice Studio AI — Master Build Prompts

Project Identity

Development Specification

### MYANMAR VOICE STUDIO

AI Text-to-Speech & Voice Cloning Studio

* Framework: Flutter + Native Kotlin

* TTS Engine: Nara Mini v1

* Voice Clone: OpenVoice

* UI: AI Studio inspired

* Theme: Black × Ocean Blue

* Languages: Myanmar + English

* Platform: Android-first

### Prompt 01 — UI/UX Design Master

DESIGN PHASE

# MASTER PROMPT 01 — MYANMAR VOICE STUDIO UI/UX DESIGN

You are a Senior Mobile Product Designer, Flutter UI Architect, and Motion Design Engineer.

Design a premium AI Studio mobile application named **Myanmar Voice Studio**.

## 1. Design Direction

Create an original AI Studio-inspired interface with:
- Premium dark futuristic appearance.
- Black and Ocean Blue visual identity.
- Clean professional layout.
- Minimal but powerful controls.
- Smooth mobile interactions.
- Excellent typography and spacing.
- Responsive Android layouts.

Do not copy another application's interface.

## 2. Color System

Primary: Ocean Blue (#087FAF)
Accent: Cyan (#19BFFF)
Night Background: #080B10
Night Surface: #111820
Day Background: #E8EBEF
Day Surface: #FFFFFF
Text Primary: #FFFFFF (Night)
Text Secondary: #9AA8B8
Error: #E85D75
Success: #28C995

Day mode must use gray backgrounds.
Night mode must use black backgrounds.
Ocean Blue must remain the primary brand color.

## 3. Application Pages

### A. Get Started
- Animated logo entrance.
- Audio waveform background.
- Product introduction.
- Get Started button.
- Smooth page transition.

### B. TTS Studio
- Myanmar text editor.
- SRT import.
- Text/SRT mode selector.
- Voice and model selector.
- Generate button.
- Read/Preview button.
- Animated generation waveform.
- Audio player.
- Download MP3.
- Generation history.

### C. Voice Clone Studio
- Record voice.
- Import voice sample.
- Audio duration and validation.
- Voice profile management.
- Myanmar text editor.
- Generate cloned speech.
- Audio preview.
- MP3 download.

### D. Documentation
- Getting started.
- Model documentation.
- TTS guide.
- Voice cloning guide.
- Troubleshooting.

### E. Settings
- Myanmar / English language.
- Day / Night / System theme.
- Storage permissions.
- Model management.
- Audio storage management.
- App information.

## 4. Shared Components

Create reusable components:
- OceanButton
- GlassCard
- WaveformVisualizer
- AudioPlayer
- ModelSelector
- TextEditor
- SRTImporter
- VoiceRecorder
- GenerationProgress
- BottomNavigation
- ThemeSwitcher

## 5. Motion Design

Use Flutter animations and CustomPainter.

Implement:
- Smooth fade and slide transitions.
- Animated button press.
- Pulsating microphone.
- Real-time waveform visualization.
- Audio playback progress.
- Smooth theme transitions.
- Loading and generation animations.

Animations must remain performant on mid-range Android devices.

## 6. Quality Requirements

- Mobile-first design.
- Consistent spacing.
- Accessible touch targets.
- No cluttered menus.
- No fake functional buttons.
- No placeholder screens.
- Proper empty, loading, success and error states.

First create a complete UI design system and all page layouts. Then implement reusable Flutter widgets.

### Prompt 02 — Project Architecture & Structure

ARCHITECTURE PHASE

# MASTER PROMPT 02 — FLUTTER + NATIVE PROJECT ARCHITECTURE

Act as a Principal Flutter Architect and Android Native Engineer.

Build a scalable production-oriented project structure for Myanmar Voice Studio.

## Technology
- Flutter / Dart
- Kotlin Native Android
- Riverpod
- GoRouter
- MethodChannel
- EventChannel
- SQLite
- SharedPreferences
- FFmpeg where required

## Architecture Rules

Use feature-first Clean Architecture.

Separate:
1. Presentation
2. Application
3. Domain
4. Data
5. Native Integration
6. Core Services

## Required Modules

- onboarding
- home
- tts
- voice_clone
- documentation
- settings
- audio
- models
- storage
- localization
- theme
- native_bridge

## Native Android Modules

Create:
- MainActivity.kt
- VoiceMethodChannel.kt
- VoiceEventChannel.kt
- NaraEngine.kt
- OpenVoiceEngine.kt
- ModelManager.kt
- AudioRecorder.kt
- AudioPlayer.kt
- AudioExporter.kt
- PermissionManager.kt

## Engine Abstraction

Define a shared VoiceEngine interface.

Required operations:
- initialize()
- loadModel()
- generate()
- cancel()
- dispose()

Expose generation states and progress events to Flutter.

Do not assume Nara Mini v1 is ONNX, PyTorch, or another format without inspecting its actual model files and documentation.

OpenVoice must use a compatible inference runtime. Do not pretend its Python/PyTorch implementation is natively supported by Kotlin.

## Deliverables

1. Complete directory tree.
2. Flutter dependencies.
3. Android configuration.
4. Native bridge contracts.
5. Model integration interfaces.
6. Error handling architecture.
7. Technical documentation.

Do not put all application logic inside main.dart.
Keep modules independently testable.

### Prompt 03 — TTS Engine Implementation

CORE ENGINE

# MASTER PROMPT 03 — MYANMAR TTS ENGINE

Act as a Senior AI Speech Engineer.

Implement the complete TTS workflow using Nara Mini v1.

## Input Support

1. Myanmar Unicode text.
2. English text where supported by the model.
3. SRT subtitle files.

## Text Processing

Implement:
- Myanmar Unicode validation.
- Text cleaning.
- Sentence segmentation.
- Long-text chunking.
- SRT parsing.
- Timestamp preservation.
- Text preview.

Do not silently corrupt Myanmar Unicode text.

## TTS Pipeline

Input
→ Validation
→ Text Processing
→ Model Initialization
→ Nara Mini v1 Inference
→ Audio Postprocessing
→ Audio Preview
→ MP3 Export

## Controls

- Generate
- Read / Preview
- Pause
- Resume
- Stop
- Cancel
- Download MP3

## Generation States

idle
validating
loading_model
generating
processing_audio
completed
cancelled
error

## Audio Requirements

- Generate valid audio files.
- Support WAV intermediate output.
- MP3 export using a compatible encoder.
- Handle generation failures.
- Release resources correctly.
- Save files to user-accessible storage.

For SRT input, provide subtitle timing preservation and optional segmented audio generation.

## Performance

Use bounded processing queues.
Prevent duplicate generation.
Support cancellation.
Avoid blocking the Flutter UI thread.

Inspect Nara Mini v1 model architecture before implementing inference.

Do not create simulated audio output or fake generation success.

### Prompt 04 — OpenVoice Clone Engine

VOICE CLONING

# MASTER PROMPT 04 — OPENVOICE INTEGRATION

Act as a Senior Voice Cloning and Mobile AI Engineer.

Implement the OpenVoice voice cloning workflow.

## Features

1. Record voice sample.
2. Import audio sample.
3. Validate audio format.
4. Preview voice sample.
5. Create voice profile.
6. Enter Myanmar text.
7. Generate cloned speech.
8. Preview generated speech.
9. Export MP3.

## Audio Processing

Implement:
- Sample-rate validation.
- Channel conversion.
- Audio duration validation.
- Audio normalization when appropriate.
- Temporary file management.
- Error recovery.

## Engine Architecture

Create an OpenVoice adapter.

Inspect the actual OpenVoice version and dependencies.

Choose an achievable inference strategy:
- Compatible Android native runtime, if supported.
- Local Python inference service, if the device environment supports it.
- Other compatible local runtime.

Never assume standard OpenVoice Python/PyTorch code can execute directly in Kotlin.

Keep the UI independent from inference implementation.

## Voice Profile Management

Save:
- Profile name.
- Audio reference.
- Creation date.
- Model configuration.
- Processing status.

Protect voice samples and provide deletion controls.

Only process voices with the speaker's authorization.

## Output

Generate valid audio.
Display real processing progress.
Allow cancellation.
Provide playback and export.
Handle missing models and unsupported configurations gracefully.

### Prompt 05 — Animation & Interaction

MOTION DESIGN

# MASTER PROMPT 05 — PREMIUM MOTION SYSTEM

Implement a reusable Flutter motion system for Myanmar Voice Studio.

## Waveform Generator

Create a CustomPainter-based waveform visualizer.

Requirements:
- Animated waveform bars.
- Ocean Blue and Cyan accents.
- Smooth movement.
- Responsive sizing.
- Low CPU usage.
- Reduced-motion accessibility option.

Waveform modes:
1. Idle
2. Waiting
3. Generating
4. Playing
5. Paused
6. Completed
7. Error

Waiting mode must animate continuously.

Generation mode should use actual engine progress when available.

Playback mode should visualize actual audio amplitude data when available.

## Buttons

Create OceanButton with:
- Smooth press animation.
- Loading indicator.
- Disabled state.
- Success state.
- Error state.
- Haptic feedback where appropriate.

## Page Transitions

Implement:
- Fade transition.
- Slide transition.
- Shared element transitions where useful.

Avoid excessive animations and unnecessary rebuilds.

### Prompt 06 — Settings, Storage & Localization

SYSTEM INTEGRATION

# MASTER PROMPT 06 — APP SETTINGS AND STORAGE

Implement the settings and device integration system.

## Localization

Support:
- Myanmar language.
- English language.

All interface strings must use localization keys.

Use correct Myanmar Unicode rendering.

## Theme

Implement:
- Day mode: Gray background.
- Night mode: Black background.
- System mode: Follow Android preference.

Ocean Blue remains the primary brand color.

Persist theme preference.

## Storage

Implement:
- Storage permission handling.
- Android Storage Access Framework where appropriate.
- Audio export directory.
- Temporary audio cleanup.
- Model storage tracking.
- Available storage display.

Use Android's modern storage permission model. Do not request broad storage permissions unnecessarily.

## Model Management

Display:
- Model name.
- Model version.
- Model size.
- Installation status.
- Loading status.
- Delete model action.

Never delete model files without user confirmation.

## Quality

All settings must work and persist across app restarts.

### Prompt 07 — Final Production Audit

RELEASE PHASE

# MASTER PROMPT 07 — PRODUCTION READINESS AUDIT

Act as a Principal Mobile QA Engineer and Release Engineer.

Audit the entire Myanmar Voice Studio application.

## Flutter Audit
- Build errors.
- Dart analysis.
- Widget lifecycle.
- State management.
- Navigation.
- Responsive UI.
- Animation performance.

## Android Audit
- Kotlin compilation.
- MethodChannel.
- EventChannel.
- Permission handling.
- Audio recording.
- Background processing.
- Memory management.

## AI Engine Audit
- Nara Mini v1 loading.
- Actual Myanmar TTS inference.
- OpenVoice initialization.
- Voice cloning.
- Model compatibility.
- CPU/RAM usage.
- Cancellation and recovery.

## Functional Tests

Verify:
- Myanmar text input.
- SRT import.
- Audio generation.
- Read / Preview.
- MP3 download.
- Voice recording.
- Voice cloning.
- Language switching.
- Day/Night switching.
- Storage management.

## Release Deliverables

- Debug APK.
- Release APK.
- Android App Bundle (AAB).
- README.md.
- ARCHITECTURE.md.
- MODEL_INTEGRATION.md.
- TEST_REPORT.md.

Do not claim features are complete unless they have been implemented and tested.

Clearly classify every feature:
PLANNED
IMPLEMENTED
TESTED
VERIFIED
BLOCKED

Fix all critical errors before release.

### 10\. Recommended execution order

| Order | Prompt | Goal              |
| ----- | ------ | ----------------- |
| 1     | 01     | UI/UX Design      |
| 2     | 02     | Project Structure |
| 3     | 05     | Motion System     |
| 4     | 06     | Settings          |
| 5     | 03     | TTS Integration   |
| 6     | 04     | Voice Clone       |
| 7     | 07     | Production Audit  |

My recommendation: Don't ask the coding agent to build everything in one shot. Execute these prompts sequentially, commit each milestone, and verify the real AI engines before declaring the app production-ready.

The first deliverable should be a complete Flutter project skeleton with all five pages, working navigation, theme switching, and reusable Ocean Blue components.
