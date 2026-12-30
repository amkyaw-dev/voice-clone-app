/// Burmese + English grapheme-to-phoneme front end for Nara Mini v1
/// (a Dart port of the model's `frontend/` rules: normalization, syllable
/// parsing, lexicon + mined voicing/schwa rules, numbers and names).
library;

const String _kinzi = 'င်္';
const String _cons = 'က-အ';
const String _indep = 'ဣ-ဧဩဪ';
const String _asat = '်';
const String _midSyl = 'ါာိီုူေဲံ့း်ျြွှ';

const List<List<String>> _indepToA = <List<String>>[
  <String>['ဣ', 'အိ'],
  <String>['ဤ', 'အီ'],
  <String>['ဥ', 'အု'],
  <String>['ဦ', 'အူ'],
  <String>['ဧ', 'အေ'],
  <String>['ဩ', 'အော'],
  <String>['ဪ', 'အော်'],
];

final RegExp _stack = RegExp('([\u1000-\u1021])\u1039');

String naraNormalize(String text) {
  String out = text.replaceAll('\u200b', '').replaceAll('\ufeff', '');
  out = out.replaceAll('့်', '့်');
  out = out.replaceAll('သြော်', 'ဪ');
  out = out.replaceAll('သြ', 'ဩ');
  for (final List<String> pair in _indepToA) {
    out = out.replaceAll(pair[0], pair[1]);
  }
  out = out.replaceAll(_kinzi, 'င်');
  out = out.replaceAllMapped(_stack, (Match m) => '${m[1]}်');
  out = out.replaceAll('ဿ', 'သ်သ');
  out = out.replaceAll('၎င်း', 'လည်းကောင်း');
  out = out
      .replaceAll('၌', 'နှိုက်')
      .replaceAll('၍', 'ရွေ့')
      .replaceAll('၏', 'အိ');
  return out;
}

final RegExp _latinRun = RegExp("[A-Za-z][A-Za-z']*");
final RegExp _sylBreak = RegExp(
  '(?<![$_cons])(?=[$_cons$_indep])|(?<=[$_cons])(?=[$_cons$_indep])(?!(?:[$_cons]$_asat))',
);
final RegExp _consOrIndep = RegExp('[$_cons$_indep]');

/// Splits normalized Burmese text into syllable chunks (rules + Latin runs).
List<String> splitSyllables(String text) {
  final List<String> out = <String>[];
  String cur = '';
  int i = 0;
  final int n = text.length;
  while (i < n) {
    final String ch = text[i];
    if (_consOrIndep.hasMatch(ch)) {
      final bool isFinal = i + 1 < n && text[i + 1] == _asat;
      if (cur.isNotEmpty && !isFinal) {
        out.add(cur);
        cur = ch;
      } else {
        cur += ch;
      }
      i++;
    } else if ('ါာိီုူေဲံ့း်ျြွှ\ue001'.contains(ch)) {
      cur += ch;
      i++;
    } else {
      if (cur.isNotEmpty) {
        out.add(cur);
        cur = '';
      }
      final Match? m = _latinRun.matchAsPrefix(text, i);
      if (m != null) {
        out.add(m.group(0)!);
        i = m.end;
        continue;
      }
      out.add(ch);
      i++;
    }
  }
  if (cur.isNotEmpty) out.add(cur);
  return out;
}

