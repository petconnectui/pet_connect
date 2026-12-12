import 'package:flutter/material.dart';
import 'package:flutter_riverpod/flutter_riverpod.dart';
import 'package:go_router/go_router.dart';
import 'package:phosphor_flutter/phosphor_flutter.dart';

import '../../app/colors.dart';
import '../../app/routes.dart';
import '../../core/utils/validators.dart';
import '../../core/widgets/app_text_field.dart';
import '../../core/widgets/common.dart';
import '../../core/widgets/primary_button.dart';
import '../../services/auth_service.dart';
import '../../services/providers.dart';

/// Shows a hidden hint (sa****@gmail.com) of the email that belongs to a phone number.
class ForgotEmailScreen extends ConsumerStatefulWidget {
  const ForgotEmailScreen({super.key});

  @override
  ConsumerState<ForgotEmailScreen> createState() => _ForgotEmailScreenState();
}

enum _Step { phone, found, notFound }

class _ForgotEmailScreenState extends ConsumerState<ForgotEmailScreen> {
  final _phoneKey = GlobalKey<FormState>();
  final _phone = TextEditingController();
  _Step _step = _Step.phone;
  String? _hint;
  bool _busy = false;

  @override
  void dispose() {
    _phone.dispose();
    super.dispose();
  }

  Future<void> _findHint() async {
    if (!_phoneKey.currentState!.validate()) return;
    final messenger = ScaffoldMessenger.of(context);
    setState(() => _busy = true);
    try {
      final hint = await ref.read(authServiceProvider).emailHint(_phone.text);
      setState(() {
        _hint = hint;
        _step = hint == null ? _Step.notFound : _Step.found;
      });
    } catch (e) {
      messenger.showSnackBar(SnackBar(content: Text(authErrorMessage(e))));
    } finally {
      if (mounted) setState(() => _busy = false);
    }
  }

  @override
  Widget build(BuildContext context) {
    return Scaffold(
      appBar: AppBar(title: const Text('Forgot email')),
      body: SafeArea(
        child: SingleChildScrollView(
          padding: const EdgeInsets.fromLTRB(24, 8, 24, 24),
          child: AnimatedSwitcher(
            duration: const Duration(milliseconds: 300),
            child: KeyedSubtree(key: ValueKey(_step), child: _body(context)),
          ),
        ),
      ),
    );
  }

  Widget _body(BuildContext context) => switch (_step) {
        _Step.phone => _phoneView(context),
        _Step.found => _foundView(context),
        _Step.notFound => _notFoundView(context),
      };

  Widget _bubble(IconData icon, Color fg, Color bg) => Align(
        alignment: Alignment.centerLeft,
        child: IconTile(icon, fg: fg, bg: bg),
      );

  Widget _title(BuildContext context, String text) => Text(text, style: Theme.of(context).textTheme.headlineSmall);

  Widget _muted(String text) => Text(text, style: const TextStyle(color: AppColors.textMuted, height: 1.4));

  Widget _phoneView(BuildContext context) => Form(
        key: _phoneKey,
        child: Column(
          crossAxisAlignment: CrossAxisAlignment.start,
          children: [
            const SizedBox(height: 12),
            _bubble(PhosphorIconsRegular.at, AppColors.primaryText, AppColors.primaryLight),
            const SizedBox(height: 20),
            _title(context, 'Find your email'),
            const SizedBox(height: 6),
            _muted('Type the phone number on your PetConnect profile. '
                "We'll show a hint of the email you signed up with."),
            const SizedBox(height: 22),
            AppTextField(
              label: 'Phone number',
              hint: '01XXXXXXXXX',
              icon: PhosphorIconsRegular.deviceMobile,
              controller: _phone,
              keyboardType: TextInputType.phone,
              textInputAction: TextInputAction.done,
              validator: Validators.phone,
            ),
            const SizedBox(height: 22),
            PrimaryButton(label: 'Find my email', loading: _busy, onPressed: _findHint),
          ],
        ),
      );

  Widget _foundView(BuildContext context) => Column(
        crossAxisAlignment: CrossAxisAlignment.start,
        children: [
          const SizedBox(height: 12),
          _bubble(PhosphorIconsRegular.envelopeOpen, AppColors.success, AppColors.successLight),
          const SizedBox(height: 20),
          _title(context, 'We found your account'),
          const SizedBox(height: 6),
          _muted('Your account uses this email:'),
          const SizedBox(height: 14),
          Container(
            width: double.infinity,
            padding: const EdgeInsets.symmetric(vertical: 18, horizontal: 16),
            decoration: BoxDecoration(
              color: AppColors.surface,
              borderRadius: BorderRadius.circular(Radii.md),
              border: Border.all(color: AppColors.border),
            ),
            child: SelectableText(
              _hint ?? '',
              textAlign: TextAlign.center,
              style: const TextStyle(fontSize: 20, fontWeight: FontWeight.w600, letterSpacing: 0.5),
            ),
          ),
          const SizedBox(height: 10),
          _muted('For your safety only part of it is shown. Remembered it? Log in, '
              'or reset your password if you forgot that too.'),
          const SizedBox(height: 22),
          PrimaryButton(label: 'Log in', onPressed: () => context.go(Routes.login)),
          const SizedBox(height: 10),
          PrimaryButton(
            label: 'Reset my password',
            secondary: true,
            onPressed: () => context.push(Routes.forgotPassword),
          ),
        ],
      );

  Widget _notFoundView(BuildContext context) => Column(
        crossAxisAlignment: CrossAxisAlignment.start,
        children: [
          const SizedBox(height: 12),
          _bubble(PhosphorIconsRegular.magnifyingGlassMinus, AppColors.warning, AppColors.warningLight),
          const SizedBox(height: 20),
          _title(context, 'No account with that number'),
          const SizedBox(height: 6),
          _muted('Maybe you signed up with a different number, or never added one. '
              'Try another number, or create a new account.'),
          const SizedBox(height: 22),
          PrimaryButton(label: 'Try another number', onPressed: () => setState(() => _step = _Step.phone)),
          const SizedBox(height: 10),
          PrimaryButton(label: 'Create an account', secondary: true, onPressed: () => context.go(Routes.register)),
        ],
      );
}
