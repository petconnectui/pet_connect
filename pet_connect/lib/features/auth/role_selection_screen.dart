import 'package:flutter/material.dart';
import 'package:flutter_riverpod/flutter_riverpod.dart';
import 'package:phosphor_flutter/phosphor_flutter.dart';

import '../../app/colors.dart';
import '../../core/widgets/app_logo.dart';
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
        child: Padding(
          padding: const EdgeInsets.fromLTRB(24, 8, 24, 16),
          child: Column(
            children: [
              const Text('How will you use PetConnect?',
                  textAlign: TextAlign.center,
                  style: TextStyle(fontSize: 22, fontWeight: FontWeight.w700)),
              const SizedBox(height: 4),
              const Text('Choose your account type', style: TextStyle(color: AppColors.textMuted)),
              const SizedBox(height: 20),
              _RoleCard(
                icon: PhosphorIconsRegular.pawPrint,
                title: 'Pet Owner',
                subtitle: 'Find and book trusted pet care',
                bullets: const [
                  'Book verified sitters, groomers and vets',
                  'Track health records and vaccines',
                  'Get live updates on your pet',
                ],
                selected: isOwner,
                onTap: () => setState(() => _role = UserRole.owner),
              ),
              const SizedBox(height: 14),
              _RoleCard(
                icon: PhosphorIconsRegular.scissors,
                title: 'Service Provider',
                subtitle: 'Offer your pet care services',
                bullets: const [
                  'List grooming, daycare and clinic services',
                  'Manage bookings and client profiles',
                  'Get paid securely',
                ],
                selected: !isOwner,
                onTap: () => setState(() => _role = UserRole.provider),
              ),
              const Spacer(),
              PrimaryButton(
                label: isOwner ? 'Continue as Pet Owner' : 'Continue as Service Provider',
                loading: _loading,
                onPressed: _continue,
              ),
              const SizedBox(height: 10),
              const Text('You can add another role later in Settings.',
                  style: TextStyle(fontSize: 12, color: AppColors.textMuted)),
            ],
          ),
        ),
      ),
    );
  }
}

class _RoleCard extends StatelessWidget {
  const _RoleCard({
    required this.icon,
    required this.title,
    required this.subtitle,
    required this.bullets,
    required this.selected,
    required this.onTap,
  });

  final IconData icon;
  final String title;
  final String subtitle;
  final List<String> bullets;
  final bool selected;
  final VoidCallback onTap;

  @override
  Widget build(BuildContext context) {
    return InkWell(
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
                Container(
                  width: 40,
                  height: 40,
                  decoration: BoxDecoration(
                    color: Colors.white,
                    borderRadius: BorderRadius.circular(10),
                    border: Border.all(color: AppColors.border),
                  ),
                  child: Icon(icon, color: AppColors.primaryText, size: 20),
                ),
                const SizedBox(width: 12),
                Expanded(
                  child: Column(
                    crossAxisAlignment: CrossAxisAlignment.start,
                    children: [
                      Text(title,
                          style: const TextStyle(fontSize: 16, fontWeight: FontWeight.w700)),
                      Text(subtitle,
                          style: const TextStyle(fontSize: 12, color: AppColors.textMuted)),
                    ],
                  ),
                ),
                Icon(
                  selected ? PhosphorIconsRegular.radioButton : PhosphorIconsRegular.circle,
                  color: selected ? AppColors.primary : AppColors.border,
                ),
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
                    Expanded(child: Text(b, style: const TextStyle(fontSize: 13))),
                  ],
                ),
              ),
          ],
        ),
      ),
    );
  }
}
