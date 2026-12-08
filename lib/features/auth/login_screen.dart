import 'dart:async';

import 'package:flutter/material.dart';
import 'package:flutter_riverpod/flutter_riverpod.dart';
import 'package:go_router/go_router.dart';
import 'package:supabase_flutter/supabase_flutter.dart' show AuthException;

import '../../app/colors.dart';
import '../../app/routes.dart';
import '../../core/utils/validators.dart';
import '../../core/widgets/app_logo.dart';
import '../../core/widgets/app_text_field.dart';
import '../../core/widgets/primary_button.dart';
import '../../services/auth_service.dart';
import '../../services/login_guard.dart';
import '../../services/providers.dart';

/// Screen 03. After a successful login the router sends the user to the
/// right app based on their role - no navigation code needed here.
class LoginScreen extends ConsumerStatefulWidget {
  const LoginScreen({super.key});

  @override
  ConsumerState<LoginScreen> createState() => _LoginScreenState();
}

class _LoginScreenState extends ConsumerState<LoginScreen> {
  final _formKey = GlobalKey<FormState>();
  final _email = TextEditingController();
  final _password = TextEditingController();
  bool _asProvider = false; // tab in the design; the real role comes from Firestore
  bool _loading = false;
  bool _googleLoading = false;
  Duration? _locked; // "gate lock" after 5 wrong passwords
  Timer? _lockTimer;

  @override
  void initState() {
    super.initState();
    _email.addListener(_checkLock);
  }

  Future<void> _checkLock() async {
    final left = await LoginGuard.lockedFor(_email.text);
    if (!mounted) return;
    setState(() => _locked = left);
    _lockTimer?.cancel();
    if (left != null) {
      _lockTimer = Timer.periodic(const Duration(seconds: 1), (_) async {
        final l = await LoginGuard.lockedFor(_email.text);
        if (!mounted) return;
        setState(() => _locked = l);
        if (l == null) _lockTimer?.cancel();
      });
    }
  }

  @override
  void dispose() {
    _lockTimer?.cancel();
    _email.dispose();
    _password.dispose();
    super.dispose();
  }

  Future<void> _login() async {
    if (!_formKey.currentState!.validate()) return;
    final messenger = ScaffoldMessenger.of(context);
    final email = _email.text;
    if (await LoginGuard.lockedFor(email) != null) return _checkLock();
    setState(() => _loading = true);
    try {
      await ref.read(authServiceProvider).signIn(email: email, password: _password.text);
      await LoginGuard.reset(email);
    } on AuthException catch (e) {
      if (e.message.toLowerCase().contains('invalid login')) {
        final left = await LoginGuard.recordFailure(email);
        messenger.showSnackBar(SnackBar(
          content: Text(left == 0
              ? 'Too many wrong passwords. Login is locked for 5 minutes. Use "Forgot password?" if you need to.'
              : 'Wrong email or password. $left ${left == 1 ? 'try' : 'tries'} left before a 5-minute lock.'),
        ));
        await _checkLock();
      } else {
        messenger.showSnackBar(SnackBar(content: Text(authErrorMessage(e))));
      }
    } catch (e) {
      messenger.showSnackBar(SnackBar(content: Text(authErrorMessage(e))));
    } finally {
      if (mounted) setState(() => _loading = false);
    }
  }

  Future<void> _google() async {
    final messenger = ScaffoldMessenger.of(context);
    setState(() => _googleLoading = true);
    try {
      await ref.read(authServiceProvider).signInWithGoogle();
    } catch (e) {
      messenger.showSnackBar(SnackBar(content: Text(authErrorMessage(e))));
    } finally {
      if (mounted) setState(() => _googleLoading = false);
    }
  }

