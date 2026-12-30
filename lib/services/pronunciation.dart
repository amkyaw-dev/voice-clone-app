/// Text preparation for the device TTS engine: subtitle cues, acronyms and
/// English/Burmese mixing are normalised so the words are pronounced the way
/// a narrator would read them.
library;

class SpeechSegment {
  const SpeechSegment(this.text, this.lang);

  final String text;

  /// `my` for Burmese script, `en` for everything else.
  final String lang;
}

bool isBurmeseText(String text) {
  for (final int rune in text.runes) {
    if (rune >= 0x1000 && rune <= 0x109F) return true;
  }
  return false;
}

/// Acronyms that are read letter by letter.
const Set<String> _spellOut = <String>{
  'API',
  'AST',
  'AI',
  'ML',
  'DL',
  'UI',
  'UX',
  'URL',
  'URI',
  'HTML',
  'CSS',
  'JSON',
  'XML',
  'SQL',
  'SDK',
  'PDF',
  'PNG',
  'JPG',
  'JPEG',
  'MP3',
  'MP4',
  'WAV',
  'GIF',
  'SRT',
  'VTT',
  'TTS',
  'STT',
  'GPT',
  'CPU',
  'GPU',
  'RAM',
  'ROM',
  'USB',
  'SMS',
  'OTP',
  'VPN',
  'IP',
  'DNS',
  'HTTP',
  'HTTPS',
  'FAQ',
  'CEO',
  'CTO',
  'USA',
  'UK',
  'UN',
  'TV',
  'DVD',
  'GPS',
  'SIM',
  'PIN',
  'ID',
  'CV',
  'DJ',
  'FYI',
  'DIY',
  'ETC',
  'LLM',
  'OCR',
  'TXT',
};

/// Acronyms that are read as ordinary words.
const Set<String> _asWord = <String>{
  'AIDS',
  'NASA',
  'NATO',
  'ASAP',
  'RADAR',
  'LASER',
  'UNESCO',
  'COVID',
  'AWOL',
  'SCUBA',
  'SWAT',
  'FIFA',
  'NASDAQ',
  'OPEC',
  'UNICEF',
};

/// Lower-case pronunciation fixes for tokens the engine usually misreads.
const Map<String, String> _fixes = <String, String>{
  'ok': 'okay',
  'wifi': 'why fye',
  'wlan': 'W L A N',
  'ffmpeg': 'F F mpeg',
  'ffprobe': 'F F probe',
  'nginx': 'engine x',
  'kubernetes': 'kuber net ease',
  'youtube': 'you tube',
  'tiktok': 'tick tock',
  'chatgpt': 'Chat G P T',
  'openai': 'Open A I',
  'github': 'git hub',
  'whatsapp': 'whats app',
  'telegram': 'tele gram',
  'wav': 'wave',
};

/// Subtitle cue words: English key -> Burmese reading.
const Map<String, String> _cueToMyanmar = <String, String>{
  'music': 'ဂီတ',
  'bgm': 'နောက်ခံဂီတ',
  'instrumental': 'တူရိယာဂီတ',
  'song': 'သီချင်း',
  'singing': 'သီချင်းဆိုသံ',
  'laughter': 'ရယ်မောသံ',
  'laughing': 'ရယ်မောသံ',
  'laughs': 'ရယ်သံ',
  'chuckles': 'ရယ်သံ',
  'applause': 'လက်ခုပ်သံ',
  'clapping': 'လက်ခုပ်သံ',
  'cheering': 'အော်ဟစ်သံ',
  'cheers': 'အော်ဟစ်သံ',
  'sigh': 'သက်ပြင်းချသံ',
  'sighs': 'သက်ပြင်းချသံ',
  'sighing': 'သက်ပြင်းချသံ',
  'cough': 'ချောင်းဆိုးသံ',
  'coughs': 'ချောင်းဆိုးသံ',
  'coughing': 'ချောင်းဆိုးသံ',
  'sneeze': 'နှာချေသံ',
  'sneezes': 'နှာချေသံ',
  'knock': 'တံခါးခေါက်သံ',
  'knocks': 'တံခါးခေါက်သံ',
  'knocking': 'တံခါးခေါက်သံ',
  'door closes': 'တံခါးပိတ်သံ',
  'door opens': 'တံခါးဖွင့်သံ',
  'door slams': 'တံခါးပိတ်သံ',
  'phone ringing': 'ဖုန်းမြည်သံ',
  'phone rings': 'ဖုန်းမြည်သံ',
  'ringtone': 'ဖုန်းမြည်သံ',
  'footsteps': 'ခြေသံ',
  'thunder': 'မိုးကြိုးသံ',
  'rain': 'မိုးသံ',
  'wind': 'လေသံ',
  'bell': 'ခေါင်းလောင်းသံ',
  'music playing': 'ဂီတ',
  'music fades': 'ဂီတ',
  'background music': 'နောက်ခံဂီတ',
  'pause': 'ခဏရပ်',
  'silence': 'တိတ်ဆိတ်',
  'whispering': 'တီးတိုးပြောသံ',
  'shouting': 'အော်ဟစ်သံ',
  'screaming': 'အော်သံ',
  'crying': 'ငိုသံ',
  'sobbing': 'ငိုသံ',
  'gasp': 'အသက်ရှူသံ',
  'gasping': 'အသက်ရှူသံ',
  'breathing': 'အသက်ရှူသံ',
  'heartbeat': 'နှလုံးခုန်သံ',
  'gunshot': 'သေနတ်သံ',
  'explosion': 'ပေါက်ကွဲသံ',
  'siren': 'အချက်ပေးသံ',
  'horn': 'ဟွန်းသံ',
  'car engine': 'ကားအင်ဂျင်သံ',
  'birds chirping': 'ငှက်သံ',
  'dog barking': 'ခွေးဟောင်သံ',
  'crowd': 'လူအုပ်စု',
  'inaudible': 'ပြောသံမရှင်း',
};

