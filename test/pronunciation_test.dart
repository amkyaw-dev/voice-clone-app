import 'package:flutter_test/flutter_test.dart';
import 'package:myanmar_voice_studio/services/pronunciation.dart';

void main() {
  test('acronyms are spelled out unless they are spoken as words', () {
    expect(speechText('API'), 'A P I');
    expect(speechText('AST'), 'A S T');
    expect(speechText('AIDS'), 'AIDS');
    expect(speechText('A.P.I.'), 'A P I');
    expect(speechText('MP3'), 'M P 3');
    expect(speechText('ChatGPT'), 'Chat G P T');
    expect(speechText('chat gpt'), 'Chat G P T');
  });

  test('mixed Burmese and English keeps both scripts', () {
    expect(
      speechText('ChatGPT က API နဲ့ ချိတ်ထားတယ်။'),
      'Chat G P T က A P I နဲ့ ချိတ်ထားတယ်။',
    );
  });

  test('subtitle cues are read, not dropped', () {
    expect(speechText('Hello (music) world'), 'Hello music world');
    expect(speechText('သီချင်း (ဂီတ) စတင်ပါသည်။'), 'သီချင်း ဂီတ စတင်ပါသည်။');
    expect(speechText('♪ သီချင်း ♪'), 'ဂီတ သီချင်း ဂီတ');
    expect(
        speechText('(laughter) ပြီးရင် ဆက်လာမယ်'), 'ရယ်မောသံ ပြီးရင် ဆက်လာမယ်');
    expect(speechText('(ဂီတ) Hello'), 'ဂီတ Hello');
  });

  test('raw SRT blocks are flattened before speaking', () {
    const String srt = '1\n'
        '00:00:01,000 --> 00:00:03,000\n'
        'မင်္ဂလာပါ (ဂီတ)\n'
        '\n'
        '2\n'
        '00:00:04,000 --> 00:00:06,000\n'
        'ဒုတိယ စာကြောင်း\n';
    expect(speechText(srt), 'မင်္ဂလာပါ ဂီတ\nဒုတိယ စာကြောင်း');
  });

  test('segments split Burmese and English runs for separate voices', () {
    final List<SpeechSegment> segments =
        speechSegments(speechText('မြန်မာ and English'));
    expect(segments.map((SpeechSegment s) => s.lang).toList(),
        <String>['my', 'en']);
    expect(segments.first.text, 'မြန်မာ');
    expect(segments.map((SpeechSegment s) => s.text).join(' '),
        'မြန်မာ and English');
  });

  test('text that needs no fix is reported unchanged', () {
    expect(needsPronunciation('မင်္ဂလာပါ'), isFalse);
    expect(needsPronunciation('API'), isTrue);
  });
}