const Map<String, String> _onset = <String, String>{
  'က': 'k', 'ခ': 'kʰ', 'ဂ': 'g', 'ဃ': 'g', 'င': 'ŋ', 'စ': 's', 'ဆ': 'sʰ',
  'ဇ': 'z', 'ဈ': 'z', 'ည': 'ɲ', 'ဉ': 'ɲ', 'ဋ': 't', 'ဌ': 'tʰ', 'ဍ': 'd',
  'ဎ': 'd', 'ဏ': 'n', 'တ': 't', 'ထ': 'tʰ', 'ဒ': 'd', 'ဓ': 'd', 'န': 'n',
  'ပ': 'p', 'ဖ': 'pʰ', 'ဗ': 'b', 'ဘ': 'b', 'မ': 'm', 'ယ': 'j', 'ရ': 'j',
  'လ': 'l', 'ဝ': 'w', 'သ': 'θ', 'ဟ': 'h', 'ဠ': 'l', 'အ': 'ʔ',
};
const Map<String, String> _velarPal = <String, String>{
  'k': 'tɕ',
  'kʰ': 'tɕʰ',
  'g': 'dʑ',
};
const Map<String, String> _aspirate = <String, String>{
  'm': 'm̥',
  'n': 'n̥',
  'ɲ': 'ɲ̥',
  'ŋ': 'ŋ̊',
  'l': 'l̥',
  'j': 'ʃ',
  'w': 'w̥',
};
const List<List<String>> _indepSyl = <List<String>>[
  <String>['ဣ', 'ʔ', 'i', 'ˀ'],
  <String>['ဤ', 'ʔ', 'i', '˧'],
  <String>['ဥ', 'ʔ', 'u', 'ˀ'],
  <String>['ဦ', 'ʔ', 'u', '˧'],
  <String>['ဧ', 'ʔ', 'e', '˧'],
  <String>['ဩ', 'ʔ', 'ɔ', '˥'],
  <String>['ဪ', 'ʔ', 'ɔ', '˧'],
];
const Map<String, List<String>> _vowels = <String, List<String>>{
  '': <String>['a', 'ˀ'],
  'ာ': <String>['a', '˧'],
  'ိ': <String>['i', 'ˀ'],
  'ီ': <String>['i', '˧'],
  'ု': <String>['u', 'ˀ'],
  'ူ': <String>['u', '˧'],
  'ေ': <String>['e', '˧'],
  'ဲ': <String>['ɛ', '˥'],
  'ော': <String>['ɔ', '˥'],
  'ို': <String>['o', '˧'],
};
const String _fK = 'ကဂ';
const String _fS = 'စဇ';
const String _fT = 'တဒပဗဋဍသ';
const String _fN = 'နမဏ';
const String _fNg = 'င';
const String _fNy = 'ဉ';
const Map<String, String> _fcChars = <String, String>{
  'F_K': _fK, 'F_S': _fS, 'F_T': _fT, 'F_N': _fN, 'F_NG': _fNg, 'F_NY': _fNy,
};
const Map<String, String> _rhymeClosed = <String, String>{
  '|$_fK': 'ɛʔ', '|$_fS': 'ɪʔ', '|$_fT': 'aʔ', 'ိ|$_fT': 'eɪʔ',
  'ု|$_fT': 'oʊʔ', 'ွ|$_fT': 'ʊʔ', 'ို|$_fK': 'aɪʔ', 'ော|$_fK': 'aʊʔ',
  'ွ|$_fS': 'ɪʔ', 'ိ|$_fS': 'ɪʔ', 'ု|$_fS': 'ʊʔ', '|$_fNg': 'ɪɴ',
  '|$_fNy': 'ɪɴ', '|$_fN': 'aɴ', 'ာ|$_fT': 'aʔ', 'ာ|$_fN': 'aɴ',
  'ေ|$_fT': 'ɪʔ', 'ု|$_fK': 'oʊʔ', 'ာ|$_fNy': 'ɪɴ', 'ိ|$_fK': 'eɪʔ',
  'ိ|$_fNg': 'eɪɴ', 'ို|$_fN': 'aɪɴ', 'ိ|$_fN': 'eɪɴ', 'ု|$_fN': 'oʊɴ',
  'ွ|$_fN': 'ʊɴ', 'ို|$_fNg': 'aɪɴ', 'ော|$_fNg': 'aʊɴ',
};

String? _finalClass(String c) {
  if (_fK.contains(c)) return 'F_K';
  if (_fS.contains(c)) return 'F_S';
  if (_fT.contains(c)) return 'F_T';
  if (_fN.contains(c)) return 'F_N';
  if (_fNg.contains(c)) return 'F_NG';
  if (_fNy.contains(c)) return 'F_NY';
  return null;
}

const Map<String, String> _punct = <String, String>{
  '၊': ',', '။': '.', ',': ',', '.': '.', '?': '?', '!': '!', ' ': ' ',
};

final RegExp _sylRe = RegExp(
  '^([$_cons])([ျြွှ]*)([ါာိီုူေဲ]*)(?:([$_cons])်)?(ံ?)(့?)(း?)(့?)\$',
);

