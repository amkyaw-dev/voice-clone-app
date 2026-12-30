import 'package:flutter/material.dart';
import 'package:flutter/services.dart';
import 'package:url_launcher/url_launcher.dart';

import '../services/auth_service.dart';
import '../services/dlp_service.dart';
import '../state.dart';
import '../theme.dart';
import '../widgets/ant_background.dart';
import '../widgets/animated_bottom_nav.dart';
import '../widgets/ant_mark.dart';

/// TikTok verification gate: follow @amkyaw.dev1, paste a post link from
/// @amkyaw.dev, then the worker checks the Post ID and the post's author.
class AuthPage extends StatefulWidget {
  const AuthPage({super.key, required this.state, this.verify});

  final StudioState state;

  /// Test hook; `null` calls the worker.
  final Future<AuthResult> Function(String postLink)? verify;

  @override
  State<AuthPage> createState() => _AuthPageState();
}

class _AuthPageState extends State<AuthPage> with SingleTickerProviderStateMixin {
  final TextEditingController _link = TextEditingController();
  late final AnimationController _thanks = AnimationController(
    vsync: this,
    duration: const Duration(milliseconds: 1200),
  );

  bool _followed = false;
  bool _checking = false;
  String? _error;
  AuthResult? _result;

  @override
  void initState() {
    super.initState();
    AuthService.loadConfig().then((_) {
      if (mounted) setState(() {});
    });
  }

  @override
  void dispose() {
    _link.dispose();
    _thanks.dispose();
    super.dispose();
  }

  Future<void> _copy(String text, String label) async {
    final ScaffoldMessengerState messenger = ScaffoldMessenger.of(context);
    await Clipboard.setData(ClipboardData(text: text));
    messenger.showSnackBar(SnackBar(content: Text('$label copied')));
  }

  /// Opens the profile in the TikTok app (falls back to copying the link).
  Future<void> _openTikTok(String link) async {
    final ScaffoldMessengerState messenger = ScaffoldMessenger.of(context);
    bool opened = false;
    try {
      opened = await launchUrl(Uri.parse(link), mode: LaunchMode.externalApplication);
    } catch (_) {
      opened = false;
    }
    if (opened) return;
    await Clipboard.setData(ClipboardData(text: link));
    messenger.showSnackBar(
      const SnackBar(content: Text('TikTok မဖွင့်နိုင်ပါ — link ကို copy လုပ်ပြီးပါပြီ')),
    );
  }

  Future<void> _paste() async {
    final ClipboardData? data = await Clipboard.getData(Clipboard.kTextPlain);
    final String text = (data?.text ?? '').trim();
    if (text.isEmpty) return;
    setState(() {
      _link.text = text;
      _error = null;
    });
  }

  Future<void> _continue() async {
    if (_checking) return;
    setState(() {
      _checking = true;
      _error = null;
    });
    try {
      final AuthResult result =
          await (widget.verify ?? AuthService.verify)(_link.text);
      if (!mounted) return;
      setState(() => _result = result);
      _thanks.forward(from: 0);
    } catch (error) {
      if (mounted) setState(() => _error = '$error');
    } finally {
      if (mounted) setState(() => _checking = false);
    }
  }

  @override
  Widget build(BuildContext context) {
    return Scaffold(
      body: Stack(
        children: [
          const Positioned.fill(child: IgnorePointer(child: AntBackground(count: 5))),
          Center(
            child: SizedBox(
              width: 430,
              child: SingleChildScrollView(
                padding: const EdgeInsets.all(24),
                child: AnimatedSwitcher(
                  duration: const Duration(milliseconds: 420),
                  switchInCurve: Curves.easeOutCubic,
                  child: _result == null ? _buildForm() : _buildThanks(),
                ),
              ),
            ),
          ),
        ],
      ),
    );
  }

