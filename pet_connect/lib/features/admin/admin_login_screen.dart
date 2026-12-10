import 'package:flutter/material.dart';
import 'package:flutter_riverpod/flutter_riverpod.dart';
import 'package:supabase_flutter/supabase_flutter.dart' show AuthException;
import 'package:phosphor_flutter/phosphor_flutter.dart';

import '../../app/colors.dart';
import '../../core/utils/validators.dart';
import '../../core/widgets/app_text_field.dart';
import '../../core/widgets/common.dart';
import '../../core/widgets/primary_button.dart';
import '../../services/auth_service.dart';
import '../../services/login_guard.dart';
import '../../services/providers.dart';

/// Screen 25. Admin accounts are made by hand: create a normal account,
/// then in Supabase SQL editor: update profiles set role = 'admin' where email = ...
class AdminLoginScreen extends ConsumerStatefulWidget {
  const AdminLoginScreen({super.key});

  @override
  ConsumerState<AdminLoginScreen> createState() => _AdminLoginScreenState();
}

class _AdminLoginScreenState extends ConsumerState<AdminLoginScreen> {
  final _formKey = GlobalKey<FormState>();
  final _email = TextEditingController();
  final _password = TextEditingController();
  bool _loading = false;

  @override
  void dispose() {
    _email.dispose();
    _password.dispose();
    super.dispose();
  }

  Future<void> _login() async {
    if (!_formKey.currentState!.validate()) return;
    final messenger = ScaffoldMessenger.of(context);
    final email = _email.text;
    final locked = await LoginGuard.lockedFor(email);
    if (locked != null) {
      messenger.showSnackBar(
          SnackBar(content: Text('Too many wrong passwords. Try again in ${LoginGuard.format(locked)}.')));
      return;
    }
    setState(() => _loading = true);
    try {
      await ref.read(authServiceProvider).adminSignIn(
            email: email,
            password: _password.text,
          );
      await LoginGuard.reset(email);
    } on AuthException catch (e) {
      if (e.message.toLowerCase().contains('invalid login')) {
        final left = await LoginGuard.recordFailure(email);
        messenger.showSnackBar(SnackBar(
          content: Text(left == 0
              ? 'Too many wrong passwords. Admin login is locked for 5 minutes.'
              : 'Wrong email or password. $left ${left == 1 ? 'try' : 'tries'} left.'),
        ));
      } else {
        messenger.showSnackBar(SnackBar(content: Text(authErrorMessage(e))));
      }
    } catch (e) {
      messenger.showSnackBar(SnackBar(content: Text(authErrorMessage(e))));
    } finally {
      if (mounted) setState(() => _loading = false);
    }
  }

  Future<void> _forgot() async {
    if (Validators.email(_email.text) != null) {
      ScaffoldMessenger.of(context).showSnackBar(const SnackBar(content: Text('Type your email first.')));
      return;
    }
    await runWithSnack(ref, context, () => ref.read(authServiceProvider).sendPasswordReset(_email.text),
        success: 'Password reset email sent.');
  }

  @override
  Widget build(BuildContext context) {
    return Scaffold(
      appBar: AppBar(title: const Text('Admin login')),
      body: SafeArea(
        child: Center(
          child: ConstrainedBox(
            constraints: const BoxConstraints(maxWidth: 440),
            child: SingleChildScrollView(
              padding: const EdgeInsets.fromLTRB(Space.xl, Space.lg, Space.xl, Space.xl),
              child: Form(
                key: _formKey,
                child: Column(
                  crossAxisAlignment: CrossAxisAlignment.start,
                  children: [
                    const IconTile(PhosphorIconsRegular.shieldCheck, fg: AppColors.accent, bg: AppColors.accentLight),
                    const SizedBox(height: Space.lg),
                    Text('Admin console', style: Theme.of(context).textTheme.headlineMedium),
                    const SizedBox(height: Space.xs),
                    const Text('For PetConnect staff only.', style: TextStyle(color: AppColors.textMuted)),
                    const SizedBox(height: Space.xl),
                    AppTextField(
                      label: 'Admin email',
                      hint: 'Enter your admin email',
                      icon: PhosphorIconsRegular.envelopeSimple,
                      controller: _email,
                      keyboardType: TextInputType.emailAddress,
                      validator: Validators.email,
                    ),
                    const SizedBox(height: 14),
                    AppTextField(
                      label: 'Password',
                      hint: 'Enter your password',
                      icon: PhosphorIconsRegular.lock,
                      controller: _password,
                      obscure: true,
                      textInputAction: TextInputAction.done,
                      validator: (v) => Validators.required(v, 'Password'),
                    ),
                    Align(
                      alignment: Alignment.centerRight,
                      child: TextButton(onPressed: _forgot, child: const Text('Forgot password?')),
                    ),
                    const SizedBox(height: 12),
                    PrimaryButton(label: 'Log in', loading: _loading, onPressed: _login),
                  ],
                ),
              ),
            ),
          ),
        ),
      ),
    );
  }
}
