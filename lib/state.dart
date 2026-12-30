import 'package:flutter/foundation.dart';

import 'l10n.dart';
import 'permissions.dart';
import 'services/downloader.dart';
import 'services/ffmpeg_service.dart';
import 'services/file_store.dart';
import 'services/media_picker.dart';
import 'services/subtitles.dart';

/// One downloadable model package shown in Settings.
class ModelPack {
  ModelPack({
    required this.id,
    required this.engineId,
    required this.title,
    required this.subtitle,
    required this.sizeLabel,
    this.installed = false,
    this.progress = 0,
  });

  final String id;
  final String engineId;
  final String title;
  final String subtitle;
  final String sizeLabel;
  bool installed;
  double progress;
}

/// TTS engine + its voices.
class TtsModel {
  const TtsModel(this.name, this.tagline, this.voices);
  final String name;
  final String tagline;
  final List<String> voices;
}

const List<TtsModel> kTtsModels = [
  TtsModel('Nara Mini v1', 'Kokoro ONNX · Apache 2.0', ['Shoon', 'Thazin', 'Ko Banyar', 'Htet Myat']),
  TtsModel('Myanmar TTS', 'StableTTS · CC0', ['Default']),
];

final List<ModelPack> kModelPacks = [
  ModelPack(id: 'nara_shoon', engineId: 'Nara Mini v1', title: 'Nara Mini v1 · Shoon', subtitle: 'Myanmar + English voice (ONNX)', sizeLabel: '190 MB'),
  ModelPack(id: 'nara_thazin', engineId: 'Nara Mini v1', title: 'Nara Mini v1 · Thazin', subtitle: 'Myanmar + English voice (ONNX)', sizeLabel: '190 MB'),
  ModelPack(id: 'nara_ko_banyar', engineId: 'Nara Mini v1', title: 'Nara Mini v1 · Ko Banyar', subtitle: 'Myanmar + English voice (ONNX)', sizeLabel: '190 MB'),
  ModelPack(id: 'nara_htet_myat', engineId: 'Nara Mini v1', title: 'Nara Mini v1 · Htet Myat', subtitle: 'Myanmar + English voice (ONNX)', sizeLabel: '190 MB'),
  ModelPack(id: 'myanmar_tts', engineId: 'Myanmar TTS', title: 'Myanmar TTS', subtitle: 'StableTTS + Vocos vocoder (CC0)', sizeLabel: '120 MB'),
  ModelPack(id: 'openvoice', engineId: 'Voice Clone', title: 'OpenVoice', subtitle: 'Converter + EN base speaker', sizeLabel: '292 MB'),
];

/// App-wide state: navigation, onboarding and the live studio inputs.
class StudioState extends ChangeNotifier {
  int tab = 0;
  bool onboarded = false;

  // Preferences
  String lang = 'en';
  bool grayMode = false;
  bool notificationsGranted = false;
  bool storageGranted = false;
  bool settingsAsRoot = false;
  bool permissionsDone = false;

  String t(String key) => kStrings[lang]?[key] ?? kStrings['en']![key] ?? key;

  void setLang(String v) { lang = v; notifyListeners(); }
  void setGrayMode(bool v) { grayMode = v; notifyListeners(); }
  Future<void> setNotifications(bool v) async {
    notificationsGranted = v && await requestNotificationPermission();
    notifyListeners();
  }

  Future<void> setStorage(bool v) async {
    storageGranted = v && await requestStoragePermission();
    notifyListeners();
  }

  bool get bothPermissionsGranted => notificationsGranted && storageGranted;

  void finishPermissions() {
    if (!bothPermissionsGranted) return;
    permissionsDone = true;
    notifyListeners();
  }

  // Downloader (yt-dlp engine, YouTube + TikTok)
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

  // Text to speech
  String ttsModel = 'Nara Mini v1';
  String ttsVoice = 'Shoon';
  String ttsText = '';
  String speed = '1.0x';
  String ttsFormat = 'MP3';
  bool generating = false;
  double generateProgress = 0;
  String? generatedPath;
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

  // HTML to MP4
  int renderSource = 0; // 0 HTML Code, 1 URL Import
  String htmlCode = '<!DOCTYPE html>\n<html lang="my">\n  <head> ... </head> ...';
  bool rendering = false;
  double renderProgress = 0;
  bool rendered = false;

  void go(int index) { tab = index; notifyListeners(); }
  void finishOnboarding() { onboarded = true; notifyListeners(); }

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
  void setResolution(String v) { resolution = v; notifyListeners(); }
  void setContainer(String v) { container = v; notifyListeners(); }

  TtsModel get currentTtsModel =>
      kTtsModels.firstWhere((m) => m.name == ttsModel, orElse: () => kTtsModels.first);

  void setTtsModel(String v) {
    ttsModel = v;
    final TtsModel m = currentTtsModel;
    if (!m.voices.contains(ttsVoice)) ttsVoice = m.voices.first;
    notifyListeners();
  }
  void setVoice(String v) { ttsVoice = v; notifyListeners(); }
  void setTtsText(String v) { ttsText = v; notifyListeners(); }