  Widget _buildForm() {
    final String? postId = AuthService.postIdFromLink(_link.text);
    final bool canContinue = _followed && postId != null && !_checking;
    return Column(
      key: const ValueKey<String>('auth-form'),
      crossAxisAlignment: CrossAxisAlignment.stretch,
      children: [
        const SizedBox(height: 32),
        Center(
          child: Container(
            width: 84,
            height: 84,
            padding: const EdgeInsets.all(18),
            decoration: BoxDecoration(
              shape: BoxShape.circle,
              color: const Color(0xFF101114),
              border: Border.all(color: AnimatedBottomNav.accent, width: 2.5),
              boxShadow: <BoxShadow>[
                BoxShadow(
                  color: AnimatedBottomNav.accent.withOpacity(0.25),
                  blurRadius: 24,
                  spreadRadius: 1,
                ),
              ],
            ),
            child: const AntMark(color: Colors.white, size: 46),
          ),
        ),
        const SizedBox(height: 18),
        Text(
          'Auth',
          textAlign: TextAlign.center,
          style: TextStyle(fontSize: 30, fontWeight: FontWeight.w700, color: C.text),
        ),
        const SizedBox(height: 8),
        Text(
          'နှစ်ဆင့်ပြီးရင် Continue နှိပ်ပါ — worker က တကယ်စစ်ပြီး အတည်ပြုပေးမယ်။',
          textAlign: TextAlign.center,
          style: TextStyle(fontSize: 13, color: C.muted, height: 1.5),
        ),
        const SizedBox(height: 26),
        _StepCard(
          index: 1,
          title: 'Follow @${AuthService.followAccount} on TikTok (ACC)',
          hint: 'TikTok မှာ @${AuthService.followAccount} ကို follow လုပ်ပါ။',
          child: Column(
            crossAxisAlignment: CrossAxisAlignment.start,
            children: [
              PillButton(
                label: 'Open TikTok & follow @${AuthService.followAccount}',
                icon: Icons.open_in_new_rounded,
                height: 46,
                onTap: () => _openTikTok(AuthService.followLink),
              ),
              const SizedBox(height: 8),
              _OutlineButton(
                icon: Icons.copy_rounded,
                label: 'Link copy လုပ်မယ်',
                onTap: () => _copy(AuthService.followLink, 'Profile link'),
              ),
              const SizedBox(height: 10),
              _ToggleRow(
                label: 'Follow လုပ်ပြီးပါပြီ',
                value: _followed,
                onChanged: (bool v) => setState(() => _followed = v),
              ),
            ],
          ),
        ),
        const SizedBox(height: 14),
        _StepCard(
          index: 2,
          title: 'Paste a post link from @${AuthService.postAccount} (Admin ACC)',
          hint: '@${AuthService.postAccount} ရဲ့ post ကို Copy ယူပြီး ဒီအောက်မှာ ထည့်ပါ။',
          child: Column(
            crossAxisAlignment: CrossAxisAlignment.start,
            children: [
              Row(
                children: [
                  Expanded(
                    child: _OutlineButton(
                      icon: Icons.open_in_new_rounded,
                      label: 'Open @${AuthService.postAccount}',
                      onTap: () => _openTikTok(AuthService.postProfileLink),
                    ),
                  ),
                  const SizedBox(width: 10),
                  Expanded(
                    child: _OutlineButton(
                      icon: Icons.copy_rounded,
                      label: 'Link copy',
                      onTap: () => _copy(AuthService.postProfileLink, 'Post link'),
                    ),
                  ),
                ],
              ),
              const SizedBox(height: 10),
              Container(
                padding: const EdgeInsets.symmetric(horizontal: 12),
                decoration: BoxDecoration(
                  color: C.cardHigh,
                  borderRadius: BorderRadius.circular(16),
                  border: Border.all(color: C.stroke),
                ),
                child: Row(
                  children: [
                    Icon(Icons.link_rounded, color: C.muted, size: 20),
                    const SizedBox(width: 8),
                    Expanded(
                      child: TextField(
                        controller: _link,
                        onChanged: (_) => setState(() => _error = null),
                        keyboardType: TextInputType.url,
                        style: const TextStyle(fontSize: 13.5),
                        decoration: InputDecoration(
                          hintText: 'https://www.tiktok.com/@${AuthService.postAccount}/video/…',
                          hintStyle: TextStyle(fontSize: 12.5, color: C.muted),
                          filled: false,
                          border: InputBorder.none,
                          contentPadding: const EdgeInsets.symmetric(vertical: 14),
                        ),
                      ),
                    ),
                    IconButton(
                      icon: Icon(Icons.content_paste_rounded, size: 18, color: C.muted),
                      tooltip: 'Paste',
                      onPressed: _paste,
                    ),
                  ],
                ),
              ),
              const SizedBox(height: 10),
              Row(
                children: [
                  Icon(
                    postId == null ? Icons.tag_rounded : Icons.check_circle_rounded,
                    size: 16,
                    color: postId == null ? C.muted : AnimatedBottomNav.accent,
                  ),
                  const SizedBox(width: 6),
                  Expanded(
                    child: Text(
                      postId == null ? 'Post ID: မရှိသေးပါ' : 'Post ID: $postId',
                      maxLines: 1,
                      overflow: TextOverflow.ellipsis,
                      style: TextStyle(
                        fontSize: 12,
                        color: postId == null ? C.muted : AnimatedBottomNav.accent,
                        fontWeight: FontWeight.w600,
                      ),
                    ),
                  ),
                ],
              ),
            ],
          ),
        ),
        if (_error != null) ...<Widget>[
          const SizedBox(height: 12),
          Row(
            children: [
              const Icon(Icons.error_outline_rounded, size: 16, color: Color(0xFFFF6B6B)),
              const SizedBox(width: 6),
              Expanded(
                child: Text(
                  _error!,
                  style: const TextStyle(fontSize: 12.5, color: Color(0xFFFF6B6B)),
                ),
              ),
            ],
          ),
        ],
        const SizedBox(height: 22),
        PillButton(
          label: 'Continue',
          busy: _checking,
          onTap: canContinue ? _continue : null,
        ),
        const SizedBox(height: 12),
        Text(
          'Worker: ${DlpService.base.replaceFirst('https://', '')}',
          textAlign: TextAlign.center,
          style: TextStyle(fontSize: 11, color: C.muted),
        ),
      ],
    );
  }

