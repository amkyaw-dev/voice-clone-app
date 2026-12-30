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

/// Accounts + Post ID allowlist served by the worker (`/api/auth/config`),
/// so the owner can change them without shipping a new app build.
class AuthConfig {
  const AuthConfig({
    this.followAccount = 'amkyaw.dev1',
    this.postAccount = 'amkyaw.dev1',
    this.postIds = const <String>[],
  });

  final String followAccount;
  final String postAccount;
  final List<String> postIds;
}

/// Worker-side Auth check: the user follows [followAccount], then pastes a
/// post link from [postAccount]; the worker extracts the Post ID and verifies
/// the post really belongs to that account.
class AuthService {
  static AuthConfig config = const AuthConfig();

  static String get followAccount => config.followAccount;
  static String get postAccount => config.postAccount;

  static String get followLink => 'https://www.tiktok.com/@$followAccount';
  static String get postProfileLink => 'https://www.tiktok.com/@$postAccount';

  static Future<AuthConfig> loadConfig() async {
    try {
      final http.Response res = await http
          .get(Uri.parse(
              '${DlpService.base}/api/auth/config?key=${DlpService.key}'))
          .timeout(const Duration(seconds: 20));
      final Map<String, dynamic> body =
          (jsonDecode(res.body) as Map).cast<String, dynamic>();
      if (body['ok'] == true) {
        config = AuthConfig(
          followAccount: '${body['followAccount'] ?? config.followAccount}',
          postAccount: '${body['postAccount'] ?? config.postAccount}',
          postIds: ((body['postIds'] as List<dynamic>?) ?? <dynamic>[])
              .map((dynamic v) => '$v')
              .toList(),
        );
      }
    } catch (_) {
      // Keep the built-in defaults when the worker is unreachable.
    }
    return config;
  }

  /// Any accepted post reference: a full /video/<id> link, a short share link
  /// (vt.tiktok.com/…), a link without scheme, or the bare Post ID. Short links
  /// are expanded by the worker.
  static bool isPostLink(String input) {
    final String raw = input.trim();
    if (raw.isEmpty) return false;
    if (postIdFromLink(raw) != null) return true;
    final String lower = raw.toLowerCase();
    return lower.contains('tiktok.com') && !lower.contains(' ');
  }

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
