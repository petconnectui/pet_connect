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

/// Opened automatically from a password-reset email link.
/// Saves the new password, then continues into the app.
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

  @override
  void dispose() {
    _password.dispose();
    _confirm.dispose();
    super.dispose();
  }

  Future<void> _save() async {
    if (!_formKey.currentState!.validate()) return;
    final messenger = ScaffoldMessenger.of(context);
    setState(() => _saving = true);
    try {
      await ref.read(authServiceProvider).updatePassword(_password.text);
      messenger.showSnackBar(const SnackBar(content: Text('Password updated 🎉 You are logged in.')));
      ref.read(routerNotifierProvider).finishRecovery();
      // Splash sends a logged-in user to their home screen.
      if (mounted) context.go(Routes.splash);
    } catch (e) {
      messenger.showSnackBar(SnackBar(content: Text(authErrorMessage(e))));
    } finally {
      if (mounted) setState(() => _saving = false);
    }
  }

  @override
  Widget build(BuildContext context) {
    final user = ref.watch(appUserProvider);
    final email = ref.watch(authServiceProvider).currentUser?.email ?? '';

    // The link is still being checked.
    if (!user.hasValue && !user.hasError) {
      return const Scaffold(body: Center(child: CircularProgressIndicator()));
    }
    // No session: the link expired, was already used, or was opened in another browser.
    if (user.valueOrNull == null) return const _LinkExpired();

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
            child: Column(
              crossAxisAlignment: CrossAxisAlignment.start,
              children: [
                Text('Set a new password 🔑', style: Theme.of(context).textTheme.headlineSmall),
                const SizedBox(height: 4),
                Text(
                  email.isEmpty ? 'Choose a new password for your account.' : 'For $email',
                  style: const TextStyle(color: AppColors.textMuted),
                ),
                const SizedBox(height: 24),
                AppTextField(
                  label: 'New password',
                  hint: 'At least 6 characters',
                  icon: Icons.lock_outline,
                  controller: _password,
                  obscure: true,
                  validator: Validators.password,
                ),
                const SizedBox(height: 14),
                AppTextField(
                  label: 'Confirm new password',
                  hint: 'Type it again',
                  icon: Icons.lock_outline,
                  controller: _confirm,
                  obscure: true,
                  textInputAction: TextInputAction.done,
                  validator: (v) => v != _password.text ? 'Passwords do not match' : null,
                ),
                const SizedBox(height: 24),
                PrimaryButton(label: 'Save new password', loading: _saving, onPressed: _save),
              ],
            ),
          ),
        ),
      ),
    );
  }
}

class _LinkExpired extends StatelessWidget {
  const _LinkExpired();

  @override
  Widget build(BuildContext context) {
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
                  child: const Icon(Icons.link_off_rounded, size: 60, color: AppColors.warning),
                ),
              ),
              const SizedBox(height: 20),
              Text('This link has expired', style: Theme.of(context).textTheme.headlineSmall),
              const SizedBox(height: 8),
              const Text(
                'Reset links work once, for about an hour, and only in the browser where you asked for them. '
                'A newer email also cancels older links. Ask for a fresh one below.',
                style: TextStyle(color: AppColors.textMuted, height: 1.4),
              ),
              const SizedBox(height: 24),
              PrimaryButton(label: 'Send a new link', onPressed: () => context.go(Routes.forgotPassword)),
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
