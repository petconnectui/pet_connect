import 'package:flutter/material.dart';
import 'package:flutter_riverpod/flutter_riverpod.dart';
import 'package:go_router/go_router.dart';

import '../../app/colors.dart';
import '../../app/routes.dart';
import '../../core/widgets/common.dart';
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
          Center(child: UserAvatar(user: user)),
          const SizedBox(height: 12),
          Center(
            child: Text(user.name.isEmpty ? 'Pet owner' : user.name,
                style: const TextStyle(fontSize: 20, fontWeight: FontWeight.w700)),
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
              activeColor: AppColors.primary,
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
