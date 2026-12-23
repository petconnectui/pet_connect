import 'package:flutter/foundation.dart';
import 'package:flutter_local_notifications/flutter_local_notifications.dart';
import 'package:flutter_riverpod/flutter_riverpod.dart';
import 'package:timezone/timezone.dart' as tz;

import '../core/utils/format.dart';
import '../models/booking.dart';

class VisitReminder {
  const VisitReminder({required this.at, required this.title, required this.body});

  final DateTime at;
  final String title;
  final String body;
}

/// One day, 2 hours and 30 minutes before each confirmed visit, skipping times that have passed.
List<VisitReminder> remindersFor(List<Booking> bookings, DateTime now) {
  final reminders = <VisitReminder>[];
  for (final b in bookings.where((b) => b.status == BookingStatus.accepted)) {
    void add(Duration before, String title, String body) {
      final at = b.startsAt.subtract(before);
      if (at.isAfter(now)) reminders.add(VisitReminder(at: at, title: title, body: body));
    }

    final visit = '${b.serviceName} at ${b.providerName}';
    add(const Duration(days: 1), 'Visit tomorrow at ${b.time}', '$visit. Need to change it? Please do it today.');
    add(const Duration(hours: 2), 'Your visit is in 2 hours', '$visit, ${b.time}. Open the app to say you are coming.');
    add(const Duration(minutes: 30), 'Your visit is in 30 minutes',
        '$visit, ${b.time}. Running late? Tell them in the app.');
  }
  return reminders..sort((a, b) => a.at.compareTo(b.at));
}

/// Reminders saved on the phone itself, so they appear even when the app is closed.
class ReminderService {
  final _plugin = FlutterLocalNotificationsPlugin();
  Future<void>? _ready;

  static bool get supported => !kIsWeb && defaultTargetPlatform == TargetPlatform.android;

  static const _details = NotificationDetails(
    android: AndroidNotificationDetails(
      'visit_reminders',
      'Visit reminders',
      channelDescription: 'Reminders before your booked visits',
      importance: Importance.high,
      priority: Priority.high,
    ),
  );

  Future<void> _init(VoidCallback onOpen) async {
    await _plugin.initialize(
      settings: const InitializationSettings(android: AndroidInitializationSettings('ic_notification')),
      onDidReceiveNotificationResponse: (_) => onOpen(),
    );
  }

  /// Replaces all saved reminders with [reminders].
  Future<void> replaceAll(List<VisitReminder> reminders, {required VoidCallback onOpen}) async {
    if (!supported) return;
    await (_ready ??= _init(onOpen));
    await _plugin.cancelAll();
    if (reminders.isEmpty) return;
    await _plugin
        .resolvePlatformSpecificImplementation<AndroidFlutterLocalNotificationsPlugin>()
        ?.requestNotificationsPermission();
    for (final (id, r) in reminders.indexed) {
      await _plugin.zonedSchedule(
        id: id,
        title: r.title,
        body: r.body,
        scheduledDate: tz.TZDateTime.from(r.at, tz.UTC),
        notificationDetails: _details,
        // Exact alarms need a special permission that Google Play limits to clock apps.
        androidScheduleMode: AndroidScheduleMode.inexactAllowWhileIdle,
      );
    }
  }
}

final reminderServiceProvider = Provider<ReminderService>((ref) => ReminderService());

/// "Today, 1:30 PM to 2:15 PM"
String visitTimeRange(Booking b) => '${b.time} to ${Fmt.hm(b.startsAt.add(Duration(minutes: b.durationMin)))}';