/// `k-a-˧` style parse, or null when the syllable cannot be parsed.
String? naraParseSyllable(String s) {
  for (final List<String> indep in _indepSyl) {
    if (indep[0] == s) return '${indep[1]}-${indep[2]}-${indep[3]}';
  }
  final RegExpMatch? m = _sylRe.firstMatch(s);
  if (m == null) return null;
  final String base = m[1]!;
  final String meds = m[2]!;
  String vows = m[3]!;
  final String? fin = m[4];
  final String anusvara = m[5]!;
  final String dot1 = m[6]!;
  final String visarga = m[7]!;
  final String dot2 = m[8]!;
  final String dot = dot1.isNotEmpty ? dot1 : dot2;

  String onset = _onset[base]!;
  String medial = '';
  if (meds.contains('ှ')) {
    onset = _aspirate[onset] ?? onset;
  }
  if (meds.contains('ျ') || meds.contains('ြ')) {
    if (_velarPal.containsKey(onset)) {
      onset = _velarPal[onset]!;
    } else if (onset == 'ŋ') {
      onset = 'ɲ';
    } else if (onset == 'ʃ' || onset == 'j') {
      // keep
    } else {
      medial = 'j';
    }
  }
  bool hasW = meds.contains('ွ');
  vows = vows.replaceAll('ါ', 'ာ');
  final List<String> vkeys = vows.split('')..sort((String a, String b) {
      const String order = 'ေိီုူာဲ';
      return order.indexOf(a).compareTo(order.indexOf(b));
    });
  final String vkey = vkeys.join();

  String? rhyme;
  String? tone;
  if (fin != null || anusvara.isNotEmpty) {
    final String? fc = anusvara.isNotEmpty ? 'F_N' : _finalClass(fin ?? '');
    if (fin != null && 'ယ'.contains(fin)) {
      rhyme = vkey == 'ို' ? 'o' : 'ɛ';
      tone = '˧';
    } else if (fin != null && 'လဟ'.contains(fin)) {
      final List<String>? v = _vowels[vkey];
      if (v == null) return null;
      rhyme = v[0];
      tone = '˧';
    } else if (fin != null && fin == 'ည') {
      rhyme = vkey == 'ေ' ? 'ɛ' : 'e';
      tone = '˧';
    } else if (fc != null) {
      String wkey = vkey;
      if (hasW && vkey.isEmpty && _rhymeClosed.containsKey('ွ|$fc')) {
        wkey = 'ွ';
        hasW = false;
      }
      final String? rhymeLookup = _rhymeClosed['$wkey|${_fcChars[fc]}'];
      rhyme = rhymeLookup;
      if (rhyme == null) return null;
      if (base == 'ဝ' && vkey.isEmpty) {
        rhyme = <String, String>{'aʔ': 'ʊʔ', 'aɴ': 'ʊɴ'}[rhyme] ?? rhyme;
      }
      tone = rhyme.endsWith('ʔ') ? null : '˧';
    } else {
      return null;
    }
  } else {
    final List<String>? v = _vowels[vkey];
    if (v == null) return null;
    rhyme = v[0];
    tone = v[1];
  }

  if (tone != null) {
    if (visarga.isNotEmpty) {
      tone = '˥';
    } else if (dot.isNotEmpty) {
      tone = 'ˀ';
    }
  }
  final List<String> parts = <String>[onset];
  if (hasW) medial = medial.isEmpty ? 'w' : '$medial${'w'}';
  if (medial.isNotEmpty) parts.add(medial);
  parts.add(rhyme);
  if (tone != null && tone.isNotEmpty) parts.add(tone);
  return parts.join('-');
}

const Map<String, String> _voiceMap = <String, String>{
  'k': 'g', 'kʰ': 'g', 's': 'z', 'sʰ': 'z', 't': 'd', 'tʰ': 'd',
  'p': 'b', 'pʰ': 'b', 'tɕ': 'dʑ', 'tɕʰ': 'dʑ', 'θ': 'ð',
};
const Set<String> _classifiers = <String>{
  'ယောက်', 'ခု', 'ခါ', 'နေ့', 'ချက်', 'ချောင်း', 'လုံး', 'ဖက်', 'ကောင်',
  'ရက်', 'မျိုး', 'ပတ်', 'ခေါက်', 'စု', 'ပါး', 'စီး', 'ဆူ', 'ရွက်', 'စောင်',
  'လက်', 'ပင်', 'အုပ်', 'ထည်', 'ခွန်း', 'လှမ်း', 'ဝိုင်း', 'သျှူး', 'ချောင်',
  'နာရီ', 'မိနစ်', 'လ', 'နှစ်', 'ကြိမ်', 'ဦး', 'ပုဒ်', 'ခန်း', 'တန်း',
};
const String _vowelOrFinal = 'ါာိီုူေဲံ့း်';
const Set<String> _tones = <String>{'ˀ', '˥', '˧', '˩', '˨', '˦'};

