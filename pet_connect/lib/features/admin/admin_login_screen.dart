import 'package:flutter/material.dart';
import 'package:flutter_riverpod/flutter_riverpod.dart';
import 'package:supabase_flutter/supabase_flutter.dart' show AuthException;
import 'package:phosphor_flutter/phosphor_flutter.dart';

import '../../app/colors.dart';
import '../../core/utils/validators.dart';
import '../../core/widgets/app_logo.dart';
import '../../core/widgets/app_text_field.dart';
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
  bool _remember = true;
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
      messenger.showSnackBar(SnackBar(
          content: Text('Too many wrong passwords. Try again in ${LoginGuard.format(locked)}.')));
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

  @override
  Widget build(BuildContext context) {
    return Scaffold(
      appBar: AppBar(title: const Text('Admin login')),
      body: SafeArea(
        child: SingleChildScrollView(
          padding: const EdgeInsets.fromLTRB(24, 16, 24, 24),
          child: Form(
            key: _formKey,
            child: Column(
              children: [
                const AppLogo(size: 72),
                const SizedBox(height: 16),
                const Text('Admin console',
                    style: TextStyle(fontSize: 24, fontWeight: FontWeight.w700)),
                const SizedBox(height: 4),
                const Text('Authorized personnel only',
                    style: TextStyle(color: AppColors.textMuted)),
                const SizedBox(height: 28),
                AppTextField(
                  label: 'Admin email',
                  hint: 'admin@petconnect.com',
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
                const SizedBox(height: 8),
                Row(
                  children: [
                    Checkbox(
                      value: _remember,
                      onChanged: (v) => setState(() => _remember = v ?? false),
                    ),
                    const Text('Remember me', style: TextStyle(fontSize: 13)),
                    const Spacer(),
                    TextButton(
                      style: TextButton.styleFrom(foregroundColor: AppColors.accent),
                      onPressed: () async {
                        final messenger = ScaffoldMessenger.of(context);
                        if (Validators.email(_email.text) != null) {
                          messenger.showSnackBar(
                              const SnackBar(content: Text('Type your email first.')));
                          return;
                        }
                        await ref.read(authServiceProvider).sendPasswordReset(_email.text);
                        messenger.showSnackBar(
                            const SnackBar(content: Text('Password reset email sent.')));
                      },
                      child: const Text('Forgot password?'),
                    ),
                  ],
                ),
                const SizedBox(height: 12),
                PrimaryButton(label: 'Log in', loading: _loading, onPressed: _login),
              ],
            ),
          ),
        ),
      ),
    );
  }
}
