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

/// Forgot which email you used? Step 1: type your phone number and get a
/// hidden hint (sa****@gmail.com). Step 2 (if that fails): ask the admin.
class ForgotEmailScreen extends ConsumerStatefulWidget {
  const ForgotEmailScreen({super.key});

  @override
  ConsumerState<ForgotEmailScreen> createState() => _ForgotEmailScreenState();
}

enum _Step { phone, found, notFound, askAdmin, sent }

class _ForgotEmailScreenState extends ConsumerState<ForgotEmailScreen> {
  final _phoneKey = GlobalKey<FormState>();
  final _helpKey = GlobalKey<FormState>();
  final _phone = TextEditingController();
  final _name = TextEditingController();
  final _message = TextEditingController();
  _Step _step = _Step.phone;
  String? _hint;
  bool _busy = false;

  @override
  void dispose() {
    _phone.dispose();
    _name.dispose();
    _message.dispose();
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

  Future<void> _askAdmin() async {
    if (!_helpKey.currentState!.validate()) return;
    final messenger = ScaffoldMessenger.of(context);
    setState(() => _busy = true);
    try {
      await ref.read(authServiceProvider).requestAccountHelp(
            name: _name.text,
            phone: _phone.text,
            message: _message.text,
          );
      setState(() => _step = _Step.sent);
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
        _Step.askAdmin => _askAdminView(context),
        _Step.sent => _sentView(context),
      };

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

  Widget _title(BuildContext context, String text) =>
      Text(text, style: Theme.of(context).textTheme.headlineSmall);

  Widget _muted(String text) =>
      Text(text, style: const TextStyle(color: AppColors.textMuted, height: 1.4));

  Widget _phoneView(BuildContext context) => Form(
        key: _phoneKey,
        child: Column(
          crossAxisAlignment: CrossAxisAlignment.start,
          children: [
            const SizedBox(height: 12),
            _bubble(Icons.alternate_email_rounded, AppColors.sky, AppColors.skyLight),
            const SizedBox(height: 20),
            _title(context, 'Find your email 🔎'),
            const SizedBox(height: 6),
            _muted('Type the phone number on your PetConnect profile. '
                "We'll show a hint of the email you signed up with."),
            const SizedBox(height: 22),
            AppTextField(
              label: 'Phone number',
              hint: '01XXXXXXXXX',
              icon: Icons.phone_iphone,
              controller: _phone,
              keyboardType: TextInputType.phone,
              textInputAction: TextInputAction.done,
              validator: Validators.phone,
            ),
            const SizedBox(height: 22),
            PrimaryButton(label: 'Find my email', loading: _busy, onPressed: _findHint),
            const SizedBox(height: 8),
            Center(
              child: TextButton(
                onPressed: () => setState(() => _step = _Step.askAdmin),
                child: const Text('I never added a phone number'),
              ),
            ),
          ],
        ),
      );

  Widget _foundView(BuildContext context) => Column(
        crossAxisAlignment: CrossAxisAlignment.start,
        children: [
          const SizedBox(height: 12),
          _bubble(Icons.mark_email_read_rounded, AppColors.mint, AppColors.mintLight),
          const SizedBox(height: 20),
          _title(context, 'Found it! 🎉'),
          const SizedBox(height: 6),
          _muted('Your account uses this email:'),
          const SizedBox(height: 14),
          Container(
            width: double.infinity,
            padding: const EdgeInsets.symmetric(vertical: 18, horizontal: 16),
            decoration: BoxDecoration(
              color: AppColors.surface,
              borderRadius: BorderRadius.circular(18),
              boxShadow: AppColors.softShadow,
            ),
            child: SelectableText(
              _hint ?? '',
              textAlign: TextAlign.center,
              style: const TextStyle(fontSize: 20, fontWeight: FontWeight.w800, letterSpacing: 0.5),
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
          const SizedBox(height: 8),
          Center(
            child: TextButton(
              onPressed: () => setState(() => _step = _Step.askAdmin),
              child: const Text("That's not my email"),
            ),
          ),
        ],
      );

  Widget _notFoundView(BuildContext context) => Column(
        crossAxisAlignment: CrossAxisAlignment.start,
        children: [
          const SizedBox(height: 12),
          _bubble(Icons.search_off_rounded, AppColors.warning, AppColors.warningLight),
          const SizedBox(height: 20),
          _title(context, 'No account with that number'),
          const SizedBox(height: 6),
          _muted('Maybe you signed up with a different number, or never added one. '
              'Try another number, or ask our admin to help you.'),
          const SizedBox(height: 22),
          PrimaryButton(label: 'Ask the admin for help', onPressed: () => setState(() => _step = _Step.askAdmin)),
          const SizedBox(height: 10),
          PrimaryButton(
            label: 'Try another number',
            secondary: true,
            onPressed: () => setState(() => _step = _Step.phone),
          ),
        ],
      );

  Widget _askAdminView(BuildContext context) => Form(
        key: _helpKey,
        child: Column(
          crossAxisAlignment: CrossAxisAlignment.start,
          children: [
            const SizedBox(height: 12),
            _bubble(Icons.support_agent_rounded, AppColors.accent, AppColors.accentLight),
            const SizedBox(height: 20),
            _title(context, 'Ask the admin 🙋'),
            const SizedBox(height: 6),
            _muted('Tell us who you are. The PetConnect admin will find your account and call or message you.'),
            const SizedBox(height: 22),
            AppTextField(
              label: 'Your full name',
              hint: 'Name on your account',
              icon: Icons.person_outline,
              controller: _name,
              validator: (v) => Validators.required(v, 'Name'),
            ),
            const SizedBox(height: 12),
            AppTextField(
              label: 'Phone number to reach you',
              hint: '01XXXXXXXXX',
              icon: Icons.phone_iphone,
              controller: _phone,
              keyboardType: TextInputType.phone,
              validator: Validators.phone,
            ),
            const SizedBox(height: 12),
            AppTextField(
              label: 'Anything that helps (optional)',
              hint: 'e.g. I am a groomer in Banani, signed up in March',
              icon: Icons.notes_rounded,
              controller: _message,
              textInputAction: TextInputAction.done,
            ),
            const SizedBox(height: 22),
            PrimaryButton(label: 'Send to admin', loading: _busy, onPressed: _askAdmin),
          ],
        ),
      );

  Widget _sentView(BuildContext context) => Column(
        crossAxisAlignment: CrossAxisAlignment.start,
        children: [
          const SizedBox(height: 12),
          _bubble(Icons.check_circle_rounded, AppColors.mint, AppColors.mintLight),
          const SizedBox(height: 20),
          _title(context, 'Request sent ✅'),
          const SizedBox(height: 6),
          _muted('The admin will contact you at ${_phone.text.trim()} to confirm it is you and help you get back in.'),
          const SizedBox(height: 22),
          PrimaryButton(label: 'Back to log in', onPressed: () => context.go(Routes.login)),
        ],
      );
}
