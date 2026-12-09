import 'package:flutter/material.dart';
import 'package:flutter_riverpod/flutter_riverpod.dart';
import 'package:go_router/go_router.dart';

import '../../app/colors.dart';
import '../../app/router.dart';
import '../../app/routes.dart';
import '../../core/utils/validators.dart';
import '../../core/widgets/app_logo.dart';
import '../../core/widgets/app_text_field.dart';
import '../../core/widgets/playful.dart';
import '../../core/widgets/primary_button.dart';
import '../../services/auth_service.dart';
import '../../services/providers.dart';
import '../../services/recovery_link.dart';

/// "Set a new password", opened from the reset email link.
///
/// Security:
/// - The link's one-time token is checked by Supabase on its server. It works
///   once and expires after 2 minutes (Supabase -> Auth -> Email OTP expiration).
/// - The form only appears for a real, accepted reset link. Typing
///   /reset-password by hand, or opening an expired/used link, shows an error.
/// - After saving, the user is logged out on every device and must log in
///   with the new password.
class ResetPasswordScreen extends ConsumerStatefulWidget {
  const ResetPasswordScreen({super.key});

  @override
  ConsumerState<ResetPasswordScreen> createState() => _ResetPasswordScreenState();
}

class _ResetPasswordScreenState extends ConsumerState<ResetPasswordScreen> {
  final _formKey = GlobalKey<FormState>();
  final _password = TextEditingController();
  final _confirm = TextEditingController();
  bool _saving = false;
  bool _show = false;

  @override
  void dispose() {
    _password.dispose();
    _confirm.dispose();
    super.dispose();
  }

  Future<void> _save() async {
    if (!_formKey.currentState!.validate()) return;
    final messenger = ScaffoldMessenger.of(context);
    final auth = ref.read(authServiceProvider);
    setState(() => _saving = true);
    try {
      await auth.updatePassword(_password.text);
      // Close the reset session everywhere; log in again with the new password.
      RecoveryLink.clear();
      ref.read(routerNotifierProvider).finishRecovery();
      await auth.signOutEverywhere();
      messenger.showSnackBar(const SnackBar(
        content: Text('Password changed 🎉 Log in with your email and new password.'),
      ));
      if (mounted) context.go(Routes.login);
    } catch (e) {
      messenger.showSnackBar(SnackBar(content: Text(authErrorMessage(e))));
    } finally {
      if (mounted) setState(() => _saving = false);
    }
  }

