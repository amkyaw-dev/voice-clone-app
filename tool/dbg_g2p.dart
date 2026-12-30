import 'dart:io';
import 'package:myanmar_voice_studio/services/nara/nara_g2p.dart';

void main() {
  final lex = NaraLexicon.parse(
    File('assets/nara/lexicon_exceptions.tsv').readAsStringSync(),
    File('assets/nara/mined_rules.tsv').readAsStringSync(),
  );
  const t = 'နေကောင်းရဲ့လား';
  print('split:');
  for (final s in splitSyllables(t)) {
    print('  [$s] -> ${naraParseSyllable(s)}');
  }
  print('g2p: ${naraG2p(t, lex)}');
  print('phonemize: ${naraPhonemize(naraEnglishTokens(t, (w)=>w), lex)}');
}
