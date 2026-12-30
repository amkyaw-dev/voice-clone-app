import 'dart:async';
import 'dart:convert';
import 'dart:io' show File, HttpClient, HttpClientRequest, HttpClientResponse;
import 'dart:ui' as ui;

import 'package:flutter/rendering.dart';
import 'package:flutter/widgets.dart';

import 'package:audioplayers/audioplayers.dart';
import 'package:flutter/foundation.dart';
import 'package:record/record.dart';

import 'l10n.dart';
import 'permissions.dart';
import 'services/dlp_service.dart';
import 'services/ffmpeg_service.dart';
import 'services/file_store.dart';
import 'services/media_picker.dart';
import 'services/model_specs.dart';
import 'services/model_store.dart';
import 'services/prefs.dart';
import 'services/subtitles.dart';
import 'services/pronunciation.dart';
import 'services/render_service.dart';
import 'services/tts_service.dart' as device_tts;

/// One downloadable model package shown in Settings.
class ModelPack {
  ModelPack({
    required this.id,
    required this.engineId,
    required this.title,
    required this.subtitle,
    required this.sizeLabel,
  });

  final String id;
  final String engineId;
  final String title;
  final String subtitle;
  final String sizeLabel;

  bool installed = false;
  bool downloading = false;
  bool cancelRequested = false;
  double progress = 0;
  String? error;

  /// HuggingFace file list backing this pack.
  ModelPackSpec get spec => kModelPackSpecs[id]!;
}

/// TTS engine + its voices.
class TtsModel {
  const TtsModel(this.name, this.tagline, this.voices);
  final String name;
  final String tagline;
  final List<String> voices;
}

const List<TtsModel> kTtsModels = [
  TtsModel('Nara Mini v1', 'Kokoro ONNX · Apache 2.0',
      ['Shoon', 'Thazin', 'Ko Banyar', 'Htet Myat']),
  // Myanmar TTS voices run on the Nara Mini v1 engine (see tts_service_io).
  TtsModel('Myanmar TTS', 'Myanmar voices · Nara engine',
      ['Pa Pa', 'Oo Chit', 'Pan Pan']),
];

final List<ModelPack> kModelPacks = [
  ModelPack(
      id: 'nara_shoon',
      engineId: 'Nara Mini v1',
      title: 'Nara Mini v1 · Shoon',
      subtitle: 'Myanmar + English (ONNX) · Pa Pa / Shoon',
      sizeLabel: '190 MB'),
  ModelPack(
      id: 'nara_thazin',
      engineId: 'Nara Mini v1',
      title: 'Nara Mini v1 · Thazin',
      subtitle: 'Myanmar + English (ONNX) · Oo Chit / Thazin',
      sizeLabel: '190 MB'),
  ModelPack(
      id: 'nara_ko_banyar',
      engineId: 'Nara Mini v1',
      title: 'Nara Mini v1 · Ko Banyar',
      subtitle: 'Myanmar + English (ONNX) · Pan Pan / Ko Banyar',
      sizeLabel: '190 MB'),
  ModelPack(
      id: 'nara_htet_myat',
      engineId: 'Nara Mini v1',
      title: 'Nara Mini v1 · Htet Myat',
      subtitle: 'Myanmar + English (ONNX) · Htet Myat',
      sizeLabel: '190 MB'),
  ModelPack(
      id: 'openvoice',
      engineId: 'Voice Clone',
      title: 'OpenVoice · Tone Converter',
      subtitle: 'ONNX converter for voice cloning on-device',
      sizeLabel: '125 MB'),
];

/// App-wide state: navigation, onboarding and the live studio inputs.
class StudioState extends ChangeNotifier {
  StudioState({this.prefs}) {
    final StudioPrefs? p = prefs;
    if (p != null) {
      onboarded = p.onboarded;
      permissionsDone = p.permissionsDone;
      authed = p.authed;
      tutorialDone = p.tutorialDone;
      lang = p.lang;
      grayMode = p.grayMode;
    }
  }

  /// Local preference store; `null` in unit tests.
  final StudioPrefs? prefs;

  AudioPlayer? _playerOrNull;

  /// Created on first use so unit tests never touch the audio platform channel.
  AudioPlayer get _player {
    final AudioPlayer? existing = _playerOrNull;
    if (existing != null) return existing;
    final AudioPlayer player = AudioPlayer();
    player.onPlayerComplete.listen((_) {
      playing = false;
      playingPath = null;
      notifyListeners();
    });
    return _playerOrNull = player;
  }

  String? playingPath;
  bool playing = false;
  bool _disposed = false;

