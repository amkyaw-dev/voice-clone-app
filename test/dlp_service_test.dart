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
}
