import 'package:flutter/material.dart';
import 'package:flutter_riverpod/flutter_riverpod.dart';
import 'package:phosphor_flutter/phosphor_flutter.dart';

import '../../app/colors.dart';
import '../../core/widgets/app_logo.dart';
import '../../core/widgets/app_photos.dart';
import '../../core/widgets/choice_widgets.dart';
import '../../core/widgets/primary_button.dart';
import '../../models/app_user.dart';
import '../../services/auth_service.dart';
import '../../services/providers.dart';

/// Screen 05. Saves the role; the router then opens the owner home or the
/// provider dashboard (which links to Provider registration, screen 16).
class RoleSelectionScreen extends ConsumerStatefulWidget {
  const RoleSelectionScreen({super.key});

  @override
  ConsumerState<RoleSelectionScreen> createState() => _RoleSelectionScreenState();
}

class _RoleSelectionScreenState extends ConsumerState<RoleSelectionScreen> {
  UserRole _role = UserRole.owner;
  bool _loading = false;

  Future<void> _continue() async {
    final messenger = ScaffoldMessenger.of(context);
    setState(() => _loading = true);
    try {
      await ref.read(authServiceProvider).setRole(_role);
    } catch (e) {
      messenger.showSnackBar(SnackBar(content: Text(authErrorMessage(e))));
    } finally {
      if (mounted) setState(() => _loading = false);
    }
  }

  @override
  Widget build(BuildContext context) {
    final isOwner = _role == UserRole.owner;
    return Scaffold(
      appBar: AppBar(
        leading: IconButton(
          icon: const Icon(PhosphorIconsRegular.arrowLeft),
          tooltip: 'Log out',
          onPressed: () => ref.read(authServiceProvider).signOut(),
        ),
        title: const AppLogo(size: 30, showName: true, nameSize: 17),
      ),
      body: SafeArea(
        child: SingleChildScrollView(
          padding: const EdgeInsets.fromLTRB(Space.xl, Space.sm, Space.xl, Space.lg),
          child: Column(
            crossAxisAlignment: CrossAxisAlignment.start,
            children: [
              Text('How will you use PetConnect?', style: Theme.of(context).textTheme.headlineMedium),
              const SizedBox(height: Space.xs),
              const Text('This sets up your home screen and tools.', style: TextStyle(color: AppColors.textMuted)),
              const SizedBox(height: Space.xl),
              _RoleCard(
                photo: AppPhotos.goldenRetriever,
                title: 'Pet owner',
                subtitle: 'Find and book trusted pet care',
                bullets: const [
                  'Book verified groomers, vets and sitters',
                  'Keep a profile for each pet',
                  'Get an alert when a booking changes',
                ],
                selected: isOwner,
                onTap: () => setState(() => _role = UserRole.owner),
              ),
              const SizedBox(height: Space.lg),
              _RoleCard(
                photo: AppPhotos.groomer,
                title: 'Service provider',
                subtitle: 'Offer your pet care services',
                bullets: const [
                  'List your services, prices and hours',
                  'Accept bookings and check pets in by QR code',
                  'Message owners and see your customers',
                ],
                selected: !isOwner,
                onTap: () => setState(() => _role = UserRole.provider),
              ),
            ],
          ),
        ),
      ),
      bottomNavigationBar: SafeArea(
        child: Padding(
          padding: const EdgeInsets.fromLTRB(Space.xl, Space.sm, Space.xl, Space.lg),
          child: PrimaryButton(
            label: isOwner ? 'Continue as pet owner' : 'Continue as service provider',
            loading: _loading,
            onPressed: _continue,
          ),
        ),
      ),
    );
  }
}

class _RoleCard extends StatelessWidget {
  const _RoleCard({
    required this.photo,
    required this.title,
    required this.subtitle,
    required this.bullets,
    required this.selected,
    required this.onTap,
  });

  final String photo;
  final String title;
  final String subtitle;
  final List<String> bullets;
  final bool selected;
  final VoidCallback onTap;

  @override
  Widget build(BuildContext context) {
    return Semantics(
      button: true,
      selected: selected,
      child: InkWell(
        onTap: onTap,
        borderRadius: BorderRadius.circular(Radii.lg),
        child: AnimatedContainer(
          duration: const Duration(milliseconds: 180),
          padding: const EdgeInsets.all(16),
          decoration: BoxDecoration(
            color: selected ? AppColors.primaryLight : AppColors.surface,
            borderRadius: BorderRadius.circular(Radii.lg),
            border: Border.all(
              color: selected ? AppColors.primary : AppColors.border,
              width: selected ? 1.6 : 1,
            ),
          ),
          child: Column(
            crossAxisAlignment: CrossAxisAlignment.start,
            children: [
              Row(
                children: [
                  ClipRRect(
                    borderRadius: BorderRadius.circular(Radii.md),
                    child: SizedBox(width: 64, height: 64, child: StockPhoto(photo)),
                  ),
                  const SizedBox(width: 12),
                  Expanded(
                    child: Column(
                      crossAxisAlignment: CrossAxisAlignment.start,
                      children: [
                        Text(title, style: const TextStyle(fontSize: 17, fontWeight: FontWeight.w600)),
                        Text(subtitle, style: const TextStyle(fontSize: 13, color: AppColors.textMuted)),
                      ],
                    ),
                  ),
                  RadioMark(selected: selected),
                ],
              ),
              const SizedBox(height: 12),
              for (final b in bullets)
                Padding(
                  padding: const EdgeInsets.only(top: 6),
                  child: Row(
                    children: [
                      const Icon(PhosphorIconsRegular.check, size: 16, color: AppColors.primaryText),
                      const SizedBox(width: 8),
                      Expanded(child: Text(b, style: const TextStyle(fontSize: 14))),
                    ],
                  ),
                ),
            ],
          ),
        ),
      ),
    );
  }
}