bool _titReduces(List<String> chunk, int i) {
  final String nxt = chunk[i + 1];
  if (_classifiers.contains(nxt)) return true;
  if (i > 0) {
    final List<String> big = <String>[chunk[i - 1], chunk[i]];
    if (i + 3 <= chunk.length &&
        chunk[i + 1] == big[0] &&
        chunk[i + 2] == big[1]) {
      return false;
    }
    if (i >= 3 && chunk[i - 3] == big[0] && chunk[i - 2] == big[1]) {
      return false;
    }
    if (chunk[i - 1] == nxt) return false;
  }
  return true;
}

List<String?> _applyMined(
  List<String> chunk,
  List<String?> parses,
  Set<String> minedV,
  Set<String> minedS,
) {
  final List<String?> out = List<String?>.from(parses);
  for (int i = 0; i < chunk.length && i < out.length; i++) {
    final String syl = chunk[i];
    final String? p = out[i];
    if (p == null) continue;
    final List<String> parts = p.split('-');
    if (syl == 'တစ်' && i + 1 < chunk.length && _titReduces(chunk, i)) {
      out[i] = 't-ə';
      continue;
    }
    if (i > 0 &&
        minedV.contains('${chunk[i - 1]}\u0000$syl') &&
        _voiceMap.containsKey(parts[0])) {
      parts[0] = _voiceMap[parts[0]]!;
      out[i] = parts.join('-');
    }
    if (i + 1 < chunk.length && minedS.contains('${chunk[i + 1]}\u0000$syl')) {
      final String onset = parts.isEmpty ? '' : parts[0];
      out[i] = '$onset-ə';
    }
  }
  return out;
}

