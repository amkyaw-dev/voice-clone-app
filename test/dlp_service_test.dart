import 'package:flutter_test/flutter_test.dart';
import 'package:myanmar_voice_studio/services/dlp_service.dart';

void main() {
  test('parses a bot inbox job', () {
    final DlpJob job = DlpJob.fromJson(<String, dynamic>{
      'id': 'tiktok-6718335390845095173',
      'platform': 'tiktok',
      'url': 'https://www.tiktok.com/@scout2015/video/6718335390845095173',
      'title': 'Scramble up ur name',
      'author': 'Scout',
      'cover': 'https://example.com/cover.jpg',
      'mediaUrl': 'https://dlp.burme.workers.dev/api/download?url=x',
      'size': 1928600,
      'createdAt': 1767000000000,
    });
    expect(job.id, 'tiktok-6718335390845095173');
    expect(job.platform, 'tiktok');
    expect(job.title, 'Scramble up ur name');
    expect(job.size, 1928600);
    expect(
        job.fileName, 'ANT_Bot_1767000000000_tiktok-6718335390845095173.mp4');
  });

  test('missing fields fall back to safe defaults', () {
    final DlpJob job = DlpJob.fromJson(<String, dynamic>{'id': 'x/y'});
    expect(job.platform, 'tiktok');
    expect(job.title, 'Untitled');
    expect(job.fileName, contains('ANT_Bot_'));
    expect(job.fileName.endsWith('.mp4'), isTrue);
    expect(job.fileName.contains('/'), isFalse);
  });

  test('download url targets the worker download endpoint with the api key',
      () {
    final String url = DlpService.downloadUrl('https://vm.tiktok.com/abc/');
    expect(url, startsWith('${DlpService.base}/api/download?url='));
    expect(url, contains('vm.tiktok.com%2Fabc%2F'));
    expect(url, contains('key=${DlpService.key}'));
    expect(DlpService.botLink, 'https://t.me/AmkyawDev_Bot');
  });

  test('download url carries the quality / audio choice', () {
    final String url = DlpService.downloadUrl(
      'https://youtu.be/dQw4w9WgXcQ',
      quality: '720',
      audio: true,
    );
    expect(url, contains('&q=720'));
    expect(url, contains('&audio=1'));
  });

  test('parses resolved media info', () {
    final DlpMediaInfo info = DlpMediaInfo.fromJson(<String, dynamic>{
      'platform': 'youtube',
      'id': 'dQw4w9WgXcQ',
      'title': 'Video title',
      'author': 'Channel',
      'cover': 'https://i.ytimg.com/vi/dQw4w9WgXcQ/hq.jpg',
      'duration': 213,
      'media': <dynamic>[
        <String, dynamic>{'label': '720p'},
      ],
    });
    expect(info.platform, 'youtube');
    expect(info.title, 'Video title');
    expect(info.duration, 213);
    expect(info.hasMedia, isTrue);
  });

  test('reads the video id out of every YouTube link shape', () {
    expect(DlpService.youtubeId('https://www.youtube.com/watch?v=dQw4w9WgXcQ'),
        'dQw4w9WgXcQ');
    expect(DlpService.youtubeId('https://youtu.be/dQw4w9WgXcQ?t=12'),
        'dQw4w9WgXcQ');
    expect(DlpService.youtubeId('https://www.youtube.com/shorts/dQw4w9WgXcQ'),
        'dQw4w9WgXcQ');
    expect(DlpService.youtubeId('https://vm.tiktok.com/abc/'), isNull);
  });

  test('non-YouTube links never ask YouTube for a stream', () async {
    expect(await DlpService.youtubeUrl('https://vm.tiktok.com/abc/'), isNull);
  });
}