  @override
  void notifyListeners() {
    if (_disposed) return;
    super.notifyListeners();
  }

  /// Plays a local audio file (toggles off when it is already playing).
  Future<void> playAudio(String path) async {
    if (playing && playingPath == path) {
      await stopAudio();
      return;
    }
    try {
      await _player.stop();
      await _player.play(DeviceFileSource(path));
      playingPath = path;
      playing = true;
    } catch (_) {
      playingPath = null;
      playing = false;
    }
    notifyListeners();
  }

  Future<void> stopAudio() async {
    try {
      await _player.stop();
    } catch (_) {}
    playing = false;
    playingPath = null;
    notifyListeners();
  }

  int tab = 0;
  bool onboarded = false;

  /// TikTok follow + post verification (see pages/auth_page.dart).
  bool authed = false;

  /// First-run walkthrough (see tutorial.dart).
  bool tutorialDone = false;
  bool tutorialActive = false;
  int tutorialStep = 0;

  void startTutorial() {
    tutorialActive = true;
    tutorialStep = 0;
    notifyListeners();
  }

  void endTutorial() {
    tutorialActive = false;
    tutorialDone = true;
    prefs?.tutorialDone = true;
    notifyListeners();
  }

  // Preferences
  String lang = 'en';
  bool grayMode = false;
  bool notificationsGranted = false;
  bool storageGranted = false;
  bool microphoneGranted = false;
  bool settingsAsRoot = false;
  bool permissionsDone = false;

  String t(String key) => kStrings[lang]?[key] ?? kStrings['en']![key] ?? key;

  void setLang(String v) {
    lang = v;
    prefs?.lang = v;
    notifyListeners();
  }

  void setGrayMode(bool v) {
    grayMode = v;
    prefs?.grayMode = v;
    notifyListeners();
  }

  /// Re-checks the OS permission state on launch so an already-granted
  /// install skips the gate instead of asking again.
  Future<void> restorePermissions() async {
    notificationsGranted = await checkNotificationPermission();
    storageGranted = await checkStoragePermission();
    microphoneGranted = await checkMicrophonePermission();
    if (allPermissionsGranted) {
      permissionsDone = true;
      prefs?.permissionsDone = true;
    }
    notifyListeners();
  }

  Future<void> setNotifications(bool v) async {
    notificationsGranted = v && await requestNotificationPermission();
    notifyListeners();
  }

  Future<void> setStorage(bool v) async {
    storageGranted = v && await requestStoragePermission();
    notifyListeners();
  }

  Future<void> setMicrophone(bool v) async {
    microphoneGranted = v && await requestMicrophonePermission();
    notifyListeners();
  }

  bool get allPermissionsGranted =>
      notificationsGranted && storageGranted && microphoneGranted;

  void completeAuth(String token) {
    authed = true;
    prefs?.authed = true;
    prefs?.authToken = token;
    notifyListeners();
  }

  void finishPermissions() {
    if (!allPermissionsGranted) return;
    permissionsDone = true;
    prefs?.permissionsDone = true;
    notifyListeners();
  }

  // Downloader (server-side: the Telegram bot / worker downloads)
  int platform = 0; // 0 TikTok, 1 YouTube
  String videoUrl = '';
  String resolution = '720p';
  String container = 'MP4';
  bool downloading = false;
  double downloadProgress = 0;
  bool downloaded = false;
  bool probing = false;
  String? downloadStatus;
  String? downloadError;
  String? downloadTitle;
  String? downloadAuthor;
  String? downloadDuration;
  String? downloadThumbnail;
  String? downloadPath;
  String? subtitlePath;
  String? downloadNote;

  // Telegram bot (@AmkyawDev_Bot) — links sent to the bot are pulled into the app
  bool botPulling = false;
  double botProgress = 0;
  String? botStatus;
  String? botError;
  String? botPath;
  String? botTitle;
  int botPulled = 0;

  // Text to speech
  String ttsModel = 'Nara Mini v1';
  String ttsVoice = 'Shoon';
  String ttsText = '';
  String speed = '1.0x';
  String ttsFormat = 'MP3';
  bool generating = false;
  double generateProgress = 0;
  String? generatedPath;
  String? ttsError;
  String? ttsNote;
  bool ttsNeedsVoice = false;
  bool ttsNeedsModel = false;
  String? uploadedName;
  String? uploadedKind;

  // Voice clone
  double refSeconds = 0;
  String? refAudioName;
  String? refAudioPath;
  String? refAudioStatus;
  bool refLoading = false;
  String cloneText = '';
  bool cloning = false;
  double cloneProgress = 0;
  bool cloned = false;
  String? clonePath;
  String? cloneError;
  String? cloneNote;
  bool cloneNeedsModel = false;
  bool cloneExporting = false;
  String? cloneExportNote;