/// Phoneme string for [text] using the Nara rules (syllable tokens are dashed).
String naraG2p(String text, NaraLexicon lex) {
  String norm = naraNormalize(text);
  norm = norm.replaceAll('ော်', '\ue001').replaceAll('ေါ်', '\ue001');

  final List<String> keys = lex.lexicon.keys.toList()
    ..sort((String a, String b) => b.length.compareTo(a.length));

  // Split into lexicon hits (phonemes) and raw characters.
  final List<List<String>> chunks = <List<String>>[]; // ['PHON', value] | ['RAW', ch]
  int i = 0;
  final int n = norm.length;
  while (i < n) {
    String? hit;
    for (final String k in keys) {
      if (!norm.startsWith(k, i)) continue;
      final int j = i + k.length;
      if (j < n && _midSyl.contains(norm[j])) continue;
      hit = k;
      break;
    }
    if (hit != null) {
      chunks.add(<String>['PHON', lex.lexicon[hit]!]);
      i += hit.length;
    } else {
      chunks.add(<String>['RAW', norm[i]]);
      i++;
    }
  }

  final List<String> out = <String>[];

  void flush(String buf) {
    final List<String> syls = splitSyllables(buf);
    final List<String> runSyl = <String>[];

    void closeRun() {
      if (runSyl.isEmpty) return;
      final List<String?> parses = <String?>[];
      for (final String s in runSyl) {
        if (s == '\ue001') {
          parses.add('ʔ-ɔ-˧');
        } else if (s.contains('\ue001')) {
          final String? p =
              naraParseSyllable(s.replaceAll('\ue001', 'ော'));
          parses.add(p == null ? null : p.replaceFirst(RegExp('ɔ-˥\$'), 'ɔ-˧'));
        } else {
          parses.add(naraParseSyllable(s));
        }
      }
      for (final String? p in _applyMined(runSyl, parses, lex.minedV, lex.minedS)) {
        if (p != null) out.add(p);
      }
      runSyl.clear();
    }

    for (final String syl in syls) {
      if (_consOrIndep.hasMatch(syl[0]) || syl.contains('\ue001')) {
        runSyl.add(syl);
      } else {
        closeRun();
        if (_punct.containsKey(syl)) {
          out.add(_punct[syl]!);
        } else if (syl.trim().isNotEmpty) {
          out.add(syl);
        } else {
          out.add(' ');
        }
      }
    }
    closeRun();
  }

  String buf = '';
  for (final List<String> chunk in chunks) {
    if (chunk[0] == 'RAW') {
      buf += chunk[1];
    } else {
      if (buf.isNotEmpty) {
        flush(buf);
        buf = '';
      }
      out.add(chunk[1]);
    }
  }
  if (buf.isNotEmpty) flush(buf);

  bool isEn(String tok) =>
      !tok.contains('-') && RegExp('[A-Za-zæðθŋʒɐ-ʯᵻˈˌː]').hasMatch(tok);

  final List<String> merged = <String>[];
  for (int idx = 0; idx < out.length; idx++) {
    final String tok = out[idx];
    if (tok == ' ') {
      String? next;
      for (int j = idx + 1; j < out.length; j++) {
        if (out[j] != ' ') {
          next = out[j];
          break;
        }
      }
      if (merged.isNotEmpty &&
          !<String>[',', '.', '?', '!'].contains(merged.last) &&
          !isEn(merged.last) &&
          (next == null || !isEn(next))) {
        merged.add(',');
      }
    } else if (<String>['.', '?', '!', ','].contains(tok)) {
      if (merged.isNotEmpty && merged.last == ',') {
        merged[merged.length - 1] = tok;
      } else if (merged.isNotEmpty && <String>['.', '?', '!'].contains(merged.last)) {
        if (tok != merged.last) merged.add(tok);
      } else {
        merged.add(tok);
      }
    } else {
      merged.add(tok);
    }
  }
  while (merged.isNotEmpty && merged.last == ',') {
    merged.removeLast();
  }
  while (merged.isNotEmpty && <String>[',', '.', '?', '!'].contains(merged.first)) {
    merged.removeAt(0);
  }
  return merged.join(' ');
}

const Map<String, String> _charMap = <String, String>{
  'k': 'k', 'g': 'ɡ', 'ŋ': 'ŋ', 's': 's', 'z': 'z', 'ɲ': 'ɲ', 't': 't',
  'd': 'd', 'n': 'n', 'p': 'p', 'b': 'b', 'm': 'm', 'j': 'j', 'r': 'r',
  'l': 'l', 'w': 'w', 'θ': 'θ', 'ð': 'ð', 'h': 'h', 'ʔ': 'ʔ', 'ʃ': 'ʃ',
  'f': 'f', 'kʰ': 'kʰ', 'sʰ': 'sʰ', 'tʰ': 'tʰ', 'pʰ': 'pʰ', 'tɕ': 'ʧ',
  'tɕʰ': 'ʧʰ', 'dʑ': 'ʤ', 'm̥': 'ʰm', 'n̥': 'ʰn', 'ɲ̥': 'ʰɲ', 'ŋ̊': 'ʰŋ',
  'l̥': 'ʰl', 'w̥': 'w', 'a': 'a', 'i': 'i', 'u': 'u', 'e': 'e', 'ɛ': 'ɛ',
  'ɔ': 'ɔ', 'o': 'o', 'ə': 'ə', 'ɴ': 'ɴ', 'ʔfin': 'ʔ', 'eɪ': 'A',
  'oʊ': 'O', 'aɪ': 'I', 'aʊ': 'W', '˧': '→', '˥': '↗', 'ˀ': '↓',
};

