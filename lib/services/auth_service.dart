import 'dart:convert';

import 'package:http/http.dart' as http;

import 'dlp_service.dart';

class AuthResult {
  const AuthResult({
    required this.postId,
    required this.author,
    required this.title,
    required this.cover,
    required this.token,
    required this.followAccount,
    required this.followExists,
  });

  final String postId;
  final String author;
  final String title;
  final String cover;
  final String token;
  final String followAccount;
  final bool followExists;
}

/// Worker-side Auth check: the user follows [followAccount], then pastes a
/// post link from [postAccount]; the worker extracts the Post ID and verifies
/// the post really belongs to that account.
class AuthService {
  static const String followAccount = 'amkyaw.dev1';
  static const String postAccount = 'amkyaw.dev';

  static String get followLink => 'https://www.tiktok.com/@$followAccount';
  static String get postProfileLink => 'https://www.tiktok.com/@$postAccount';

  /// Pulls the numeric TikTok Post ID out of a pasted link (or the id itself).
  static String? postIdFromLink(String input) {
    final String raw = input.trim();
    if (RegExp(r'^\d{6,}$').hasMatch(raw)) return raw;
    final RegExpMatch? match =
        RegExp(r'/(?:video|photo)/(\d{6,})').firstMatch(raw) ??
            RegExp(r'[?&]item_id=(\d{6,})').firstMatch(raw);
    return match?.group(1);
  }

  static Future<AuthResult> verify(String postInput) async {
    final Uri uri = Uri.parse(
      '${DlpService.base}/api/auth/verify?key=${DlpService.key}'
      '&post=${Uri.encodeQueryComponent(postInput.trim())}',
    );
    final http.Response res =
        await http.get(uri).timeout(const Duration(seconds: 60));
    Map<String, dynamic> body;
    try {
      body = (jsonDecode(res.body) as Map).cast<String, dynamic>();
    } catch (_) {
      throw DlpException('Auth service ${res.statusCode}');
    }
    if (body['ok'] != true) {
      throw DlpException('${body['error'] ?? 'Verify မအောင်မြင်ပါ။'}');
    }
    return AuthResult(
      postId: '${body['postId'] ?? ''}',
      author: '${body['author'] ?? ''}',
      title: '${body['title'] ?? ''}',
      cover: '${body['cover'] ?? ''}',
      token: '${body['token'] ?? ''}',
      followAccount: '${body['followAccount'] ?? followAccount}',
      followExists: body['followExists'] == true,
    );
  }
}