  // HTML to MP4
  int renderSource = 0; // 0 HTML Code, 1 URL Import
  String htmlCode = '';
  String renderUrl = '';
  String renderResolution = '1080 × 1920';
  int renderFps = 30;
  int renderSeconds = 70;
  int renderAudioSource = 1; // 0 none, 1 generated voice, 2 clone voice
  bool rendering = false;
  bool rendered = false;
  String? renderPath;
  String? renderError;
  String? renderNote;

  // Files in the app output folder (Home -> Recent Projects).
  List<OutputFile> outputs = <OutputFile>[];
  bool outputsLoaded = false;

  void go(int index) {
    tab = index;
    notifyListeners();
  }

  void finishOnboarding() {
    onboarded = true;
    prefs?.onboarded = true;
    notifyListeners();
  }

  void setPlatform(int v) {
    platform = v;
    downloaded = false;
    downloadTitle = null;
    downloadAuthor = null;
    downloadDuration = null;
    downloadThumbnail = null;
    downloadError = null;
    notifyListeners();
  }

  void setUrl(String v) {
    videoUrl = v;
    downloaded = false;
    downloadError = null;
    downloadTitle = null;
    notifyListeners();
  }

  void setResolution(String v) {
    resolution = v;
    notifyListeners();
  }

  void setContainer(String v) {
    container = v;
    notifyListeners();
  }

  TtsModel get currentTtsModel => kTtsModels
      .firstWhere((m) => m.name == ttsModel, orElse: () => kTtsModels.first);

  void setTtsModel(String v) {
    ttsModel = v;
    final TtsModel m = currentTtsModel;
    if (!m.voices.contains(ttsVoice)) ttsVoice = m.voices.first;
    notifyListeners();
  }

  void setVoice(String v) {
    ttsVoice = v;
    notifyListeners();
  }

  void setTtsText(String v) {
    ttsText = v;
    notifyListeners();
  }

  /// Loads a picked `.srt` / `.vtt` (cues stripped to plain lines) or `.txt`.
  void applyUpload(String name, String content) {
    final String lower = name.toLowerCase();
    final bool isSrt = lower.endsWith('.srt');
    final bool isVtt = lower.endsWith('.vtt');
    final String text =
        (isSrt || isVtt) ? srtToPlainText(content) : content.trim();
    uploadedName = name;
    uploadedKind = isVtt ? 'vtt' : (isSrt ? 'srt' : 'txt');
    ttsText = text.length > 1000 ? text.substring(0, 1000) : text;
    notifyListeners();
  }

  /// Media picker entry point used by the TTS "Upload File" button.
  Future<bool> pickSubtitleMedia() async {
    final PickedMedia? media = await MediaPicker.pick(MediaKind.subtitles);
    if (media == null) return false;
    applyUpload(media.name, await media.readText());
    return true;
  }

  void clearUpload() {
    uploadedName = null;
    uploadedKind = null;
    ttsText = '';
    notifyListeners();
  }

  void setSpeed(String v) {
    speed = v;
    notifyListeners();
  }

  void setTtsFormat(String v) {
    ttsFormat = v;
    notifyListeners();
  }

  /// Media picker -> FFprobe duration -> FFmpeg 16 kHz mono WAV reference.
  Future<void> pickReferenceAudio() async {
    if (refLoading || recording) return;
    final PickedMedia? media = await MediaPicker.pick(MediaKind.audio);
    if (media == null) return;
    await _prepareReference(media.name, media.path);
  }

  /// Media picker / mic recording -> FFprobe duration -> 16 kHz mono WAV.
  Future<void> _prepareReference(String name, String? path) async {
    refLoading = true;
    refAudioName = name;
    refAudioStatus = 'Reading audio…';
    notifyListeners();
    try {
      if (path == null) {
        refAudioStatus = 'This audio cannot be read on this platform.';
      } else {
        final double? seconds = await FfmpegService.durationSeconds(path);
        refSeconds = seconds ?? refSeconds;
        final String dir = await outputDirectory();
        final String out =
            '$dir/reference_${DateTime.now().millisecondsSinceEpoch}.wav';
        final FfmpegResult result = await FfmpegService.run(<String>[
          '-y',
          '-i',
          path,
          '-ac',
          '1',
          '-ar',
          '16000',
          '-c:a',
          'pcm_s16le',
          out,
        ]);
        if (result.ok) {
          refAudioPath = out;
          refAudioStatus = 'Reference ready for cloning';
        } else {
          refAudioStatus = 'FFmpeg could not convert this audio.';
        }
      }
    } catch (e) {
      refAudioStatus = '$e';
    } finally {
      refLoading = false;
      notifyListeners();
    }
  }

