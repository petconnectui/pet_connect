import 'dart:async';

import 'package:flutter/material.dart';
import 'package:flutter_riverpod/flutter_riverpod.dart';
import 'package:go_router/go_router.dart';

import '../../app/colors.dart';
import '../../app/routes.dart';
import '../../core/utils/validators.dart';
import '../../core/widgets/app_text_field.dart';
import '../../core/widgets/playful.dart';
import '../../core/widgets/primary_button.dart';
import '../../services/auth_service.dart';
import '../../services/providers.dart';

/// Forgot password: type your email, get a reset link, then a friendly
/// "check your inbox" page with a resend button (after 60 seconds).
class ForgotPasswordScreen extends ConsumerStatefulWidget {
  const ForgotPasswordScreen({super.key, this.email = ''});

  final String email;

  @override
  ConsumerState<ForgotPasswordScreen> createState() => _ForgotPasswordScreenState();
}

class _ForgotPasswordScreenState extends ConsumerState<ForgotPasswordScreen> {
  final _formKey = GlobalKey<FormState>();
  late final _email = TextEditingController(text: widget.email);
  bool _sending = false;
  bool _sent = false;
  DateTime? _sentAt;
  Timer? _timer;

  /// Must match Supabase -> Authentication -> Email -> "Email OTP Expiration".
  static const linkLife = Duration(minutes: 2);

  /// Supabase allows one reset email per 60 seconds.
  static const resendGap = Duration(seconds: 60);

  Duration get _elapsed => _sentAt == null ? Duration.zero : DateTime.now().difference(_sentAt!);
  int get _wait => (resendGap - _elapsed).inSeconds.clamp(0, 999);
  int get _linkLeft => (linkLife - _elapsed).inSeconds.clamp(0, 999);

  @override
  void dispose() {
    _timer?.cancel();
    _email.dispose();
    super.dispose();
  }

  void _startTimer() {
    _timer?.cancel();
    _timer = Timer.periodic(const Duration(seconds: 1), (t) {
      if (!mounted) return t.cancel();
      setState(() {});
      if (_linkLeft == 0 && _wait == 0) t.cancel();
    });
  }

  Future<void> _send() async {
    if (!_formKey.currentState!.validate()) return;
    final messenger = ScaffoldMessenger.of(context);
    setState(() => _sending = true);
    try {
      await ref.read(authServiceProvider).sendPasswordReset(_email.text);
      setState(() {
        _sent = true;
        _sentAt = DateTime.now();
      });
      _startTimer();
    } catch (e) {
      messenger.showSnackBar(SnackBar(content: Text(authErrorMessage(e))));
    } finally {
      if (mounted) setState(() => _sending = false);
    }
  }

  @override
  Widget build(BuildContext context) {
    return Scaffold(
      appBar: AppBar(title: const Text('Forgot password')),
      body: SafeArea(
        child: SingleChildScrollView(
          padding: const EdgeInsets.fromLTRB(24, 8, 24, 24),
          child: AnimatedSwitcher(
            duration: const Duration(milliseconds: 300),
            child: _sent ? _sentView(context) : _formView(context),
          ),
        ),
      ),
    );
  }

  Widget _bubble(IconData icon, Color fg, Color bg) => Center(
        child: SizedBox(
          width: 150,
          height: 150,
          child: Stack(
            alignment: Alignment.center,
            children: [
              Container(
                width: 130,
                height: 130,
                decoration: BoxDecoration(color: bg, shape: BoxShape.circle),
                child: Icon(icon, size: 60, color: fg),
              ),
              const Positioned(top: 0, right: 4, child: BobbingPaw(size: 30, color: AppColors.sunny)),
            ],
          ),
        ),
      );

  Widget _formView(BuildContext context) {
    return Form(
      key: _formKey,
      child: Column(
        key: const ValueKey('form'),
        crossAxisAlignment: CrossAxisAlignment.start,
        children: [
          const SizedBox(height: 12),
          _bubble(Icons.lock_reset_rounded, AppColors.accent, AppColors.accentLight),
          const SizedBox(height: 20),
          Text('No worries! 🐾', style: Theme.of(context).textTheme.headlineSmall),
          const SizedBox(height: 6),
          const Text(
            "Type the email you signed up with and we'll send you a link to set a new password.",
            style: TextStyle(color: AppColors.textMuted, height: 1.4),
          ),
          const SizedBox(height: 22),
          AppTextField(
            label: 'Email',
            hint: 'you@example.com',
            icon: Icons.mail_outline,
            controller: _email,
            keyboardType: TextInputType.emailAddress,
            textInputAction: TextInputAction.done,
            validator: Validators.email,
          ),
          const SizedBox(height: 22),
          PrimaryButton(label: 'Send reset link', loading: _sending, onPressed: _send),
          const SizedBox(height: 8),
          Center(
            child: TextButton(
              onPressed: () => context.canPop() ? context.pop() : context.go(Routes.login),
              child: const Text('Back to log in'),
            ),
          ),
        ],
      ),
    );
  }

