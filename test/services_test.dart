import 'package:flutter_test/flutter_test.dart';
import 'package:myanmar_voice_studio/services/downloader.dart';
import 'package:myanmar_voice_studio/services/subtitles.dart';

void main() {
  test('cuesToSrt writes numbered srt blocks', () {
    final String srt = cuesToSrt(const <CaptionCue>[
      CaptionCue(
        start: Duration(milliseconds: 1500),
        end: Duration(milliseconds: 3000),
        text: 'မင်္ဂလာပါ',
      ),
      CaptionCue(
        start: Duration(seconds: 3, milliseconds: 500),
        end: Duration(seconds: 4),
        text: '  ',
      ),
      CaptionCue(
        start: Duration(seconds: 5),
        end: Duration(seconds: 6),
        text: 'hello',
      ),
    ]);

    expect(srt, contains('1\n00:00:01,500 --> 00:00:03,000\nမင်္ဂလာပါ'));
    expect(srt, contains('2\n00:00:05,000 --> 00:00:06,000\nhello'));
    expect(srt, isNot(contains('3\n')));
  });

  test('vttToSrt converts WebVTT cues and strips markup', () {
    const String vtt = 'WEBVTT\n\n'
        '00:00:01.000 --> 00:00:02.500\n'
        '<c>Hello</c> world\n\n'
        '00:00:03.250 --> 00:00:04.000 align:start\n'
        'Second line\n';
    final String srt = vttToSrt(vtt);
    expect(srt, contains('1\n00:00:01,000 --> 00:00:02,500\nHello world'));
    expect(srt, contains('2\n00:00:03,250 --> 00:00:04,000\nSecond line'));
  });

  test('downloader is enabled on native builds', () {
    expect(Downloader.isSupported, isTrue);
  });
}
