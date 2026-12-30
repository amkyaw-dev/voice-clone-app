import 'package:flutter/material.dart';
import 'package:flutter_test/flutter_test.dart';
import 'package:myanmar_voice_studio/pages/auth_page.dart';
import 'package:myanmar_voice_studio/services/auth_service.dart';
import 'package:myanmar_voice_studio/services/dlp_service.dart';
import 'package:myanmar_voice_studio/state.dart';
import 'package:myanmar_voice_studio/theme.dart';

AuthResult _ok(String postId) => AuthResult(
      postId: postId,
      author: '@amkyaw.dev',
      title: 'Post',
      cover: '',
      token: 'token',
      followAccount: 'amkyaw.dev1',
      followExists: true,
    );

void main() {
  test('post id is pulled out of a pasted TikTok link', () {
    expect(
      AuthService.postIdFromLink(
          'https://www.tiktok.com/@amkyaw.dev/video/7312345678901234567'),
      '7312345678901234567',
    );
    expect(
        AuthService.postIdFromLink('https://www.tiktok.com/t/ZTabc/'), isNull);
    expect(AuthService.postIdFromLink('7312345678901234567'),
        '7312345678901234567');
    expect(AuthService.postIdFromLink('hello'), isNull);
  });

  test('short share links are accepted for the worker to expand', () {
    const String shortLink = 'https://vt.tiktok.com/ZStkr6v3h/';
    expect(AuthService.postIdFromLink(shortLink), isNull);
    expect(AuthService.isPostLink(shortLink), isTrue);
    expect(AuthService.isPostLink('vt.tiktok.com/ZStkr6v3h/'), isTrue);
    expect(AuthService.isPostLink('hello'), isFalse);
    expect(AuthService.isPostLink('7312345678901234567'), isTrue);
  });

  test('transport failures become a readable retry message', () {
    expect(
      workerErrorMessage('ClientException with SocketException: Software '
          'caused connection abort (OS Error: Software caused connection '
          'abort, errno = 103)'),
      contains('အင်တာနက်'),
    );
    expect(workerErrorMessage('TimeoutException after 0:00:45'),
        contains('အင်တာနက်'));
    expect(workerErrorMessage('something odd'), contains('ဆာဗာ'));
  });

  testWidgets('auth page verifies the post then shows Thank You and Login',
      (tester) async {
    tester.view.physicalSize = const Size(900, 1800);
    tester.view.devicePixelRatio = 1;
    addTearDown(tester.view.reset);
    final StudioState state = StudioState();
    String? asked;
    await tester.pumpWidget(MaterialApp(
      theme: studioTheme(),
      home: AuthPage(
        state: state,
        verify: (String link) async {
          asked = link;
          return _ok('7312345678901234567');
        },
      ),
    ));
    await tester.pump(const Duration(milliseconds: 200));

    expect(find.text('Auth'), findsOneWidget);
    expect(find.text('Follow @amkyaw.dev1 on TikTok'), findsOneWidget);
    expect(find.text('Thank You!'), findsNothing);

    expect(find.text('Follow'), findsOneWidget);
    expect(find.textContaining('Copy link'), findsNothing);
    expect(find.textContaining('Copy profile'), findsNothing);

    await tester.tap(find.text('Continue'));
    await tester.pump(const Duration(milliseconds: 100));
    expect(asked, isNull,
        reason: 'Continue stays disabled until a link is pasted');

    await tester.enterText(
      find.byType(TextField),
      'https://www.tiktok.com/@amkyaw.dev/video/7312345678901234567',
    );
    await tester.pump(const Duration(milliseconds: 100));
    expect(find.text('Post ID: 7312345678901234567'), findsOneWidget);

    await tester.tap(find.text('Continue'));
    await tester.pump(const Duration(milliseconds: 300));
    await tester.pump(const Duration(milliseconds: 1400));

    expect(asked, contains('7312345678901234567'));
    expect(find.text('Thank You!'), findsOneWidget);
    expect(find.text('Login'), findsOneWidget);
    expect(find.textContaining('Post ID 7312345678901234567'), findsOneWidget);
    expect(state.authed, isFalse);

    await tester.tap(find.text('Login'));
    await tester.pump(const Duration(milliseconds: 200));
    expect(state.authed, isTrue);
  });
}