  Widget _sentView(BuildContext context) {
    return Column(
      key: const ValueKey('sent'),
      crossAxisAlignment: CrossAxisAlignment.start,
      children: [
        const SizedBox(height: 12),
        _bubble(Icons.mark_email_read_rounded, AppColors.mint, AppColors.mintLight),
        const SizedBox(height: 20),
        Text('Check your email 📬', style: Theme.of(context).textTheme.headlineSmall),
        const SizedBox(height: 6),
        Text.rich(
          TextSpan(
            style: const TextStyle(color: AppColors.textMuted, height: 1.4),
            children: [
              const TextSpan(text: 'If an account exists for '),
              TextSpan(
                  text: _email.text.trim(),
                  style: const TextStyle(color: AppColors.text, fontWeight: FontWeight.w800)),
              const TextSpan(text: ", we've sent a password reset link to it."),
            ],
          ),
        ),
        const SizedBox(height: 14),
        _ExpiryBadge(secondsLeft: _linkLeft),
        const SizedBox(height: 18),
        Container(
          padding: const EdgeInsets.all(16),
          decoration: BoxDecoration(color: AppColors.sunnyLight, borderRadius: BorderRadius.circular(18)),
          child: const Column(
            crossAxisAlignment: CrossAxisAlignment.start,
            children: [
              _Tip(n: '1', text: 'Open the NEWEST email from PetConnect / Supabase (check Spam too).'),
              _Tip(n: '2', text: 'Click the link within 2 minutes, in this same browser.'),
              _Tip(n: '3', text: 'Choose a new password, then log in with it.'),
            ],
          ),
        ),
        const SizedBox(height: 22),
        PrimaryButton(
          label: _wait > 0 ? 'Resend in ${_wait}s' : (_linkLeft == 0 ? 'Send a new link' : 'Resend link'),
          secondary: true,
          loading: _sending,
          onPressed: _wait > 0 ? null : _send,
        ),
        const SizedBox(height: 8),
        Center(
          child: TextButton(onPressed: () => context.go(Routes.login), child: const Text('Back to log in')),
        ),
      ],
    );
  }
}

class _Tip extends StatelessWidget {
  const _Tip({required this.n, required this.text});

  final String n;
  final String text;

  @override
  Widget build(BuildContext context) => Padding(
        padding: const EdgeInsets.symmetric(vertical: 4),
        child: Row(
          crossAxisAlignment: CrossAxisAlignment.start,
          children: [
            CircleAvatar(
              radius: 11,
              backgroundColor: const Color(0xFFD99A00),
              child: Text(n, style: const TextStyle(color: Colors.white, fontSize: 12, fontWeight: FontWeight.w800)),
            ),
            const SizedBox(width: 10),
            Expanded(child: Text(text, style: const TextStyle(fontSize: 13, height: 1.35))),
          ],
        ),
      );
}

/// "Link expires in 1:45" -> "Link expired".
class _ExpiryBadge extends StatelessWidget {
  const _ExpiryBadge({required this.secondsLeft});

  final int secondsLeft;

  @override
  Widget build(BuildContext context) {
    final expired = secondsLeft <= 0;
    final mm = secondsLeft ~/ 60;
    final ss = (secondsLeft % 60).toString().padLeft(2, '0');
    final color = expired ? AppColors.danger : (secondsLeft <= 30 ? AppColors.warning : AppColors.success);
    return Container(
      padding: const EdgeInsets.symmetric(horizontal: 14, vertical: 10),
      decoration: BoxDecoration(
        color: color.withValues(alpha: 0.12),
        borderRadius: BorderRadius.circular(16),
      ),
      child: Row(
        mainAxisSize: MainAxisSize.min,
        children: [
          Icon(expired ? Icons.timer_off_rounded : Icons.timer_rounded, color: color, size: 20),
          const SizedBox(width: 8),
          Text(
            expired ? 'Link expired. Send a new one.' : 'Link expires in $mm:$ss',
            style: TextStyle(color: color, fontWeight: FontWeight.w800),
          ),
        ],
      ),
    );
  }
}
