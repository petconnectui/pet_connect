import 'package:flutter/material.dart';
import 'package:flutter_riverpod/flutter_riverpod.dart';
import 'package:go_router/go_router.dart';
import 'package:phosphor_flutter/phosphor_flutter.dart';

import '../../app/colors.dart';
import '../../app/routes.dart';
import '../../core/widgets/app_photos.dart';
import '../../core/widgets/common.dart';
import '../../core/widgets/doodles.dart';
import '../../core/widgets/primary_button.dart';
import '../../services/portal_gate.dart';
import '../../services/providers.dart';

/// Asks a visitor to create an account or log in. [summary] shows what they were about to do.
Future<void> showAccountPrompt(
  BuildContext context, {
  required String title,
  required String message,
  Widget? summary,
}) =>
    showModalBottomSheet(
      context: context,
      isScrollControlled: true,
      backgroundColor: AppColors.surface,
      builder: (sheet) => SafeArea(
        child: SingleChildScrollView(
          padding: const EdgeInsets.fromLTRB(Space.screen, 0, Space.screen, Space.screen),
          child: Column(
            mainAxisSize: MainAxisSize.min,
            crossAxisAlignment: CrossAxisAlignment.stretch,
            children: [
              Text(title, style: Theme.of(sheet).textTheme.titleLarge),
              const SizedBox(height: Space.xs),
              Text(message, style: const TextStyle(color: AppColors.textMuted, height: 1.4)),
              if (summary != null) ...[const SizedBox(height: Space.lg), summary],
              const SizedBox(height: Space.xl),
              PrimaryButton(
                label: 'Create free account',
                onPressed: () {
                  Navigator.pop(sheet);
                  context.push(Routes.register, extra: LoginPortal.owner);
                },
              ),
              const SizedBox(height: Space.md),
              PrimaryButton(
                label: 'Log in',
                secondary: true,
                onPressed: () {
                  Navigator.pop(sheet);
                  context.push(Routes.login);
                },
              ),
            ],
          ),
        ),
      ),
    );

/// Shows [child] to signed-in users and [visitor] to everyone else.
class MembersOnly extends ConsumerWidget {
  const MembersOnly({super.key, required this.child, required this.visitor});

  final Widget child;
  final Widget visitor;

  @override
  Widget build(BuildContext context, WidgetRef ref) => ref.watch(signedInProvider) ? child : visitor;
}

/// The Bookings tab before signing in.
class VisitorBookingsScreen extends StatelessWidget {
  const VisitorBookingsScreen({super.key});

  @override
  Widget build(BuildContext context) => Scaffold(
        appBar: AppBar(title: const Text('My bookings'), automaticallyImplyLeading: false),
        body: EmptyState(
          icon: PhosphorIconsRegular.calendarBlank,
          illustration: PetFriends.asset,
          title: 'Your bookings will be here',
          message: 'Log in to see your visits, or look around first. No account is needed to browse.',
          action: Wrap(
            alignment: WrapAlignment.center,
            spacing: Space.md,
            runSpacing: Space.sm,
            children: [
              ElevatedButton(onPressed: () => context.push(Routes.login), child: const Text('Log in')),
              OutlinedButton(onPressed: () => context.go(Routes.ownerExplore), child: const Text('Find a service')),
            ],
          ),
        ),
      );
}

/// The Profile tab before signing in.
class VisitorAccountScreen extends StatelessWidget {
  const VisitorAccountScreen({super.key});

  @override
  Widget build(BuildContext context) {
    void register(LoginPortal portal) => context.push(Routes.register, extra: portal);
    return Scaffold(
      appBar: AppBar(title: const Text('Account'), automaticallyImplyLeading: false),
      body: ListView(
        padding: const EdgeInsets.fromLTRB(Space.screen, Space.sm, Space.screen, Space.xl),
        children: [
          _JoinCard(
            photo: AppPhotos.category('daycare'),
            title: 'I have a pet',
            message: 'Book visits, get updates and keep your pet\'s details in one place.',
            button: PrimaryButton(label: 'Create free account', onPressed: () => register(LoginPortal.owner)),
          ),
          const SizedBox(height: Space.lg),
          _JoinCard(
            photo: AppPhotos.vetWithCat,
            title: 'I offer a service',
            message: 'Get bookings, set your prices and hours, and manage your customers.',
            button: PrimaryButton(
                label: 'Register my business', secondary: true, onPressed: () => register(LoginPortal.provider)),
          ),
          const SizedBox(height: Space.lg),
          Wrap(
            alignment: WrapAlignment.center,
            crossAxisAlignment: WrapCrossAlignment.center,
            children: [
              const Text('Have an account?', style: TextStyle(color: AppColors.textMuted)),
              TextButton(onPressed: () => context.push(Routes.login), child: const Text('Log in')),
            ],
          ),
          Wrap(
            alignment: WrapAlignment.center,
            children: [
              TextButton(onPressed: () => context.push(Routes.terms), child: const Text('Terms')),
              TextButton(onPressed: () => context.push(Routes.privacy), child: const Text('Privacy policy')),
            ],
          ),
          Center(
            child: TextButton.icon(
              onPressed: () => context.push(Routes.adminLogin),
              style: TextButton.styleFrom(foregroundColor: AppColors.textMuted),
              icon: const Icon(PhosphorIconsRegular.lockKey, size: 16),
              label: const Text('Admin console'),
            ),
          ),
        ],
      ),
    );
  }
}

class _JoinCard extends StatelessWidget {
  const _JoinCard({required this.photo, required this.title, required this.message, required this.button});

  final String photo;
  final String title;
  final String message;
  final Widget button;

  @override
  Widget build(BuildContext context) => AppCard(
        padding: EdgeInsets.zero,
        child: Column(
          crossAxisAlignment: CrossAxisAlignment.stretch,
          children: [
            ClipRRect(
              borderRadius: const BorderRadius.vertical(top: Radius.circular(Radii.lg)),
              child: SizedBox(height: 132, child: StockPhoto(photo)),
            ),
            Padding(
              padding: const EdgeInsets.all(Space.lg),
              child: Column(
                crossAxisAlignment: CrossAxisAlignment.stretch,
                children: [
                  Text(title, style: Theme.of(context).textTheme.titleMedium),
                  const SizedBox(height: Space.xs),
                  Text(message, style: const TextStyle(color: AppColors.textMuted, height: 1.4)),
                  const SizedBox(height: Space.lg),
                  button,
                ],
              ),
            ),
          ],
        ),
      );
}
