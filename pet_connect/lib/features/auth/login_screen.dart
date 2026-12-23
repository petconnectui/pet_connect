import 'dart:async';

import 'package:flutter/material.dart';
import 'package:flutter_riverpod/flutter_riverpod.dart';
import 'package:go_router/go_router.dart';
import 'package:supabase_flutter/supabase_flutter.dart' show AuthException;
import 'package:phosphor_flutter/phosphor_flutter.dart';

import '../../app/colors.dart';
import '../../app/router.dart';
import '../../app/routes.dart';
import '../../core/utils/validators.dart';
import '../../core/widgets/app_logo.dart';
import '../../core/widgets/app_text_field.dart';
import '../../core/widgets/doodles.dart';
import '../../core/widgets/google_button.dart';
import '../../core/widgets/motion.dart';
import '../../core/widgets/primary_button.dart';
import '../../services/auth_service.dart';
import '../../services/login_guard.dart';
import '../../services/portal_gate.dart';
import '../../services/providers.dart';

/// Two separate logins, Pet Owner and Service Provider.
///
/// Each tab is its own form (own fields, own lock, own Google button).
/// After the password check, the database confirms the account's role
/// (login_portal in supabase/migrations/004). A Pet Owner can't get in through
/// the Service Provider form and the other way round.
class LoginScreen extends ConsumerStatefulWidget {
  const LoginScreen({super.key});

  @override
  ConsumerState<LoginScreen> createState() => _LoginScreenState();
}

class _LoginScreenState extends ConsumerState<LoginScreen> {
  LoginPortal _portal = LoginPortal.owner;
  bool _finishingGoogle = false;

  @override
  void initState() {
    super.initState();
    // Back from Google: check the account against the tab Google was started from.
    final pending = PortalGate.pendingGoogle;
    if (pending != null) {
      _portal = pending;
      WidgetsBinding.instance.addPostFrameCallback((_) => _finishGoogle(pending));
    }
  }

  Future<void> _finishGoogle(LoginPortal portal) async {
    final auth = ref.read(authServiceProvider);
    final router = ref.read(routerNotifierProvider);
    final messenger = ScaffoldMessenger.of(context);
    if (auth.currentUserId == null) {
      // Google was cancelled.
      await PortalGate.setPendingGoogle(null);
      return;
    }
    setState(() => _finishingGoogle = true);
    PortalGate.checking = true;
    try {
      await auth.enforcePortal(portal);
    } catch (e) {
      if (e is PortalMismatchException && e.correct != null && mounted) {
        setState(() => _portal = e.correct!);
      }
      messenger.showSnackBar(SnackBar(content: Text(authErrorMessage(e)), duration: const Duration(seconds: 6)));
    } finally {
      await PortalGate.setPendingGoogle(null);
      PortalGate.checking = false;
      if (mounted) setState(() => _finishingGoogle = false);
      router.refresh();
    }
  }