  @override
  Widget build(BuildContext context) {
    return Scaffold(
      appBar: AppBar(title: const AppLogo(size: 30, showName: true, nameSize: 17)),
      body: SafeArea(
        child: SingleChildScrollView(
          padding: const EdgeInsets.fromLTRB(24, 8, 24, 24),
          child: Form(
            key: _formKey,
            child: Column(
              crossAxisAlignment: CrossAxisAlignment.start,
              children: [
                const Text('Welcome back',
                    style: TextStyle(fontSize: 26, fontWeight: FontWeight.w700)),
                const SizedBox(height: 4),
                const Text('Log in to manage your pets and bookings.',
                    style: TextStyle(color: AppColors.textMuted)),
                const SizedBox(height: 20),
                _RoleToggle(
                  asProvider: _asProvider,
                  onChanged: (v) => setState(() => _asProvider = v),
                ),
                const SizedBox(height: 20),
                AppTextField(
                  label: 'Email',
                  hint: 'Enter your email',
                  icon: Icons.mail_outline,
                  controller: _email,
                  keyboardType: TextInputType.emailAddress,
                  validator: Validators.email,
                ),
                const SizedBox(height: 14),
                AppTextField(
                  label: 'Password',
                  hint: 'Enter your password',
                  icon: Icons.lock_outline,
                  controller: _password,
                  obscure: true,
                  textInputAction: TextInputAction.done,
                  validator: (v) => Validators.required(v, 'Password'),
                ),
                Row(
                  children: [
                    TextButton(
                      onPressed: () => context.push(Routes.forgotEmail),
                      style: TextButton.styleFrom(foregroundColor: AppColors.textMuted),
                      child: const Text('Forgot email?'),
                    ),
                    const Spacer(),
                    TextButton(
                      onPressed: () => context.push(Routes.forgotPassword, extra: _email.text.trim()),
                      style: TextButton.styleFrom(foregroundColor: AppColors.accent),
                      child: const Text('Forgot password?'),
                    ),
                  ],
                ),
                const SizedBox(height: 4),
                if (_locked != null) ...[
                  Container(
                    padding: const EdgeInsets.all(12),
                    decoration: BoxDecoration(color: AppColors.dangerLight, borderRadius: BorderRadius.circular(16)),
                    child: Row(
                      children: [
                        const Icon(Icons.lock_clock_rounded, color: AppColors.danger),
                        const SizedBox(width: 10),
                        Expanded(
                          child: Text(
                            'Too many wrong passwords. Try again in ${LoginGuard.format(_locked!)}.',
                            style: const TextStyle(color: AppColors.danger, fontWeight: FontWeight.w700),
                          ),
                        ),
                      ],
                    ),
                  ),
                  const SizedBox(height: 10),
                ],
                PrimaryButton(
                  label: _locked == null ? 'Log in' : 'Locked  ${LoginGuard.format(_locked!)}',
                  icon: _locked == null ? null : Icons.lock_rounded,
                  loading: _loading,
                  onPressed: _locked == null ? _login : null,
                ),
                const SizedBox(height: 18),
                const Row(
                  children: [
                    Expanded(child: Divider(color: AppColors.border)),
                    Padding(
                      padding: EdgeInsets.symmetric(horizontal: 12),
                      child: Text('or', style: TextStyle(color: AppColors.textMuted)),
                    ),
                    Expanded(child: Divider(color: AppColors.border)),
                  ],
                ),
                const SizedBox(height: 18),
                SizedBox(
                  width: double.infinity,
                  child: OutlinedButton(
                  onPressed: _googleLoading ? null : _google,
                  child: _googleLoading
                      ? const SizedBox(
                          width: 20, height: 20, child: CircularProgressIndicator(strokeWidth: 2))
                      : const Row(
                          mainAxisAlignment: MainAxisAlignment.center,
                          children: [
                            Text('G',
                                style: TextStyle(
                                    fontSize: 18,
                                    fontWeight: FontWeight.w700,
                                    color: Color(0xFF4285F4))),
                            SizedBox(width: 10),
                            Text('Continue with Google'),
                          ],
                        ),
                  ),
                ),
                const SizedBox(height: 20),
                Row(
                  mainAxisAlignment: MainAxisAlignment.center,
                  children: [
                    const Text("Don't have an account?"),
                    TextButton(
                      onPressed: () => context.pushReplacement(Routes.register),
                      child: const Text('Create account'),
                    ),
                  ],
                ),
              ],
            ),
          ),
        ),
      ),
    );
  }
}

class _RoleToggle extends StatelessWidget {
  const _RoleToggle({required this.asProvider, required this.onChanged});

  final bool asProvider;
  final ValueChanged<bool> onChanged;

  @override
  Widget build(BuildContext context) {
    Widget tab(String label, bool selected, bool value) => Expanded(
          child: GestureDetector(
            onTap: () => onChanged(value),
            child: AnimatedContainer(
              duration: const Duration(milliseconds: 180),
              height: 42,
              alignment: Alignment.center,
              decoration: BoxDecoration(
                color: selected ? AppColors.primary : Colors.transparent,
                borderRadius: BorderRadius.circular(10),
              ),
              child: Text(
                label,
                style: TextStyle(
                  fontWeight: FontWeight.w600,
                  fontSize: 13,
                  color: selected ? Colors.white : AppColors.textMuted,
                ),
              ),
            ),
          ),
        );

    return Container(
      padding: const EdgeInsets.all(4),
      decoration: BoxDecoration(
        color: AppColors.lavender,
        borderRadius: BorderRadius.circular(12),
      ),
      child: Row(
        children: [
          tab('Pet Owner', !asProvider, false),
          tab('Service Provider', asProvider, true),
        ],
      ),
    );
  }
}