const Map<String, List<String>> _rhymeSplit = <String, List<String>>{
  'ɪɴ': <String>['i', 'ɴ'], 'aɴ': <String>['a', 'ɴ'], 'eɪɴ': <String>['A', 'ɴ'],
  'oʊɴ': <String>['O', 'ɴ'], 'ʊɴ': <String>['u', 'ɴ'], 'aɪɴ': <String>['I', 'ɴ'],
  'aʊɴ': <String>['W', 'ɴ'], 'ɪʔ': <String>['i', 'ʔ'], 'ʊʔ': <String>['u', 'ʔ'],
  'aʔ': <String>['a', 'ʔ'], 'ɛʔ': <String>['ɛ', 'ʔ'], 'eɪʔ': <String>['A', 'ʔ'],
  'oʊʔ': <String>['O', 'ʔ'], 'aɪʔ': <String>['I', 'ʔ'], 'aʊʔ': <String>['W', 'ʔ'],
  'a': <String>['a'], 'i': <String>['i'], 'u': <String>['u'],
  'e': <String>['e'], 'ɛ': <String>['ɛ'], 'ɔ': <String>['ɔ'],
  'o': <String>['o'], 'ə': <String>['ə'],
};

String _sylToChars(String syl) {
  final List<String> parts = syl.split('-');
  String? tone;
  if (parts.isNotEmpty && const <String>{'˧', '˥', 'ˀ'}.contains(parts.last)) {
    tone = parts.last;
  }
  final List<String> core =
      tone != null ? parts.sublist(0, parts.length - 1) : parts;
  final String onset = core.first;
  final List<String> meds = core.length > 2 ? core.sublist(1, core.length - 1) : const <String>[];
  final String rhyme = core.last;
  final StringBuffer sb = StringBuffer(_charMap[onset] ?? onset);
  for (final String m in meds) {
    sb.write(_charMap[m] ?? m);
  }
  final List<String>? split = _rhymeSplit[rhyme];
  if (split != null) {
    for (final String c in split) {
      sb.write(_charMap[c] ?? c);
    }
  } else {
    sb.write(_charMap[rhyme] ?? rhyme);
  }
  if (tone != null) sb.write(_charMap[tone] ?? tone);
  return sb.toString();
}

final RegExp _ipa = RegExp('[A-Za-zæðθŋʒɐ-ʯᵻˈˌː]');

/// Mirrors Python's `re.match(r'^[^\W\d]', tok)` with a Unicode word char.
bool _startsWord(String tok) {
  if (tok.isEmpty) return false;
  final String ch = String.fromCharCode(tok.runes.first);
  return ch == '_' || RegExp(r'\p{L}', unicode: true).hasMatch(ch);
}

/// Phoneme characters ready for the model vocabulary.
String naraPhonemize(String text, NaraLexicon lex) {
  final String phon = naraG2p(text, lex);
  final List<String> out = <String>[];
  for (final String tok in phon.split(' ')) {
    if (tok.isEmpty) continue;
    try {
      if (<String>[',', '.', '?', '!'].contains(tok)) {
        out.add(tok);
      } else if (tok.contains('-') || _rhymeSplit.containsKey(tok)) {
        out.add(tok.contains('-') ? _sylToChars(tok) : tok);
      } else if (_ipa.hasMatch(tok)) {
        out.add(tok);
      } else if (_startsWord(tok)) {
        out.add(_sylToChars(tok));
      }
    } on Object {
      continue;
    }
  }
  return out.join(' ');
}

// ----------------------------------------------------------------- names

const Map<String, String> _nameMap = <String, String>{
  'ma': 'ma→', 'daw': 'dɔ→', 'ko': 'ko→', 'u': 'ʔu↗', 'tin': 'tiɴ→',
  'shwe': 'ʃwe→', 'aung': 'ʔaʊɴ→', 'kyaw': 'ʧɔ→', 'zaw': 'zɔ→', 'hla': 'ʰla→',
  'htet': 'tʰɛʔ', 'naing': 'naɪɴ→', 'thu': 'θu→', 'moe': 'mo↗', 'myat': 'mjaʔ',
  'min': 'miɴ→', 'nyunt': 'ɲʊɴ↓', 'khin': 'kʰiɴ→', 'mya': 'mja↗', 'hnin': 'ʰniɴ→',
  'su': 'su→', 'phyo': 'pʰjo↗', 'htun': 'tʰʊɴ→', 'tun': 'tʊɴ→', 'oo': 'ʔu↗',
  'zin': 'ziɴ→', 'thet': 'θɛʔ', 'nay': 'ne→', 'lin': 'liɴ→', 'kaung': 'kaʊɴ→',
  'shein': 'ʃeɪɴ→', 'hein': 'heɪɴ→', 'myo': 'mjo↗', 'thant': 'θaɴ↓', 'san': 'saɴ↗',
  'win': 'wɪɴ→', 'may': 'me→', 'soe': 'so↗', 'ye': 'jɛ↗', 'wai': 'we→',
  'thida': 'θi→ də ɡa→',
};
const Set<String> _ambig = <String>{
  'win', 'may', 'san', 'u', 'so', 'soe', 'ye', 'tin', 'ma',
};
final RegExp _nameWord = RegExp(r'\b[A-Z][a-z]+\b|\bU\b');