  Widget _buildThanks() {
    final AuthResult result = _result!;
    final Animation<double> pop = CurvedAnimation(
      parent: _thanks,
      curve: const Interval(0, 0.6, curve: Curves.easeOutBack),
    );
    final Animation<double> fade = CurvedAnimation(
      parent: _thanks,
      curve: const Interval(0.15, 0.75, curve: Curves.easeOut),
    );
    final Animation<double> slide = CurvedAnimation(
      parent: _thanks,
      curve: const Interval(0.55, 1, curve: Curves.easeOutCubic),
    );
    return Column(
      key: const ValueKey<String>('auth-thanks'),
      crossAxisAlignment: CrossAxisAlignment.stretch,
      children: [
        const SizedBox(height: 60),
        Center(
          child: ScaleTransition(
            scale: pop,
            child: Container(
              width: 96,
              height: 96,
              alignment: Alignment.center,
              decoration: BoxDecoration(
                shape: BoxShape.circle,
                color: const Color(0xFF101114),
                border: Border.all(color: AnimatedBottomNav.accent, width: 2.5),
                boxShadow: <BoxShadow>[
                  BoxShadow(
                    color: AnimatedBottomNav.accent.withOpacity(0.35),
                    blurRadius: 30,
                    spreadRadius: 2,
                  ),
                ],
              ),
              child: const AntMark(color: Colors.white, size: 52),
            ),
          ),
        ),
        const SizedBox(height: 26),
        FadeTransition(
          opacity: fade,
          child: SlideTransition(
            position: Tween<Offset>(begin: const Offset(0, 0.35), end: Offset.zero)
                .animate(fade),
            child: ShaderMask(
              shaderCallback: (Rect bounds) => const LinearGradient(
                colors: <Color>[Color(0xFFB4FF39), Color(0xFF4EE6A1), Color(0xFF0A84FF)],
              ).createShader(bounds),
              blendMode: BlendMode.srcIn,
              child: const Text(
                'Thank You!',
                textAlign: TextAlign.center,
                style: TextStyle(
                  fontSize: 40,
                  fontWeight: FontWeight.w800,
                  letterSpacing: -0.5,
                ),
              ),
            ),
          ),
        ),
        const SizedBox(height: 10),
        FadeTransition(
          opacity: fade,
          child: Column(
            children: [
              Text(
                'Verify အောင်မြင်ပါတယ် 🎉',
                textAlign: TextAlign.center,
                style: TextStyle(fontSize: 15, fontWeight: FontWeight.w600, color: C.text),
              ),
              const SizedBox(height: 6),
              Text(
                'Follow @${result.followAccount} • Post ID ${result.postId}',
                textAlign: TextAlign.center,
                style: TextStyle(fontSize: 12.5, color: C.muted),
              ),
            ],
          ),
        ),
        const SizedBox(height: 34),
        FadeTransition(
          opacity: slide,
          child: SlideTransition(
            position: Tween<Offset>(begin: const Offset(0, 0.6), end: Offset.zero)
                .animate(slide),
            child: PillButton(
              label: 'Login',
              icon: Icons.login_rounded,
              onTap: () => widget.state.completeAuth(result.token),
            ),
          ),
        ),
        const SizedBox(height: 12),
        FadeTransition(
          opacity: slide,
          child: Text(
            'Login နှိပ်ပြီး ANT Studio App ကို စတင်ပါ။',
            textAlign: TextAlign.center,
            style: TextStyle(fontSize: 11.5, color: C.muted),
          ),
        ),
      ],
    );
  }
}