  // Microphone recording for the Voice Clone reference clip (max 15 s).
  static const int _maxRecordSeconds = 15;
  AudioRecorder? _recorder;
  AudioRecorder get _rec => _recorder ??= AudioRecorder();
  bool recording = false;
  int recordingSeconds = 0;
  Timer? _recordTicker;

  Future<void> toggleReferenceRecording() async {
    if (recording) {
      await stopReferenceRecording();
    } else {
      await startReferenceRecording();
    }
  }

  Future<void> startReferenceRecording() async {
    if (recording || refLoading) return;
    final bool granted = await requestMicrophonePermission();
    microphoneGranted = granted;
    if (!granted) {
      refAudioStatus = 'Microphone permission is required to record.';
      notifyListeners();
      return;
    }
    try {
      final String dir = await outputDirectory();
      final String path =
          '$dir/reference_record_${DateTime.now().millisecondsSinceEpoch}.wav';
      await _rec.start(
        const RecordConfig(
          encoder: AudioEncoder.wav,
          sampleRate: 16000,
          numChannels: 1,
        ),
        path: path,
      );
      recording = true;
      recordingSeconds = 0;
      refAudioName = 'Microphone recording';
      refAudioStatus = 'Recording…';
      _recordTicker?.cancel();
      _recordTicker = Timer.periodic(const Duration(seconds: 1), (Timer t) {
        recordingSeconds++;
        if (recordingSeconds >= _maxRecordSeconds) {
          stopReferenceRecording();
          return;
        }
        notifyListeners();
      });
      notifyListeners();
    } catch (e) {
      recording = false;
      refAudioStatus = 'Could not start recording: $e';
      notifyListeners();
    }
  }

  Future<void> stopReferenceRecording() async {
    if (!recording) return;
    _recordTicker?.cancel();
    _recordTicker = null;
    recording = false;
    notifyListeners();
    try {
      final String? path = await _rec.stop();
      if (path == null) {
        refAudioStatus = 'Recording was empty.';
        notifyListeners();
        return;
      }
      await _prepareReference(
        path.split('/').last,
        File(path).existsSync() ? path : null,
      );
    } catch (e) {
      refAudioStatus = 'Recording failed: $e';
      notifyListeners();
    }
  }

  void clearReference() {
    refAudioName = null;
    refAudioPath = null;
    refAudioStatus = null;
    refSeconds = 0;
    notifyListeners();
  }

  @override
  void dispose() {
    _disposed = true;
    _recordTicker?.cancel();
    _recorder?.dispose();
    _playerOrNull?.dispose();
    try {
      device_tts.stopSpeaking();
    } catch (_) {}
    super.dispose();
  }

  void setRefSeconds(double v) {
    refSeconds = v;
    notifyListeners();
  }

  void setCloneText(String v) {
    cloneText = v;
    notifyListeners();
  }

  void setRenderSource(int v) {
    renderSource = v;
    notifyListeners();
  }

  void setHtml(String v) {
    htmlCode = v;
    notifyListeners();
  }

  void setRenderUrl(String v) {
    renderUrl = v;
    notifyListeners();
  }

  void setRenderResolution(String v) {
    renderResolution = v;
    notifyListeners();
  }

  void setRenderFps(int v) {
    renderFps = v;
    notifyListeners();
  }

  void setRenderSeconds(int v) {
    renderSeconds = v;
    notifyListeners();
  }

  void setRenderAudioSource(int v) {
    renderAudioSource = v;
    notifyListeners();
  }

  String? htmlFileName;

  /// Media picker -> load a local `.html` design into the HTML source tab.
  Future<bool> pickHtmlFile() async {
    final PickedMedia? media = await MediaPicker.pick(MediaKind.html);
    if (media == null) return false;
    htmlFileName = media.name;
    htmlCode = await media.readText();
    renderSource = 0;
    notifyListeners();
    return true;
  }

  /// Reads the video title/author/duration from the worker — the phone never
  /// runs yt-dlp; the Telegram bot / worker resolves and downloads.
  Future<void> probeVideo() async {
    if (videoUrl.trim().isEmpty || probing) return;
    probing = true;
    downloadError = null;
    downloadStatus = 'Reading video info…';
    notifyListeners();
    try {
      final DlpMediaInfo info = await DlpService.resolve(videoUrl.trim());
      downloadTitle = info.title;
      downloadAuthor = info.author;
      downloadThumbnail = info.cover;
      downloadDuration = info.duration > 0
          ? _formatDuration(Duration(seconds: info.duration))
          : null;
    } catch (e) {
      downloadError = '$e';
    } finally {
      probing = false;
      downloadStatus = null;
      notifyListeners();
    }
  }

