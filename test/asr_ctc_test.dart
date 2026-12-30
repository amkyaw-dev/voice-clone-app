import 'package:flutter_test/flutter_test.dart';
import 'package:myanmar_voice_studio/services/asr_ctc.dart';

void main() {
  // Snippet of the OmniASR vocab: <pad>=blank, | = word separator.
  const Map<int, String> vocab = <int, String>{
    0: '<pad>',
    2: '</s>',
    3: '<unk>',
    4: 'm',
    5: 'i',
    6: 's',
    7: 't',
    8: 'e',
    9: 'r',
    10: '|',
    11: 'q',
    12: 'u',
    13: 'a',
  };

  test('collapses adjacent duplicates and drops blanks', () {
    expect(greedyCtcText(<int>[4, 4, 5, 6, 6, 7, 8, 9, 0, 0, 10, 11], vocab, 0),
        'mister q');
  });

  test('duplicate tokens separated by a blank stay distinct', () {
    // a _ a -> "aa", not "a".
    expect(greedyCtcText(<int>[13, 0, 13], vocab, 0), 'aa');
  });

  test('word separator becomes a single space', () {
    expect(greedyCtcText(<int>[4, 5, 10, 7, 8, 9, 10, 10, 7, 11], vocab, 0),
        'mi ter tq');
  });

  test('control tokens are skipped', () {
    expect(greedyCtcText(<int>[3, 4, 2, 5, 13], vocab, 0), 'mia');
  });

  test('unknown ids and empty input yield empty output', () {
    expect(greedyCtcText(<int>[4, 999, 10], vocab, 0), 'm');
    expect(greedyCtcText(<int>[], vocab, 0), '');
  });
}