  @override
  Widget build(BuildContext context) {
    return Scaffold(
      appBar: AppBar(title: const AppLogo(size: 28, showName: true, nameSize: 16)),
      body: SafeArea(
        child: Center(
          child: ConstrainedBox(
            constraints: const BoxConstraints(maxWidth: 440),
            child: SingleChildScrollView(
              padding: const EdgeInsets.fromLTRB(Space.xl, Space.lg, Space.xl, Space.xxl),
              child: Column(
                crossAxisAlignment: CrossAxisAlignment.start,
                children: [
                  Row(
                    children: [
                      Flexible(child: Text('Welcome back', style: Theme.of(context).textTheme.headlineLarge)),
                      const SizedBox(width: Space.sm),
                      const Pop(delay: 4, child: DoodleMark(Doodle.sparkle, size: 24)),
                    ],
                  ),
                  const SizedBox(height: Space.xs),
                  Text(
                    _portal == LoginPortal.owner
                        ? 'Log in to manage your pets and bookings.'
                        : 'Log in to manage your business, services and bookings.',
                    style: Theme.of(context).textTheme.bodyMedium?.copyWith(color: AppColors.textMuted),
                  ),
                  const SizedBox(height: Space.md),
                  const Center(child: PetFriends(height: 80)),
                  _RoleToggle(portal: _portal, onChanged: (p) => setState(() => _portal = p)),
                  const SizedBox(height: Space.xl),
                  if (_finishingGoogle)
                    const Padding(
                      padding: EdgeInsets.symmetric(vertical: 40),
                      child: Center(child: CircularProgressIndicator()),
                    )
                  else
                    // Two independent forms. Only the selected one is shown;
                    // each keeps its own typed text when you switch tabs.
                    IndexedStack(
                      index: _portal.index,
                      children: [
                        _PortalLoginForm(
                          key: const ValueKey('owner-form'),
                          portal: LoginPortal.owner,
                          active: _portal == LoginPortal.owner,
                          onSwitch: (p) => setState(() => _portal = p),
                        ),
                        _PortalLoginForm(
                          key: const ValueKey('provider-form'),
                          portal: LoginPortal.provider,
                          active: _portal == LoginPortal.provider,
                          onSwitch: (p) => setState(() => _portal = p),
                        ),
                      ],
                    ),
                ],
              ),
            ),
          ),
        ),
      ),
    );
  }
}

/// One complete login form for one account type.
class _PortalLoginForm extends ConsumerStatefulWidget {
  const _PortalLoginForm({super.key, required this.portal, required this.active, required this.onSwitch});

  final LoginPortal portal;

  /// Only the visible form takes keyboard focus.
  final bool active;

  /// Jump to the other tab (from the "wrong account type" message).
  final ValueChanged<LoginPortal> onSwitch;

  @override
  ConsumerState<_PortalLoginForm> createState() => _PortalLoginFormState();
}

class _PortalLoginFormState extends ConsumerState<_PortalLoginForm> {
  final _formKey = GlobalKey<FormState>();
  final _email = TextEditingController();
  final _password = TextEditingController();
  bool _loading = false;
  Duration? _locked; // "gate lock" after 5 wrong passwords
  Timer? _lockTimer;

  bool get _isOwner => widget.portal == LoginPortal.owner;

  @override
  void initState() {
    super.initState();
    _email.addListener(_checkLock);
  }

