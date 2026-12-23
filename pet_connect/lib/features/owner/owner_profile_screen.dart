import 'package:flutter/material.dart';
import 'package:flutter_riverpod/flutter_riverpod.dart';
import 'package:go_router/go_router.dart';
import 'package:phosphor_flutter/phosphor_flutter.dart';

import '../../app/colors.dart';
import '../../app/routes.dart';
import '../../core/utils/device_prefs.dart';
import '../../core/widgets/common.dart';
import '../../core/widgets/playful.dart';
import '../../core/widgets/profile_widgets.dart';
import '../../models/booking.dart';
import '../../services/providers.dart';

import 'owner_state.dart';

/// Owner profile tab.
class OwnerProfileScreen extends ConsumerStatefulWidget {
  const OwnerProfileScreen({super.key, this.id});

  final String? id;

  @override
  ConsumerState<OwnerProfileScreen> createState() => _OwnerProfileScreenState();
}

class _OwnerProfileScreenState extends ConsumerState<OwnerProfileScreen> {
  String? _busy; // 'photo' | 'cover'

  Future<void> _change(String what) async {
    final file = await pickPhoto(maxWidth: what == 'photo' ? 800 : 1600);
    if (file == null || !mounted) return;
    setState(() => _busy = what);
    await runWithSnack(ref, context, () async {
      final url =
          await ref.read(storageServiceProvider).uploadMedia(file, folder: what == 'photo' ? 'avatar' : 'cover');
      await ref.read(authServiceProvider).updateProfile(
            photoUrl: what == 'photo' ? url : null,
            coverUrl: what == 'cover' ? url : null,
          );
    }, success: what == 'photo' ? 'Photo updated' : 'Cover updated');
    if (mounted) setState(() => _busy = null);
  }

  @override
  Widget build(BuildContext context) {
    final user = ref.watch(appUserProvider).valueOrNull;
    final bookings = ref.watch(myBookingsProvider).valueOrNull ?? const <Booking>[];
    final pets = ref.watch(myPetsProvider).valueOrNull?.length ?? 0;
    final completed = bookings.where((b) => b.status == BookingStatus.completed).length;
    final upcoming = bookings.where((b) => b.isUpcoming).length;

    if (user == null) return const Scaffold(body: Center(child: CircularProgressIndicator()));

    return Scaffold(
      appBar: AppBar(title: const Text('Profile'), automaticallyImplyLeading: false),
      body: ListView(
        padding: const EdgeInsets.all(20),
        children: [
          SizedBox(
            height: 200,
            child: Stack(
              clipBehavior: Clip.none,
              children: [
                CoverBanner(
                  url: user.coverUrl,
                  height: 150,
                  radius: Radii.lg,
                  fallback: const ColoredBox(color: AppColors.lavender),
                ),
                if (_busy == 'cover')
                  const Positioned.fill(
                    bottom: 50,
                    child: Center(child: CircularProgressIndicator(color: Colors.white)),
                  ),
                Positioned(
                  top: 12,
                  right: 12,
                  child: EditBubble(
                    label: user.coverUrl == null ? 'Add cover' : 'Change cover',
                    onTap: () => _busy == null ? _change('cover') : null,
                  ),
                ),
                Positioned(
                  left: 0,
                  right: 0,
                  bottom: 0,
                  child: Center(
                    child: _busy == 'photo'
                        ? const SizedBox(width: 92, height: 92, child: Center(child: CircularProgressIndicator()))
                        : LogoBadge(
                            url: user.photoUrl,
                            name: user.name,
                            size: 92,
                            color: AppColors.blush,
                            onEdit: () => _busy == null ? _change('photo') : null,
                          ),
                  ),
                ),
              ],
            ),
          ),
          const SizedBox(height: 12),
          Center(
            child: Text(user.name.isEmpty ? 'Pet owner' : user.name, style: Theme.of(context).textTheme.titleLarge),
          ),
          Center(child: Text(user.email, style: const TextStyle(color: AppColors.textMuted))),
          if (user.phone.isNotEmpty)
            Center(child: Text(user.phone, style: const TextStyle(color: AppColors.textMuted))),
          const SizedBox(height: 20),
          Row(
            children: [
              Expanded(child: StatTile(value: '$pets', label: 'Pets')),
              const SizedBox(width: 10),
              Expanded(child: StatTile(value: '$upcoming', label: 'Upcoming')),
              const SizedBox(width: 10),
              Expanded(child: StatTile(value: '$completed', label: 'Completed')),
            ],
          ),
          const SizedBox(height: 20),
          SettingsGroup(
            children: [
              SettingsRow(
                icon: PhosphorIconsRegular.pencilSimple,
                label: 'Edit profile',
                onTap: () => showEditProfile(context, user),
              ),
              SettingsRow(
                icon: PhosphorIconsRegular.pawPrint,
                label: 'My pets',
                onTap: () => context.push(Routes.myPets),
              ),
              SettingsRow(
                icon: PhosphorIconsRegular.calendarBlank,
                label: 'My bookings',
                onTap: () => context.go(Routes.ownerBookings),
              ),
              SettingsRow(
                icon: PhosphorIconsRegular.calendarCheck,
                label: 'Visit record',
                onTap: () => context.push(Routes.visitRecord),
              ),
              SettingsRow(
                icon: PhosphorIconsRegular.heart,
                label: 'Favourites',
                onTap: () {
                  ref.read(providerFilterProvider.notifier).state = const ProviderFilter(favouritesOnly: true);
                  context.go(Routes.ownerExplore);
                },
              ),
              SettingsRow(
                icon: PhosphorIconsRegular.bell,
                label: 'Notifications',
                trailing: Switch(
                  value: ref.watch(alertsEnabledProvider),
                  onChanged: (v) => ref.read(alertsEnabledProvider.notifier).set(v),
                ),
              ),
            ],
          ),
          const SizedBox(height: Space.lg),
          const LegalAndAccountRows(),
          const SizedBox(height: Space.lg),
          SettingsGroup(
            children: [
              SettingsRow(
                icon: PhosphorIconsRegular.signOut,
                label: 'Log out',
                color: AppColors.danger,
                trailing: const SizedBox.shrink(),
                onTap: () => confirmLogout(context, ref),
              ),
            ],
          ),
        ],
      ),
    );
  }
}