/// Reverse map for English voices reading Burmese cue words.
final Map<String, String> _cueToEnglish = <String, String>{
  for (final MapEntry<String, String> e in _cueToMyanmar.entries)
    e.value: e.key,
};

final RegExp _musicNote = RegExp(r'[♪♫♬🎵🎶🎼]+');
final RegExp _bracketCue = RegExp(r'[\(\[]([^\(\)\[\]]{1,80})[\)\]]');
final RegExp _assTag = RegExp(r'\{\\[^}]*\}');
final RegExp _htmlTag = RegExp(r'<[^>]+>');
final RegExp _timeCode = RegExp(r'^\s*\d{1,2}:\d{2}(:\d{2})?[.,]\d{1,3}\s*-->');
final RegExp _cueIndex = RegExp(r'^\s*\d+\s*$');
final RegExp _spaces = RegExp(r'[ \t]+');
final RegExp _lettersOrDigits = RegExp(r'[\p{L}\p{N}]', unicode: true);

/// Flattens pasted SRT / VTT blocks into plain narration lines.
String flattenSubtitles(String raw) {
  final String normalized = raw.replaceAll('\r\n', '\n').replaceAll('\r', '\n');
  final List<String> lines = <String>[];
  for (final String line in normalized.split('\n')) {
    final String t = line.trim();
    if (t.isEmpty) continue;
    if (t.startsWith('WEBVTT') || t.startsWith('NOTE')) continue;
    if (_cueIndex.hasMatch(t)) continue;
    if (_timeCode.hasMatch(t)) continue;
    lines.add(t.replaceAll(_assTag, '').replaceAll(_htmlTag, ''));
  }
  final List<String> deduped = <String>[];
  for (final String line in lines) {
    if (deduped.isEmpty || deduped.last != line) deduped.add(line);
  }
  return deduped.join('\n');
}

String _cueKey(String inner) => inner
    .toLowerCase()
    .replaceAll(RegExp(r'[^\p{L}\p{M}\p{N}\s]', unicode: true), ' ')
    .replaceAll(_spaces, ' ')
    .trim();

/// Words for a subtitle cue such as `(music)` or `(ဂီတ)`.
String? _cueWord(String inner, bool burmeseTarget) {
  final String key = _cueKey(inner);
  if (key.isEmpty) return null;
  if (burmeseTarget) {
    final String? direct = _cueToMyanmar[key];
    if (direct != null) return direct;
    for (final MapEntry<String, String> e in _cueToMyanmar.entries) {
      if (key.contains(' ${e.key} ')) return e.value;
      if (key.startsWith('${e.key} ') || key.endsWith(' ${e.key}')) {
        return e.value;
      }
    }
    return null;
  }
  return _cueToEnglish[key];
}

String _spell(String word) => word.split('').join(' ');

/// Splits `ChatGPT` style words so the trailing caps are spelled out.
String _splitCamel(String token) {
  final RegExpMatch? m =
      RegExp(r'^([A-Za-z][a-z]+)([A-Z]{2,}[A-Za-z]*)$').firstMatch(token);
  if (m == null) return token;
  return '${m.group(1)} ${m.group(2)}';
}

