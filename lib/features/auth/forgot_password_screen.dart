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
  int _wait = 0; // seconds until "Resend" is allowed
  Timer? _timer;

  @override
  void dispose() {
    _timer?.cancel();
    _email.dispose();
    super.dispose();
  }

  void _startCooldown() {
    _timer?.cancel();
    setState(() => _wait = 60);
    _timer = Timer.periodic(const Duration(seconds: 1), (t) {
      if (!mounted) return t.cancel();
      setState(() => _wait--);
      if (_wait <= 0) t.cancel();
    });
  }

  Future<void> _send() async {
    if (!_formKey.currentState!.validate()) return;
    final messenger = ScaffoldMessenger.of(context);
    setState(() => _sending = true);
    try {
      await ref.read(authServiceProvider).sendPasswordReset(_email.text);
      setState(() => _sent = true);
      _startCooldown();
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
              const TextSpan(text: 'We sent a reset link to '),
              TextSpan(
                  text: _email.text.trim(),
                  style: const TextStyle(color: AppColors.text, fontWeight: FontWeight.w800)),
              const TextSpan(text: '.'),
            ],
          ),
        ),
        const SizedBox(height: 18),
        Container(
          padding: const EdgeInsets.all(16),
          decoration: BoxDecoration(color: AppColors.sunnyLight, borderRadius: BorderRadius.circular(18)),
          child: const Column(
            crossAxisAlignment: CrossAxisAlignment.start,
            children: [
              _Tip(n: '1', text: 'Open the NEWEST email from PetConnect / Supabase (check Spam too).'),
              _Tip(n: '2', text: 'Open the link in this same browser, where the app is open.'),
              _Tip(n: '3', text: 'Choose your new password. You will be logged in right away.'),
            ],
          ),
        ),
        const SizedBox(height: 22),
        PrimaryButton(
          label: _wait > 0 ? 'Resend in ${_wait}s' : 'Resend link',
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
