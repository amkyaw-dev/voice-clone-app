import 'dart:convert';
import 'dart:io';

import 'package:flutter/services.dart';
import 'package:flutter_test/flutter_test.dart';
import 'package:myanmar_voice_studio/services/nara/nara_g2p.dart';

void main() {
  TestWidgetsFlutterBinding.ensureInitialized();

  test('Dart G2P matches the Python frontend on sample sentences', () async {
    final String lexTsv = await rootBundle
        .loadString('assets/nara/lexicon_exceptions.tsv');
    final String minedTsv =
        await rootBundle.loadString('assets/nara/mined_rules.tsv');
    final NaraLexicon lex = NaraLexicon.parse(lexTsv, minedTsv);

    final String fixture =
        File('test/fixtures/nara_ref.json').readAsStringSync();
    final List<dynamic> refs = jsonDecode(fixture) as List<dynamic>;

    for (final Map<String, dynamic> row in refs.cast<Map<String, dynamic>>()) {
      final String src = row['src'] as String;
      final String expected = row['phon'] as String;
      final String spoken = naraVerbalize(src);
      final String chars = naraPhonemize(
        naraEnglishTokens(naraPrepareNames(spoken), (String w) => w),
        lex,
      );
      expect(chars, expected, reason: 'source: $src');
    }
  });
}