  /// Download button: the link goes to the worker / Telegram bot, which
  /// downloads it server-side (yt-dlp on the phone does not work) and streams
  /// the finished file back to the app.
  Future<void> runDownload() async {
    if (videoUrl.trim().isEmpty || downloading) return;
    downloading = true;
    downloadProgress = 0;
    downloaded = false;
    downloadError = null;
    downloadPath = null;
    subtitlePath = null;
    downloadNote = null;
    downloadStatus = 'Bot ကို ပို့နေသည်…';
    notifyListeners();
    try {
      final bool audioOnly = container == 'MP3' || resolution == 'Audio only';
      final String quality = audioOnly ? '' : resolution.replaceAll('p', '');
      final String ext = audioOnly ? (platform == 0 ? 'mp3' : 'm4a') : 'mp4';
      final String name = 'ANT_${platform == 0 ? 'TikTok' : 'YouTube'}_'
          '${DateTime.now().millisecondsSinceEpoch}.$ext';
      downloadStatus = 'Bot က server မှာ download လုပ်နေသည်…';
      notifyListeners();
      String path = await DlpService.download(
        videoUrl.trim(),
        fileName: name,
        quality: quality,
        audio: audioOnly,
        onProgress: (double p) {
          downloadProgress = p;
          notifyListeners();
        },
      );
      if (audioOnly && path.endsWith('.m4a')) {
        final String mp3 = path.replaceFirst(RegExp(r'\.m4a$'), '.mp3');
        final FfmpegResult conv = await FfmpegService.run(<String>[
          '-y',
          '-i',
          path,
          '-vn',
          '-c:a',
          'libmp3lame',
          '-q:a',
          '2',
          mp3,
        ]);
        if (conv.ok) path = mp3;
      }
      downloaded = true;
      downloadPath = path;
      downloadProgress = 1;
      downloadNote = 'Telegram Bot က download လုပ်ပြီး app ဆီ ပို့ပေးထားသည်';
    } catch (e) {
      downloadError = '$e';
    } finally {
      downloading = false;
      downloadStatus = null;
      notifyListeners();
    }
  }

  /// Downloads every video the Telegram bot resolved but the app has not seen
  /// yet (worker inbox -> /api/download stream).
  /// Returns how many new videos the bot had for the app. `silent` skips the
  /// status/error text so the UI can fetch quietly.
  Future<int> pullBotJobs({bool silent = false}) async {
    if (botPulling) return 0;
    botPulling = true;
    botProgress = 0;
    botError = null;
    botPath = null;
    botTitle = null;
    botPulled = 0;
    if (!silent) {
      botStatus = 'Bot ကို စစ်နေသည်…';
      notifyListeners();
    }
    try {
      final List<DlpJob> jobs = await DlpService.inbox();
      final Set<String> seen = (prefs?.botSeen ?? <String>{}).toSet();
      final List<DlpJob> fresh = jobs
          .where((DlpJob j) => j.url.isNotEmpty && !seen.contains(j.id))
          .toList()
          .reversed
          .toList();
      if (fresh.isEmpty) {
        if (!silent) botStatus = 'Bot မှာ link အသစ် မရှိပါ။';
        return 0;
      }
      final List<String> done = <String>[];
      for (int i = 0; i < fresh.length; i++) {
        final DlpJob job = fresh[i];
        botTitle = job.title;
        if (!silent) {
          botStatus =
              'Bot ကလာတဲ့ video ကို ဆွဲယူနေသည် (${i + 1}/${fresh.length})…';
          notifyListeners();
        }
        final String path = await DlpService.download(
          job.url,
          fileName: job.fileName,
          onProgress: (double p) {
            botProgress = (i + p) / fresh.length;
            notifyListeners();
          },
        );
        botPath = path;
        done.add(job.id);
        botPulled++;
      }
      prefs?.addBotSeen(done);
      await DlpService.ack(done);
      botProgress = 1;
      botStatus = 'Bot ကနေ video ${done.length} ခု ရပြီးပါပြီ။';
      return done.length;
    } catch (e) {
      if (!silent) {
        botError = '$e';
        botStatus = null;
      }
      return 0;
    } finally {
      botPulling = false;
      notifyListeners();
    }
  }