  /// Loads a picked `.srt` / `.vtt` (cues stripped to plain lines) or `.txt`.
  void applyUpload(String name, String content) {
    final String lower = name.toLowerCase();
    final bool isSrt = lower.endsWith('.srt');
    final bool isVtt = lower.endsWith('.vtt');
    final String text = (isSrt || isVtt) ? srtToPlainText(content) : content.trim();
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
  void setSpeed(String v) { speed = v; notifyListeners(); }
  void setTtsFormat(String v) { ttsFormat = v; notifyListeners(); }

  /// Media picker -> FFprobe duration -> FFmpeg 16 kHz mono WAV reference.
  Future<void> pickReferenceAudio() async {
    if (refLoading) return;
    final PickedMedia? media = await MediaPicker.pick(MediaKind.audio);
    if (media == null) return;
    refLoading = true;
    refAudioName = media.name;
    refAudioStatus = 'Reading audio…';
    notifyListeners();
    try {
      final String? path = media.path;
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

  void setRefSeconds(double v) { refSeconds = v; notifyListeners(); }
  void setCloneText(String v) { cloneText = v; notifyListeners(); }

  void setRenderSource(int v) { renderSource = v; notifyListeners(); }
  void setHtml(String v) { htmlCode = v; notifyListeners(); }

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

  /// Reads the video title/author/duration through yt-dlp.
  Future<void> probeVideo() async {
    if (videoUrl.trim().isEmpty || probing) return;
    probing = true;
    downloadError = null;
    downloadStatus = 'Reading video info…';
    notifyListeners();
    try {
      final MediaInfo info = await Downloader.probe(platform, videoUrl.trim());
      downloadTitle = info.title;
      downloadAuthor = info.author;
      downloadThumbnail = info.thumbnailUrl;
      downloadDuration = _formatDuration(info.duration);
    } catch (e) {
      downloadError = '$e';
    } finally {
      probing = false;
      downloadStatus = null;
      notifyListeners();
    }
  }

  Future<void> runDownload() async {
    if (videoUrl.trim().isEmpty || downloading) return;
    downloading = true;
    downloadProgress = 0;
    downloaded = false;
    downloadError = null;
    downloadPath = null;
    subtitlePath = null;
    downloadNote = null;
    downloadStatus = 'Starting…';
    notifyListeners();
    try {
      final DownloadResult result = await Downloader.download(
        DownloadRequest(
          platform: platform,
          url: videoUrl.trim(),
          resolution: resolution,
          container: container,
        ),
        onProgress: (double p) {
          downloadProgress = p;
          notifyListeners();
        },
        onStatus: (String status) {
          downloadStatus = status;
          notifyListeners();
        },
      );
      downloaded = true;
      downloadTitle = result.title;
      downloadAuthor = result.author;
      downloadPath = result.filePath;
      subtitlePath = result.subtitlePath;
      downloadNote = result.note;
    } catch (e) {
      downloadError = '$e';
    } finally {
      downloading = false;
      downloadStatus = null;
      notifyListeners();
    }
  }

  String _formatDuration(Duration d) {
    final String m = d.inMinutes.remainder(60).toString().padLeft(2, '0');
    final String s = d.inSeconds.remainder(60).toString().padLeft(2, '0');
    return d.inHours > 0 ? '${d.inHours}:$m:$s' : '$m:$s';
  }

  Future<void> runGenerate() async {
    if (ttsText.trim().isEmpty || generating) return;
    generating = true;
    generateProgress = 0;
    generatedPath = null;
    notifyListeners();
    for (int i = 1; i <= 12; i++) {
      await Future<void>.delayed(const Duration(milliseconds: 150));
      generateProgress = i / 12;
      notifyListeners();
    }
    generating = false;
    generatedPath = 'audio_${DateTime.now().millisecondsSinceEpoch}.${ttsFormat.toLowerCase()}';
    notifyListeners();
  }

  Future<void> runClone() async {
    if (cloneText.trim().isEmpty || cloning) return;
    cloning = true;
    cloneProgress = 0;
    cloned = false;
    notifyListeners();
    for (int i = 1; i <= 12; i++) {
      await Future<void>.delayed(const Duration(milliseconds: 150));
      cloneProgress = i / 12;
      notifyListeners();
    }
    cloning = false;
    cloned = true;
    notifyListeners();
  }

  Future<void> runRender() async {
    if (rendering) return;
    rendering = true;
    renderProgress = 0;
    rendered = false;
    notifyListeners();
    for (int i = 1; i <= 12; i++) {
      await Future<void>.delayed(const Duration(milliseconds: 160));
      renderProgress = i / 12;
      notifyListeners();
    }
    rendering = false;
    rendered = true;
    notifyListeners();
  }

  Future<void> downloadPack(ModelPack pack) async {
    if (pack.installed || pack.progress > 0) return;
    pack.progress = 0.01;
    notifyListeners();
    for (int i = 1; i <= 10; i++) {
      await Future<void>.delayed(const Duration(milliseconds: 160));
      pack.progress = i / 10;
      notifyListeners();
    }
    pack.progress = 0;
    pack.installed = true;
    notifyListeners();
  }
}
