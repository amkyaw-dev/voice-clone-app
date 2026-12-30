import 'package:flutter/services.dart';
import 'package:flutter_test/flutter_test.dart';

void main() {
  TestWidgetsFlutterBinding.ensureInitialized();

  testWidgets('nara lexicon is bundled', (WidgetTester tester) async {
    final String lex = await rootBundle
        .loadString('assets/nara/lexicon_exceptions.tsv');
    final String mined =
        await rootBundle.loadString('assets/nara/mined_rules.tsv');
    expect(lex.length, greaterThan(1000));
    expect(mined.length, greaterThan(1000));
  });

  testWidgets('english phonemizer data is bundled offline',
      (WidgetTester tester) async {
    for (final String name in <String>[
      'gold.txt',
      'silver.txt',
      'cmu.txt',
      'tagger.bin',
      'speller.bin',
    ]) {
      final ByteData data =
          await rootBundle.load('assets/english_phonemizer/$name');
      expect(data.lengthInBytes, greaterThan(100000), reason: name);
    }
  });
}