String naraPrepareNames(String text) {
  final List<Match> words = _nameWord.allMatches(text).toList();
  final Set<int> keep = <int>{};
  for (int i = 0; i < words.length; i++) {
    final Match m = words[i];
    final String w = m.group(0)!.toLowerCase();
    if (!_nameMap.containsKey(w)) continue;
    if (_ambig.contains(w)) {
      final bool prevOk = i > 0 &&
          _nameMap.containsKey(words[i - 1].group(0)!.toLowerCase()) &&
          text.substring(words[i - 1].end, m.start).trim().isEmpty;
      final bool nextOk = i + 1 < words.length &&
          _nameMap.containsKey(words[i + 1].group(0)!.toLowerCase()) &&
          text.substring(m.end, words[i + 1].start).trim().isEmpty;
      if (!(prevOk || nextOk)) continue;
    }
    keep.add(i);
  }
  final StringBuffer sb = StringBuffer();
  int last = 0;
  for (int i = 0; i < words.length; i++) {
    if (!keep.contains(i)) continue;
    final Match m = words[i];
    sb.write(text.substring(last, m.start));
    sb.write(_nameMap[m.group(0)!.toLowerCase()]!);
    last = m.end;
  }
  sb.write(text.substring(last));
  return sb.toString();
}

// --------------------------------------------------------------- numbers

const List<String> _digits = <String>[
  'သုည', 'တစ်', 'နှစ်', 'သုံး', 'လေး', 'ငါး', 'ခြောက်', 'ခုနစ်', 'ရှစ်', 'ကိုး',
];
const Map<int, String> _places = <int, String>{
  1: 'ဆယ်', 2: 'ရာ', 3: 'ထောင်', 4: 'သောင်း',
};
const Map<String, String> _creaky = <String, String>{
  'ဆယ်': 'ဆယ့်', 'ရာ': 'ရာ့', 'ထောင်': 'ထောင့်',
};
const String _myDigits = '၀၁၂၃၄၅၆၇၈၉';
final RegExp _waRun = RegExp('(?:[၀-၉]|ဝ(?![ါ-ှ]))+');
const String _d = '[0-9၀-၉]';
final RegExp _numRe = RegExp(
  '(?<int>$_d{1,3}(?:,$_d{3})+|$_d+)(?:\\.(?<frac>$_d+))?(?<k>[kK](?![A-Za-z]))?(?<pct>\\s?%)?(?<cur>\\s?(?:Ks|KS|ks|MMK|mmk|Kyats?|kyats?)\\b)?',
);

String _asciiDigits(String s) {
  final StringBuffer sb = StringBuffer();
  for (int i = 0; i < s.length; i++) {
    final int idx = _myDigits.indexOf(s[i]);
    sb.write(idx >= 0 ? '$idx' : s[i]);
  }
  return sb.toString();
}

String _belowLakh(int n) {
  final String s = '$n';
  final List<List<int>> parts = <List<int>>[];
  for (int i = 0; i < s.length; i++) {
    final int digit = int.parse(s[i]);
    final int place = s.length - 1 - i;
    if (digit != 0) parts.add(<int>[digit, place]);
  }
  final StringBuffer sb = StringBuffer();
  for (int j = 0; j < parts.length; j++) {
    final int digit = parts[j][0];
    final int place = parts[j][1];
    if (place == 0) {
      sb.write(_digits[digit]);
      continue;
    }
    String unit = _places[place]!;
    if (j < parts.length - 1) unit = _creaky[unit] ?? unit;
    final String lead =
        (digit == 1 && place == 1 && j == 0) ? '' : _digits[digit];
    sb.write('$lead$unit');
  }
  return sb.toString();
}