  String _formatDuration(Duration d) {
    final String m = d.inMinutes.remainder(60).toString().padLeft(2, '0');
    final String s = d.inSeconds.remainder(60).toString().padLeft(2, '0');
    return d.inHours > 0 ? '${d.inHours}:$m:$s' : '$m:$s';
  }

  /// Synthesises the text with the device TTS engine into a WAV file.
  Future<void> runGenerate() async {
    final String text = ttsText.trim();
    if (text.isEmpty || generating) return;
    generating = true;
    generateProgress = 0.2;
    generatedPath = null;
    ttsError = null;
    ttsNote = null;
    ttsNeedsVoice = false;
    ttsNeedsModel = false;
    notifyListeners();
    try {
      await stopAudio();
      String out = '';
      if (!kIsWeb) {
        final String dir = await outputDirectory();
        out = '$dir/speech_${DateTime.now().millisecondsSinceEpoch}.wav';
      }
      generateProgress = 0.6;
      notifyListeners();
      final device_tts.TtsResult res = await device_tts.synthesizeSpeech(
        text: text,
        voice: ttsVoice,
        speed: speed,
        outPath: out,
      );
      if (res.error != null) {
        ttsError = res.error;
        ttsNeedsVoice = res.missingVoice;
        ttsNeedsModel = res.missingModel;
      } else if (res.path != null) {
        generatedPath = res.path;
        await refreshOutputs();
      } else {
        ttsNote = 'Spoken with the on-device voice.';
      }
    } catch (e) {
      ttsError = '$e';
    } finally {
      generating = false;
      generateProgress = 1;
      notifyListeners();
    }
  }

  /// Plays the generated file, or speaks the text when there is no file yet.
  Future<void> playGenerated() async {
    if (generatedPath != null && !kIsWeb) {
      await playAudio(generatedPath!);
      return;
    }
    await previewVoice();
  }

  /// Text exactly as the voice will read it (cues, acronyms, mixed script).
  String get ttsSpokenText => speechText(ttsText);

  /// Language runs of [ttsSpokenText], used to show the voice split.
  List<SpeechSegment> get ttsSegments => speechSegments(ttsSpokenText);

  /// Live preview: synthesises the current text and plays it on the fly.
  Future<void> previewVoice() async {
    final String text = ttsText.trim();
    if (text.isEmpty) return;
    await stopAudio();
    final device_tts.TtsResult res =
        await device_tts.speakText(text: text, voice: ttsVoice, speed: speed);
    if (res.error != null) {
      ttsError = res.error;
      ttsNeedsVoice = res.missingVoice;
      ttsNeedsModel = res.missingModel;
      notifyListeners();
    } else if (res.path != null && !kIsWeb) {
      await playAudio(res.path!);
    }
  }

  /// Opens Android's Text-to-speech settings so the Burmese voice can be
  /// installed, then re-checks what the phone actually has.
  Future<void> openTtsSettings() async => device_tts.openTtsSettings();

  /// Clears the missing-voice error once the phone has a Burmese voice.
  Future<bool> recheckTtsVoice() async {
    final bool ok = await device_tts.hasTtsLanguage('my');
    if (ok) {
      ttsNeedsVoice = false;
      ttsError = null;
      notifyListeners();
    }
    return ok;
  }

  /// Voice clone: the on-device Nara voice first speaks [cloneText], then the
  /// OpenVoice ONNX converter re-sings it in the reference clip's voice.
  Future<void> runClone() async {
    if (cloning) return;
    final String text = cloneText.trim();
    if (refAudioPath == null) {
      cloneError =
          'Reference audio လိုအပ်ပါသည် — upload သို့မဟုတ် record လုပ်ပါ။';
      notifyListeners();
      return;
    }
    if (text.isEmpty) {
      cloneError = 'စကားရေး (text) ထည့်ပါ။';
      notifyListeners();
      return;
    }
    cloning = true;
    cloneProgress = 0.3;
    cloned = false;
    clonePath = null;
    cloneError = null;
    cloneNote = null;
    cloneNeedsModel = false;
    notifyListeners();
    try {
      await stopAudio();
      String out = '';
      if (!kIsWeb) {
        final String dir = await outputDirectory();
        out = '$dir/clone_${DateTime.now().millisecondsSinceEpoch}.wav';
      }
      cloneProgress = 0.7;
      notifyListeners();
      final device_tts.TtsResult res = await device_tts.cloneVoice(
        text: text,
        voice: ttsVoice,
        speed: speed,
        refPath: refAudioPath!,
        outPath: out,
      );
      if (res.error != null) {
        cloneError = res.error;
        cloneNeedsModel = res.missingModel;
      } else if (res.path != null) {
        clonePath = res.path;
        cloned = true;
        cloneNote =
            'Myanmar TTS (Nara) + OpenVoice ဖြင့် ဖုန်းပေါ်တွင် ဖန်တီးပြီးပါပြီ။';
        await refreshOutputs();
      } else {
        cloneError = 'Voice clone returned no audio file.';
      }
    } catch (e) {
      cloneError = '$e';
    } finally {
      cloning = false;
      cloneProgress = 1;
      notifyListeners();
    }
  }