  @override
  Widget build(BuildContext context) {
    // 1) Supabase already said no (expired, used, or changed link).
    if (RecoveryLink.errorCode != null) {
      return _LinkProblem(expired: RecoveryLink.expired);
    }

    // 2) Not opened from a reset link at all.
    final fromLink = RecoveryLink.hasCode || ref.watch(routerNotifierProvider).recovering;
    if (!fromLink) return const _LinkProblem(expired: false, noLink: true);

    // 3) Supabase is checking the one-time code.
    final user = ref.watch(appUserProvider);
    if (!user.hasValue && !user.hasError) {
      return const Scaffold(body: Center(child: CircularProgressIndicator()));
    }

    // 4) Code not accepted: expired, already used, or opened in a different browser.
    if (user.valueOrNull == null) return const _LinkProblem(expired: true);

    final email = ref.watch(authServiceProvider).currentUser?.email ?? '';
    final pw = _password.text;
    final checks = [
      (pw.length >= 8, 'At least 8 characters'),
      (RegExp(r'[A-Za-z]').hasMatch(pw), 'Has a letter'),
      (RegExp(r'\d').hasMatch(pw), 'Has a number'),
      (pw.isNotEmpty && pw == _confirm.text, 'Both passwords match'),
    ];

    return Scaffold(
      appBar: AppBar(
        automaticallyImplyLeading: false,
        title: const AppLogo(size: 30, showName: true, nameSize: 17),
      ),
      body: SafeArea(
        child: SingleChildScrollView(
          padding: const EdgeInsets.fromLTRB(24, 8, 24, 24),
          child: Form(
            key: _formKey,
            onChanged: () => setState(() {}),
            child: Column(
              crossAxisAlignment: CrossAxisAlignment.start,
              children: [
                Text('Set a new password 🔑', style: Theme.of(context).textTheme.headlineSmall),
                const SizedBox(height: 4),
                Row(
                  children: [
                    const Icon(Icons.verified_user_rounded, size: 18, color: AppColors.success),
                    const SizedBox(width: 6),
                    Expanded(
                      child: Text(
                        email.isEmpty ? 'Reset link verified' : 'Reset link verified for $email',
                        style: const TextStyle(color: AppColors.success, fontWeight: FontWeight.w700),
                      ),
                    ),
                  ],
                ),
                const SizedBox(height: 24),
                AppTextField(
                  label: 'New password',
                  hint: '8+ characters, letters and a number',
                  icon: Icons.lock_outline,
                  controller: _password,
                  obscure: !_show,
                  validator: Validators.newPassword,
                ),
                const SizedBox(height: 14),
                AppTextField(
                  label: 'Confirm new password',
                  hint: 'Type it again',
                  icon: Icons.lock_outline,
                  controller: _confirm,
                  obscure: !_show,
                  textInputAction: TextInputAction.done,
                  validator: (v) => v != _password.text ? 'Passwords do not match' : null,
                ),
                CheckboxListTile(
                  contentPadding: EdgeInsets.zero,
                  dense: true,
                  controlAffinity: ListTileControlAffinity.leading,
                  value: _show,
                  onChanged: (v) => setState(() => _show = v ?? false),
                  title: const Text('Show passwords'),
                ),
                Container(
                  padding: const EdgeInsets.all(14),
                  decoration: BoxDecoration(color: AppColors.surface, borderRadius: BorderRadius.circular(16)),
                  child: Column(
                    children: [
                      for (final (ok, label) in checks)
                        Padding(
                          padding: const EdgeInsets.symmetric(vertical: 3),
                          child: Row(
                            children: [
                              Icon(ok ? Icons.check_circle_rounded : Icons.radio_button_unchecked,
                                  size: 18, color: ok ? AppColors.success : AppColors.textMuted),
                              const SizedBox(width: 8),
                              Text(label,
                                  style: TextStyle(color: ok ? AppColors.text : AppColors.textMuted, fontSize: 13)),
                            ],
                          ),
                        ),
                    ],
                  ),
                ),
                const SizedBox(height: 24),
                PrimaryButton(label: 'Save new password', loading: _saving, onPressed: _save),
                const SizedBox(height: 10),
                const Text(
                  'After saving you will be logged out everywhere. Then log in with your email and new password.',
                  style: TextStyle(fontSize: 12, color: AppColors.textMuted),
                ),
              ],
            ),
          ),
        ),
      ),
    );
  }
}

class _LinkProblem extends StatelessWidget {
  const _LinkProblem({required this.expired, this.noLink = false});

  final bool expired;
  final bool noLink;

  @override
  Widget build(BuildContext context) {
    final title = noLink
        ? 'Open the link from your email'
        : expired
            ? 'This link has expired ⏰'
            : 'This link is not valid';
    final text = noLink
        ? 'To set a new password, ask for a reset link and open it from your email.'
        : 'Reset links work only once, for 2 minutes, and only in the browser where you asked for them. '
            'Asking for a new link also cancels older ones. Please request a fresh link.';
    return Scaffold(
      appBar: AppBar(
        automaticallyImplyLeading: false,
        title: const AppLogo(size: 30, showName: true, nameSize: 17),
      ),
      body: SafeArea(
        child: SingleChildScrollView(
          padding: const EdgeInsets.all(24),
          child: Column(
            crossAxisAlignment: CrossAxisAlignment.start,
            children: [
              Center(
                child: Container(
                  width: 130,
                  height: 130,
                  decoration: const BoxDecoration(color: AppColors.warningLight, shape: BoxShape.circle),
                  child: Icon(noLink ? Icons.mark_email_unread_rounded : Icons.link_off_rounded,
                      size: 60, color: AppColors.warning),
                ),
              ),
              const SizedBox(height: 20),
              Text(title, style: Theme.of(context).textTheme.headlineSmall),
              const SizedBox(height: 8),
              Text(text, style: const TextStyle(color: AppColors.textMuted, height: 1.4)),
              const SizedBox(height: 24),
              PrimaryButton(
                label: 'Send a new link',
                onPressed: () {
                  RecoveryLink.clear();
                  context.go(Routes.forgotPassword);
                },
              ),
              const SizedBox(height: 8),
              Center(
                child: TextButton(onPressed: () => context.go(Routes.login), child: const Text('Back to log in')),
              ),
              const Center(child: BobbingPaw(size: 26)),
            ],
          ),
        ),
      ),
    );
  }
}
