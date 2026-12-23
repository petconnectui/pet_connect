import 'package:flutter/foundation.dart';
import 'package:flutter/material.dart';
import 'package:flutter_riverpod/flutter_riverpod.dart';

import '../../app/router.dart';
import '../../app/routes.dart';
import '../../models/app_user.dart';
import '../../models/booking.dart';
import '../../services/providers.dart';
import '../../services/reminder_service.dart';
import '../utils/device_prefs.dart';

/// Keeps the reminders on this phone in step with the pet owner's confirmed visits.
class ReminderSync extends ConsumerStatefulWidget {
  const ReminderSync({super.key, required this.child});

  final Widget child;

  @override
  ConsumerState<ReminderSync> createState() => _ReminderSyncState();
}

class _ReminderSyncState extends ConsumerState<ReminderSync> {
  List<String>? _saved;

  Future<void> _sync(List<Booking> bookings) async {
    final reminders = remindersFor(bookings, DateTime.now());
    final key = [for (final r in reminders) '${r.at} ${r.title} ${r.body}'];
    if (listEquals(key, _saved)) return;
    _saved = key;
    try {
      await ref
          .read(reminderServiceProvider)
          .replaceAll(reminders, onOpen: () => ref.read(routerProvider).go(Routes.ownerBookings));
    } catch (e) {
      _saved = null; // try again on the next change
      debugPrint('Reminders could not be saved: $e');
    }
  }

  @override
  Widget build(BuildContext context) {
    final user = ref.watch(appUserProvider);
    if (user.hasValue) {
      final wanted = user.value?.role == UserRole.owner && ref.watch(alertsEnabledProvider);
      final bookings = wanted ? ref.watch(myBookingsProvider).valueOrNull : const <Booking>[];
      if (bookings != null) WidgetsBinding.instance.addPostFrameCallback((_) => _sync(bookings));
    }
    return widget.child;
  }
}