class _StepCard extends StatelessWidget {
  const _StepCard({
    required this.index,
    required this.title,
    required this.hint,
    required this.child,
  });

  final int index;
  final String title;
  final String hint;
  final Widget child;

  @override
  Widget build(BuildContext context) {
    return StudioCard(
      padding: const EdgeInsets.all(16),
      radius: 22,
      child: Column(
        crossAxisAlignment: CrossAxisAlignment.start,
        children: [
          Row(
            crossAxisAlignment: CrossAxisAlignment.start,
            children: [
              Container(
                width: 26,
                height: 26,
                alignment: Alignment.center,
                decoration: const BoxDecoration(
                  shape: BoxShape.circle,
                  color: AnimatedBottomNav.accent,
                ),
                child: Text(
                  '$index',
                  style: const TextStyle(
                    fontSize: 14,
                    fontWeight: FontWeight.w800,
                    color: Color(0xFF101114),
                  ),
                ),
              ),
              const SizedBox(width: 10),
              Expanded(
                child: Column(
                  crossAxisAlignment: CrossAxisAlignment.start,
                  children: [
                    Text(
                      title,
                      style: TextStyle(
                        fontSize: 14.5,
                        fontWeight: FontWeight.w700,
                        color: C.text,
                        height: 1.3,
                      ),
                    ),
                    const SizedBox(height: 3),
                    Text(
                      hint,
                      style: TextStyle(fontSize: 11.5, color: C.muted, height: 1.4),
                    ),
                  ],
                ),
              ),
            ],
          ),
          const SizedBox(height: 14),
          child,
        ],
      ),
    );
  }
}

class _OutlineButton extends StatelessWidget {
  const _OutlineButton({required this.icon, required this.label, required this.onTap});

  final IconData icon;
  final String label;
  final VoidCallback onTap;

  @override
  Widget build(BuildContext context) {
    return GestureDetector(
      onTap: onTap,
      child: Container(
        height: 42,
        alignment: Alignment.center,
        decoration: BoxDecoration(
          color: C.cardHigh,
          borderRadius: BorderRadius.circular(999),
          border: Border.all(color: C.stroke),
        ),
        child: Row(
          mainAxisAlignment: MainAxisAlignment.center,
          children: [
            Icon(icon, size: 15, color: C.text),
            const SizedBox(width: 6),
            Flexible(
              child: Text(
                label,
                overflow: TextOverflow.ellipsis,
                style: TextStyle(fontSize: 12, fontWeight: FontWeight.w600, color: C.text),
              ),
            ),
          ],
        ),
      ),
    );
  }
}

class _ToggleRow extends StatelessWidget {
  const _ToggleRow({required this.label, required this.value, required this.onChanged});

  final String label;
  final bool value;
  final ValueChanged<bool> onChanged;

  @override
  Widget build(BuildContext context) {
    return GestureDetector(
      behavior: HitTestBehavior.opaque,
      onTap: () => onChanged(!value),
      child: Row(
        children: [
          AnimatedContainer(
            duration: const Duration(milliseconds: 200),
            width: 22,
            height: 22,
            decoration: BoxDecoration(
              shape: BoxShape.circle,
              color: value ? AnimatedBottomNav.accent : Colors.transparent,
              border: Border.all(
                color: value ? AnimatedBottomNav.accent : C.stroke,
                width: 1.5,
              ),
            ),
            child: value
                ? const Icon(Icons.check_rounded, size: 15, color: Color(0xFF101114))
                : null,
          ),
          const SizedBox(width: 10),
          Text(
            label,
            style: TextStyle(
              fontSize: 13,
              fontWeight: FontWeight.w600,
              color: value ? C.text : C.muted,
            ),
          ),
        ],
      ),
    );
  }
}