  /// Saves the clone result into the output folder. WAV is copied, MP3 is
  /// transcoded on-device with FFmpeg; the file is listed by [refreshOutputs].
  Future<bool> exportClone({required bool mp3}) async {
    final String? src = clonePath;
    if (src == null || cloneExporting) return false;
    cloneExporting = true;
    cloneExportNote = null;
    notifyListeners();
    try {
      if (kIsWeb) {
        cloneExportNote = 'Web build တွင် ဖိုင်သိမ်း၍ မရပါ။';
        return false;
      }
      final String dir = await outputDirectory();
      final String name = 'ANT_Clone_${DateTime.now().millisecondsSinceEpoch}';
      final String dst = '$dir/$name.${mp3 ? 'mp3' : 'wav'}';
      if (mp3) {
        final FfmpegResult res = await FfmpegService.run(<String>[
          '-y',
          '-i',
          src,
          '-vn',
          '-c:a',
          'libmp3lame',
          '-q:a',
          '2',
          dst,
        ]);
        if (!res.ok || !File(dst).existsSync()) {
          cloneExportNote = 'MP3 ပြောင်းလဲ၍ မရပါ။';
          return false;
        }
      } else {
        await File(src).copy(dst);
      }
      await refreshOutputs();
      cloneExportNote =
          '${mp3 ? 'MP3' : 'WAV'} သိမ်းပြီးပါပြီ — Recent files တွင် ကြည့်နိုင်သည်။';
      return true;
    } catch (e) {
      cloneExportNote = 'သိမ်း၍ မရပါ — $e';
      return false;
    } finally {
      cloneExporting = false;
      notifyListeners();
    }
  }

  /// HTML → MP4 renderer: the HTML preview is captured to a PNG slide and the
  /// on-device FFmpeg loops it to an MP4, mixing in the chosen soundtrack.
  Future<void> runRender(
    BuildContext context,
    GlobalKey previewKey,
  ) async {
    if (rendering) return;
    final bool hasSource = renderSource == 0
        ? htmlCode.trim().isNotEmpty
        : renderUrl.trim().isNotEmpty;
    if (!hasSource) {
      renderError = 'HTML code သို့မဟုတ် URL ထည့်ပါ။';
      notifyListeners();
      return;
    }
    rendering = true;
    rendered = false;
    renderPath = null;
    renderError = null;
    renderNote = null;
    notifyListeners();
    try {
      await stopAudio();
      if (kIsWeb) {
        renderError = 'HTML → MP4 is not available in the browser build.';
        return;
      }
      if (renderSource == 1) {
        final String? fetched = await _fetchHtml(renderUrl);
        if (fetched == null) {
          renderError = 'URL မှ HTML ရယူ၍မရပါ။';
          return;
        }
        htmlCode = fetched;
      }
      final RenderObject? ro = previewKey.currentContext?.findRenderObject();
      if (ro == null || ro is! RenderRepaintBoundary) {
        renderError = 'Preview did not build yet — try again.';
        return;
      }
      final List<String> parts =
          renderResolution.replaceAll(' ', '').split('×');
      final int outW = int.tryParse(parts.first) ?? 1080;
      final int outH = parts.length > 1
          ? (int.tryParse(parts[1]) ?? 1920)
          : outW * 16 ~/ 9;
      final Size logical = ro.size;
      final double pixelRatio = logical.width > 0
          ? (outW / logical.width)
          : 3.0;
      final ui.Image image =
          await ro.toImage(pixelRatio: pixelRatio);
      final ByteData? png =
          await image.toByteData(format: ui.ImageByteFormat.png);
      image.dispose();
      if (png == null) {
        renderError = 'Could not capture the HTML preview.';
        return;
      }
      String? audio;
      switch (renderAudioSource) {
        case 2:
          audio = clonePath;
        case 1:
          audio = generatedPath;
      }
      if (renderAudioSource != 0 && audio == null) {
        renderNote = 'Soundtrack audio မရှိသေးသောကြောင့် silent ဖြင့် render မည်။';
      }
      final String dir = await outputDirectory();
      final String out =
          '$dir/render_${DateTime.now().millisecondsSinceEpoch}.mp4';
      final RenderResult res = await renderToFile(
        framePng: png.buffer.asUint8List(),
        width: outW,
        height: outH,
        fps: renderFps,
        seconds: renderSeconds,
        audioPath: (renderAudioSource != 0 && audio != null) ? audio : null,
        outPath: out,
      );
      if (res.error != null) {
        renderError = res.error;
      } else {
        renderPath = res.path;
        rendered = true;
        renderNote = 'Render ပြီးပါပြီ — MP4 အသင့်ဖြစ်ပါပြီ။';
        await refreshOutputs();
      }
    } catch (e) {
      renderError = '$e';
    } finally {
      rendering = false;
      notifyListeners();
    }
  }