String _numberWords(int n) {
  if (n == 0) return _digits[0];
  if (n < 100000) return _belowLakh(n);
  final int lakhs = n ~/ 100000;
  final int rest = n % 100000;
  return '${_numberWords(lakhs)}သိန်း${rest != 0 ? _belowLakh(rest) : ''}';
}

String _digitByDigit(String s) =>
    s.split('').map((String c) => _digits[int.parse(c)]).join(' ');

String _say(Match m) {
  final RegExpMatch r = m as RegExpMatch;
  final String raw =
      _asciiDigits(r.namedGroup('int') ?? '').replaceAll(',', '');
  final String? frac = r.namedGroup('frac');
  String out;
  if ((raw.length > 1 && raw.startsWith('0') && frac == null) ||
      raw.length > 10) {
    out = _digitByDigit(raw);
  } else {
    int? n = int.tryParse(raw);
    if (n == null) {
      out = _digitByDigit(raw);
    } else {
      if (r.namedGroup('k') != null) n *= 1000;
      out = _numberWords(n);
      if (frac != null) {
        out += ' ဒသမ ${_digitByDigit(_asciiDigits(frac))}';
      }
    }
  }
  if (r.namedGroup('pct') != null) out += ' ရာခိုင်နှုန်း';
  if (r.namedGroup('cur') != null) out += ' ကျပ်';
  return ' $out ';
}

/// ၁၂၃ / 1,234 / 50% / 3k → Burmese spoken words.
String naraVerbalize(String text) {
  if (!RegExp(_d).hasMatch(text)) return text;
  String out = text.replaceAllMapped(_waRun, (Match m) {
    final String v = m.group(0)!;
    if (!RegExp('[၀-၉]').hasMatch(v)) return v;
    return v.replaceAll('ဝ', '၀');
  });
  out = out.replaceAllMapped(_numRe, _say);
  out = out.replaceAll(RegExp('[ \\t]{2,}'), ' ');
  out = out.replaceAll(RegExp(' (?=[!?.,။၊])'), '');
  return out.trim();
}

// ---------------------------------------------------------- english runs

final RegExp _latinRunText = RegExp("[A-Za-z][A-Za-z'\\-. ]*[A-Za-z]|[A-Za-z]");

/// Replaces Latin runs with English phonemes using [english] (misaki style).
String naraEnglishTokens(String text, String Function(String) english) {
  if (!RegExp('[A-Za-z]').hasMatch(text)) return text;
  final StringBuffer sb = StringBuffer();
  int last = 0;
  for (final Match m in _latinRunText.allMatches(text)) {
    sb.write(text.substring(last, m.start));
    sb.write(english(m.group(0)!).replaceAll('̩', '').trim());
    last = m.end;
  }
  sb.write(text.substring(last));
  return sb.toString().replaceAll(RegExp('  +'), ' ').trim();
}

// --------------------------------------------------------------- lexicon

/// The exceptions lexicon plus the mined voicing / schwa rules.
class NaraLexicon {
  NaraLexicon(this.lexicon, this.minedV, this.minedS);

  final Map<String, String> lexicon;
  final Set<String> minedV;
  final Set<String> minedS;

  static NaraLexicon parse(String lexiconTsv, String minedTsv) {
    final Map<String, String> lex = <String, String>{};
    for (final String raw in lexiconTsv.split('\n')) {
      final String line = raw.replaceAll('\r', '');
      if (line.isEmpty || line.startsWith('#')) continue;
      final List<String> parts = line.split('\t');
      if (parts.length < 2) continue;
      final String key = naraNormalize(parts[0])
          .replaceAll('ော်', '\ue001')
          .replaceAll('ေါ်', '\ue001');
      lex[key] = parts[1];
    }
    final Set<String> mineV = <String>{};
    final Set<String> mineS = <String>{};
    for (final String raw in minedTsv.split('\n')) {
      final String line = raw.replaceAll('\r', '');
      if (line.isEmpty || line.startsWith('#')) continue;
      final List<String> parts = line.split('\t');
      if (parts.length < 3) continue;
      final String key = '${parts[1]}\u0000${parts[2]}';
      if (parts[0] == 'voicing') {
        mineV.add(key);
      } else {
        mineS.add(key);
      }
    }
    return NaraLexicon(lex, mineV, mineS);
  }
}