  @override
  void dispose() {
    _lockTimer?.cancel();
    _email.dispose();
    _password.dispose();
    super.dispose();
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

  Future<void> _login() async {
    if (!_formKey.currentState!.validate()) return;
    final messenger = ScaffoldMessenger.of(context);
    final router = ref.read(routerNotifierProvider);
    final email = _email.text;
    if (await LoginGuard.lockedFor(email) != null) return _checkLock();
    setState(() => _loading = true);
    try {
      await ref.read(authServiceProvider).signInAs(widget.portal, email: email, password: _password.text);
      await LoginGuard.reset(email);
    } on PortalMismatchException catch (e) {
      // Right password, wrong form: not counted as a wrong password.
      final other = e.correct;
      messenger.showSnackBar(SnackBar(
        content: Text(e.toString()),
        duration: const Duration(seconds: 6),
        action: other == null ? null : SnackBarAction(label: 'Switch', onPressed: () => widget.onSwitch(other)),
      ));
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
      // Role check done: let the router move on (to the right dashboard, or stay here).
      router.refresh();
    }
  }

  @override
  Widget build(BuildContext context) {
    return ExcludeFocus(
      excluding: !widget.active,
      child: Form(
        key: _formKey,
        child: Column(
          crossAxisAlignment: CrossAxisAlignment.start,
          children: [
            AppTextField(
              label: 'Email',
              hint: _isOwner ? 'Enter your email' : 'Enter your business email',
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
            Row(
              children: [
                const Spacer(),
                TextButton(
                  onPressed: () => context.push(Routes.forgotPassword, extra: _email.text.trim()),
                  child: const Text('Forgot password?'),
                ),
              ],
            ),
            const SizedBox(height: 4),
            if (_locked != null) ...[
              Container(
                padding: const EdgeInsets.all(12),
                decoration: BoxDecoration(
                  color: AppColors.dangerLight,
                  borderRadius: BorderRadius.circular(Radii.md),
                  border: Border.all(color: AppColors.danger.withValues(alpha: 0.25)),
                ),
                child: Row(
                  children: [
                    const Icon(PhosphorIconsRegular.lockKey, color: AppColors.danger, size: 18),
                    const SizedBox(width: 10),
                    Expanded(
                      child: Text(
                        'Too many wrong passwords. Try again in ${LoginGuard.format(_locked!)}.',
                        style: const TextStyle(color: AppColors.danger, fontWeight: FontWeight.w700, fontSize: 13),
                      ),
                    ),
                  ],
                ),
              ),
              const SizedBox(height: 10),
            ],
            PrimaryButton(
              label: _locked == null ? 'Log in' : 'Locked  ${LoginGuard.format(_locked!)}',
              icon: _locked == null ? null : PhosphorIconsRegular.lock,
              loading: _loading,
              onPressed: _locked == null ? _login : null,
            ),
            const SizedBox(height: 18),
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
            const SizedBox(height: 18),
            GoogleSignInButton(portal: widget.portal),
            if (_isOwner) ...[
              const SizedBox(height: 20),
              Center(
                child: Wrap(
                  alignment: WrapAlignment.center,
                  crossAxisAlignment: WrapCrossAlignment.center,
                  children: [
                    const Text("Don't have an account?", style: TextStyle(color: AppColors.textMuted)),
                    TextButton(
                      onPressed: () => context.push(Routes.register, extra: widget.portal),
                      child: const Text('Create account'),
                    ),
                  ],
                ),
              ),
            ],
          ],
        ),
      ),
    );
  }
}

class _RoleToggle extends StatelessWidget {
  const _RoleToggle({required this.portal, required this.onChanged});

  final LoginPortal portal;
  final ValueChanged<LoginPortal> onChanged;

  @override
  Widget build(BuildContext context) {
    Widget tab(LoginPortal p) {
      final selected = p == portal;
      return Expanded(
        child: Semantics(
          button: true,
          selected: selected,
          label: '${p.label} login',
          child: GestureDetector(
            onTap: () {
              tapFeedback();
              onChanged(p);
            },
            behavior: HitTestBehavior.opaque,
            child: Container(
              height: 40,
              alignment: Alignment.center,
              padding: const EdgeInsets.symmetric(horizontal: Space.sm),
              child: FittedBox(
                fit: BoxFit.scaleDown,
                child: Text(
                  p.label,
                  style: TextStyle(
                    fontWeight: FontWeight.w700,
                    fontSize: 13,
                    color: selected ? AppColors.text : AppColors.textMuted,
                  ),
                ),
              ),
            ),
          ),
        ),
      );
    }

    return Container(
      padding: const EdgeInsets.all(4),
      decoration: BoxDecoration(
        color: AppColors.surfaceMuted,
        borderRadius: BorderRadius.circular(22),
      ),
      child: Stack(
        children: [
          // The white part slides to the chosen side.
          Positioned.fill(
            child: AnimatedAlign(
              duration: const Duration(milliseconds: 320),
              curve: Curves.easeOutBack,
              alignment: portal == LoginPortal.owner ? Alignment.centerLeft : Alignment.centerRight,
              child: FractionallySizedBox(
                widthFactor: 0.5,
                heightFactor: 1,
                child: DecoratedBox(
                  decoration: BoxDecoration(
                    color: AppColors.surface,
                    borderRadius: BorderRadius.circular(Radii.md),
                    border: Border.all(color: AppColors.border),
                  ),
                ),
              ),
            ),
          ),
          Row(children: [tab(LoginPortal.owner), tab(LoginPortal.provider)]),
        ],
      ),
    );
  }
}