  Future<String?> _fetchHtml(String url) async {
    final HttpClient client = HttpClient();
    try {
      final HttpClientRequest req = await client.getUrl(Uri.parse(url));
      final HttpClientResponse res = await req.close();
      if (res.statusCode != 200) return null;
      final Uint8List bytes = await consolidateHttpClientResponseBytes(res);
      return utf8.decode(bytes, allowMalformed: true);
    } catch (_) {
      return null;
    } finally {
      client.close();
    }
  }

  /// Re-reads the app output folder (Home -> Recent Projects).
  Future<void> refreshOutputs() async {
    try {
      outputs = await listOutputs();
    } catch (_) {
      outputs = <OutputFile>[];
    }
    outputsLoaded = true;
    notifyListeners();
  }

  Future<void> removeOutput(OutputFile file) async {
    if (playingPath == file.path) await stopAudio();
    try {
      await deleteOutput(file.path);
    } catch (_) {}
    await refreshOutputs();
  }

  /// Re-checks which model packs are already stored on the device.
  Future<void> refreshModelPacks() async {
    for (final ModelPack pack in kModelPacks) {
      pack.installed = await isModelPackInstalled(pack.spec);
    }
    notifyListeners();
  }

  /// Streams the HuggingFace weights of [pack] to app storage with live progress.
  Future<void> downloadPack(ModelPack pack) async {
    if (pack.downloading) return;
    pack.downloading = true;
    pack.cancelRequested = false;
    pack.error = null;
    pack.progress = 0;
    notifyListeners();
    try {
      await downloadModelPack(
        pack.spec,
        onProgress: (double p) {
          pack.progress = p;
          notifyListeners();
        },
        isCancelled: () => pack.cancelRequested,
      );
      if (pack.cancelRequested) {
        pack.error = 'Download cancelled';
      } else {
        pack.installed = await isModelPackInstalled(pack.spec);
        if (!pack.installed) pack.error = 'Download incomplete';
      }
    } catch (e) {
      pack.error = '$e';
    } finally {
      pack.downloading = false;
      pack.cancelRequested = false;
      pack.progress = 0;
      notifyListeners();
    }
  }

  void cancelPack(ModelPack pack) {
    if (pack.downloading) pack.cancelRequested = true;
  }

  Future<void> deletePack(ModelPack pack) async {
    if (pack.downloading) return;
    await deleteModelPack(pack.spec);
    pack.installed = false;
    pack.error = null;
    notifyListeners();
  }

  /// The downloadable Nara pack that backs the selected TTS voice.
  ModelPack? get voiceModelPack {
    final String? id = kVoicePackIds[ttsVoice];
    if (id == null) return null;
    for (final ModelPack pack in kModelPacks) {
      if (pack.id == id) return pack;
    }
    return null;
  }

  /// One-tap install of the model behind the selected TTS voice.
  Future<void> downloadVoiceModel() async {
    final ModelPack? pack = voiceModelPack;
    if (pack == null || pack.downloading) return;
    await downloadPack(pack);
    if (pack.installed) {
      ttsNeedsModel = false;
      ttsError = null;
      notifyListeners();
    }
  }

  /// The pack still blocking the clone flow: OpenVoice first, then the voice.
  ModelPack? get cloneModelPack {
    for (final ModelPack pack in kModelPacks) {
      if (pack.id == 'openvoice' && !pack.installed) return pack;
    }
    final ModelPack? voice = voiceModelPack;
    return voice != null && !voice.installed ? voice : null;
  }

  /// One-tap install of whatever the voice clone flow is missing.
  Future<void> downloadCloneModel() async {
    final ModelPack? pack = cloneModelPack;
    if (pack == null || pack.downloading) return;
    await downloadPack(pack);
    if (pack.installed) {
      cloneNeedsModel = cloneModelPack != null;
      if (!cloneNeedsModel) cloneError = null;
      notifyListeners();
    }
  }
}