String _acronym(String token) {
  final String upper = token.toUpperCase();
  if (_asWord.contains(upper)) return token;
  if (_spellOut.contains(upper)) return _spell(upper);
  if (!RegExp(r'[AEIOUY]').hasMatch(upper)) return _spell(upper);
  return token;
}

/// Rewrites one whitespace-separated token (acronyms, dotted forms, fixes).
String _token(String word) {
  if (word.isEmpty) return word;
  final String camel = _splitCamel(word);
  if (camel != word) return camel.split(' ').map(_token).join(' ');
  if (RegExp(r'^([A-Za-z]\.){2,}[A-Za-z]?\.?$').hasMatch(word)) {
    final String letters = word.replaceAll('.', '').toUpperCase();
    if (letters.length >= 2) return _spell(letters);
  }
  final String? fix = _fixes[word.toLowerCase()];
  if (fix != null) return fix;
  if (word.length >= 2 &&
      word == word.toUpperCase() &&
      _spellOut.contains(word)) {
    return _spell(word);
  }
  if (word.length >= 2 &&
      word == word.toUpperCase() &&
      RegExp(r'^[A-Z]+$').hasMatch(word)) {
    return _acronym(word);
  }
  if (word.contains('-')) return word.split('-').map(_token).join(' ');
  return word;
}

/// Normalises [raw] into the exact wording the TTS engine should read.
String speechText(String raw) {
  if (raw.trim().isEmpty) return '';
  String text = raw;
  if (text.contains('-->') || text.trimLeft().startsWith('WEBVTT')) {
    text = flattenSubtitles(text);
  }
  text = text.replaceAll(_assTag, '').replaceAll(_htmlTag, '');
  final bool burmese = isBurmeseText(text);

  // Music notes become a spoken word so the cue is not dropped.
  text = text.replaceAll(_musicNote, burmese ? ' ဂီတ ' : ' music ');

  // `(music)`, `[Music]`, `(ဂီတ)` … are read aloud, not skipped.
  text = text.replaceAllMapped(_bracketCue, (Match m) {
    final String inner = m.group(1)!.trim();
    final String? cue = _cueWord(inner, burmese);
    if (cue != null) return ' $cue ';
    if (!_lettersOrDigits.hasMatch(inner)) return ' ';
    return ' $inner ';
  });

  // Multi-word names that the token pass would split apart.
  text = text.replaceAll(
    RegExp(r'\bchat\s*-?\s*gpt\b', caseSensitive: false),
    'Chat G P T',
  );
  text = text.replaceAll(
    RegExp(r'\bopen\s*-?\s*ai\b', caseSensitive: false),
    'Open A I',
  );

  final List<String> outLines = <String>[];
  for (final String line in text.split('\n')) {
    if (line.trim().isEmpty) continue;
    final String joined = line
        .split(' ')
        .map(_token)
        .where((String w) => w.isNotEmpty)
        .join(' ')
        .replaceAll(_spaces, ' ')
        .trim();
    if (joined.isNotEmpty) outLines.add(joined);
  }
  return outLines.join('\n');
}

/// Splits [text] into per-language runs so a Burmese voice reads the Burmese
/// parts and an English voice reads the English parts.
List<SpeechSegment> speechSegments(String text) {
  final List<SpeechSegment> segments = <SpeechSegment>[];

  void add(String chunk, String lang) {
    final String trimmed = chunk.trim();
    if (trimmed.isEmpty) return;
    if (segments.isNotEmpty && segments.last.lang == lang) {
      segments[segments.length - 1] =
          SpeechSegment('${segments.last.text} $trimmed', lang);
      return;
    }
    segments.add(SpeechSegment(trimmed, lang));
  }

  for (final String line in text.split('\n')) {
    if (line.trim().isEmpty) continue;
    final StringBuffer buffer = StringBuffer();
    String? lang;
    for (final int rune in line.runes) {
      final String kind;
      if (rune >= 0x1000 && rune <= 0x109F) {
        kind = 'my';
      } else if ((rune >= 0x41 && rune <= 0x5A) ||
          (rune >= 0x61 && rune <= 0x7A)) {
        kind = 'en';
      } else {
        kind = '';
      }
      if (kind.isNotEmpty && lang != null && kind != lang) {
        add(buffer.toString(), lang);
        buffer.clear();
      }
      if (kind.isNotEmpty) lang = kind;
      buffer.write(String.fromCharCode(rune));
    }
    if (lang != null) add(buffer.toString(), lang);
  }
  return segments;
}

/// True when the engine would otherwise misread [raw].
bool needsPronunciation(String raw) => speechText(raw) != raw.trim();
