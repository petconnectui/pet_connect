import 'package:flutter/material.dart';
import 'package:flutter_riverpod/flutter_riverpod.dart';
import 'package:go_router/go_router.dart';
import 'package:phosphor_flutter/phosphor_flutter.dart';

import '../../app/colors.dart';
import '../../app/router.dart';
import '../../app/routes.dart';
import '../../core/utils/validators.dart';
import '../../core/widgets/app_text_field.dart';
import '../../core/widgets/google_button.dart';
import '../../core/widgets/primary_button.dart';
import '../../services/auth_service.dart';
import '../../services/portal_gate.dart';
import '../../services/providers.dart';

/// After the account is created the router opens Role selection.
class RegisterScreen extends ConsumerStatefulWidget {
  const RegisterScreen({super.key, this.portal});

  /// Opened from the Pet Owner or Service Provider login tab: the new account
  /// gets that role straight away (no role screen). Null = choose afterwards.
  final LoginPortal? portal;

  @override
  ConsumerState<RegisterScreen> createState() => _RegisterScreenState();
}

class _RegisterScreenState extends ConsumerState<RegisterScreen> {
  final _formKey = GlobalKey<FormState>();
  final _name = TextEditingController();
  final _email = TextEditingController();
  final _phone = TextEditingController();
  final _password = TextEditingController();
  final _confirm = TextEditingController();
  bool _agreed = false;
  bool _loading = false;

  @override
  void dispose() {
    for (final c in [_name, _email, _phone, _password, _confirm]) {
      c.dispose();
    }
    super.dispose();
  }

  Future<void> _submit() async {
    if (!_formKey.currentState!.validate()) return;
    final messenger = ScaffoldMessenger.of(context);
    final router = ref.read(routerNotifierProvider);
    if (!_agreed) {
      messenger.showSnackBar(
        const SnackBar(content: Text('Please agree to the Terms and Privacy Policy.')),
      );
      return;
    }
    setState(() => _loading = true);
    try {
      final needsConfirm = await ref.read(authServiceProvider).register(
            name: _name.text,
            email: _email.text,
            phone: _phone.text,
            password: _password.text,
            portal: widget.portal,
          );
      // If email confirmation is on in Supabase, there is no session yet.
      if (needsConfirm) {
        messenger.showSnackBar(const SnackBar(
          content: Text('Account created. Check your email to confirm it, then log in.'),
          duration: Duration(seconds: 6),
        ));
        if (mounted) context.pushReplacement(Routes.login);
      }
    } on PortalMismatchException catch (e) {
      messenger.showSnackBar(SnackBar(content: Text(e.toString())));
    } catch (e) {
      messenger.showSnackBar(SnackBar(content: Text(authErrorMessage(e))));
    } finally {
      if (mounted) setState(() => _loading = false);
      router.refresh();
    }
  }

  @override
  Widget build(BuildContext context) {
    return Scaffold(
      appBar: AppBar(
        title: Text(widget.portal == null ? 'Create account' : 'Create a ${widget.portal!.label} account'),
      ),
      body: SafeArea(
        child: Center(
          child: ConstrainedBox(
            constraints: const BoxConstraints(maxWidth: 440),
            child: SingleChildScrollView(
              padding: const EdgeInsets.fromLTRB(Space.xl, Space.sm, Space.xl, Space.xxl),
              child: Form(
                key: _formKey,
                child: Column(
                  crossAxisAlignment: CrossAxisAlignment.start,
                  children: [
                    Text(
                      widget.portal == LoginPortal.provider
                          ? 'List your services, take bookings and manage customers in one place.'
                          : 'Book trusted care and keep every pet\'s details in one place.',
                      style: Theme.of(context).textTheme.bodyMedium?.copyWith(color: AppColors.textMuted),
                    ),
                    const SizedBox(height: Space.xl),
                    AppTextField(
                      label: 'Full name',
                      hint: 'Enter your full name',
                      icon: PhosphorIconsRegular.user,
                      controller: _name,
                      validator: (v) => Validators.required(v, 'Full name'),
                    ),
                    const SizedBox(height: 14),
                    AppTextField(
                      label: 'Email',
                      hint: 'Enter your email',
                      icon: PhosphorIconsRegular.envelopeSimple,
                      controller: _email,
                      keyboardType: TextInputType.emailAddress,
                      validator: Validators.email,
                    ),
                    const SizedBox(height: 14),
                    AppTextField(
                      label: 'Phone',
                      hint: 'Enter your phone number',
                      icon: PhosphorIconsRegular.phone,
                      controller: _phone,
                      keyboardType: TextInputType.phone,
                      validator: Validators.phone,
                    ),
                    const SizedBox(height: 14),
                    AppTextField(
                      label: 'Password',
                      hint: 'Create a password',
                      icon: PhosphorIconsRegular.lock,
                      controller: _password,
                      obscure: true,
                      validator: Validators.password,
                    ),
                    const SizedBox(height: 14),
                    AppTextField(
                      label: 'Confirm password',
                      hint: 'Confirm your password',
                      icon: PhosphorIconsRegular.lock,
                      controller: _confirm,
                      obscure: true,
                      textInputAction: TextInputAction.done,
                      validator: (v) => v != _password.text ? 'Passwords do not match' : null,
                    ),
                    const SizedBox(height: 10),
                    CheckboxListTile(
                      value: _agreed,
                      onChanged: (v) => setState(() => _agreed = v ?? false),
                      controlAffinity: ListTileControlAffinity.leading,
                      contentPadding: EdgeInsets.zero,
                      horizontalTitleGap: Space.xs,
                      dense: true,
                      title: const Text('I agree to the Terms and Privacy Policy', style: TextStyle(fontSize: 14)),
                    ),
                    Wrap(
                      children: [
                        TextButton(onPressed: () => context.push(Routes.terms), child: const Text('Read the terms')),
                        TextButton(onPressed: () => context.push(Routes.privacy), child: const Text('Privacy policy')),
                      ],
                    ),
                    const SizedBox(height: 10),
                    PrimaryButton(label: 'Create account', loading: _loading, onPressed: _submit),
                    const SizedBox(height: 16),
                    const Row(
                      children: [
                        Expanded(child: Divider(color: AppColors.border)),
                        Padding(
                          padding: EdgeInsets.symmetric(horizontal: 12),
                          child: Text('or', style: TextStyle(color: AppColors.textSubtle, fontSize: 13)),
                        ),
                        Expanded(child: Divider(color: AppColors.border)),
                      ],
                    ),
                    const SizedBox(height: 16),
                    GoogleSignInButton(label: 'Sign up with Google', portal: widget.portal),
                    const SizedBox(height: 12),
                    Center(
                      child: Wrap(
                        alignment: WrapAlignment.center,
                        crossAxisAlignment: WrapCrossAlignment.center,
                        children: [
                          const Text('Already have an account?', style: TextStyle(color: AppColors.textMuted)),
                          TextButton(
                            onPressed: () => context.pushReplacement(Routes.login),
                            child: const Text('Log in'),
                          ),
                        ],
                      ),
                    ),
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
