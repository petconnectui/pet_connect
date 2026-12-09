import 'package:flutter/material.dart';
import 'package:flutter_riverpod/flutter_riverpod.dart';
import 'package:go_router/go_router.dart';

import '../../app/colors.dart';
import '../../app/routes.dart';
import '../../core/widgets/common.dart';
import '../../core/widgets/playful.dart';
import '../../core/widgets/profile_widgets.dart';
import '../../models/booking.dart';
import '../../services/providers.dart';

/// Owner profile tab.
class OwnerProfileScreen extends ConsumerStatefulWidget {
  const OwnerProfileScreen({super.key, this.id});

  final String? id;

  @override
  ConsumerState<OwnerProfileScreen> createState() => _OwnerProfileScreenState();
}

class _OwnerProfileScreenState extends ConsumerState<OwnerProfileScreen> {
  bool _notifications = true;
  String? _busy; // 'photo' | 'cover'

  Future<void> _change(String what) async {
    final file = await pickPhoto(maxWidth: what == 'photo' ? 800 : 1600);
    if (file == null || !mounted) return;
    setState(() => _busy = what);
    await runWithSnack(ref, context, () async {
      final url = await ref.read(storageServiceProvider).uploadMedia(file, folder: what == 'photo' ? 'avatar' : 'cover');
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
                CoverBanner(url: user.coverUrl, height: 150, radius: 24, seed: 1),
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
                            onEdit: () => _busy == null ? _change('photo') : null,
                          ),
                  ),
                ),
              ],
            ),
          ),
          const SizedBox(height: 12),
          Center(
            child: Text(user.name.isEmpty ? 'Pet owner' : user.name,
                style: Theme.of(context).textTheme.titleLarge),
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
          SettingsTile(icon: Icons.edit_outlined, label: 'Edit profile', onTap: () => showEditProfile(context, user)),
          SettingsTile(icon: Icons.pets, label: 'My pets', onTap: () => context.push(Routes.myPets)),
          SettingsTile(
            icon: Icons.calendar_today_outlined,
            label: 'My bookings',
            onTap: () => context.go(Routes.ownerBookings),
          ),
          SettingsTile(
            icon: Icons.notifications_none,
            label: 'Notifications',
            trailing: Switch(
              value: _notifications,
              activeThumbColor: AppColors.primary,
              onChanged: (v) => setState(() => _notifications = v),
            ),
          ),
          SettingsTile(
            icon: Icons.logout,
            label: 'Log out',
            color: AppColors.danger,
            trailing: const SizedBox.shrink(),
            onTap: () => confirmLogout(context, ref),
          ),
        ],
      ),
    );
  }
}
