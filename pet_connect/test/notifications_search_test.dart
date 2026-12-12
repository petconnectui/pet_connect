import 'package:flutter/material.dart';
import 'package:flutter_riverpod/flutter_riverpod.dart';
import 'package:flutter_test/flutter_test.dart';
import 'package:go_router/go_router.dart';
import 'package:pet_connect/app/colors.dart';
import 'package:pet_connect/app/routes.dart';
import 'package:pet_connect/app/theme.dart';
import 'package:pet_connect/core/widgets/notification_bell.dart';
import 'package:pet_connect/features/notifications/notifications_screen.dart';
import 'package:pet_connect/features/owner/owner_state.dart';
import 'package:pet_connect/features/owner/search_screen.dart';
import 'package:pet_connect/models/app_notification.dart';
import 'package:pet_connect/models/app_user.dart';
import 'package:pet_connect/models/provider_profile.dart';
import 'package:pet_connect/services/database_service.dart';
import 'package:pet_connect/services/providers.dart';

class _FakeDb extends DatabaseService {
  _FakeDb(this.notifications);

  List<AppNotification> notifications;
  final searches = <String>[];

  @override
  Stream<List<AppNotification>> watchMyNotifications() => Stream.value(notifications);

  @override
  Future<void> markNotificationRead(String notificationId) async {
    notifications = [for (final n in notifications) n.id == notificationId ? _read(n) : n];
  }

  @override
  Future<void> markAllNotificationsRead() async {
    notifications = [for (final n in notifications) _read(n)];
  }

  @override
  Future<List<ProviderProfile>> searchProviders(String text) async {
    searches.add(text);
    return [
      for (final name in ['Happy Paws Grooming', 'Paws & Claws Vet'])
        if (name.toLowerCase().contains(text.toLowerCase()))
          ProviderProfile(
              id: name.split(' ').first.toLowerCase(),
              userId: 'x',
              businessName: name,
              ownerName: '',
              category: 'grooming'),
    ];
  }

  AppNotification _read(AppNotification n) =>
      AppNotification(id: n.id, title: n.title, body: n.body, link: n.link, isRead: true, createdAt: n.createdAt);
}

AppNotification note(String id, {bool read = false, String link = Routes.ownerBookings}) =>
    AppNotification(id: id, title: 'Title $id', body: 'Body $id', link: link, isRead: read, createdAt: DateTime.now());

void main() {
  late _FakeDb db;

  Future<void> pump(WidgetTester tester, Widget home, {List<AppNotification> notifications = const []}) async {
    db = _FakeDb(notifications);
    GoRoute stub(String path) => GoRoute(path: path, builder: (_, __) => Scaffold(body: Text('at $path')));
    final router = GoRouter(routes: [
      GoRoute(path: '/', builder: (_, __) => Scaffold(body: home)),
      GoRoute(path: Routes.notifications, builder: (_, __) => const NotificationsScreen()),
      stub(Routes.ownerBookings),
      GoRoute(
          path: '/owner/provider/:id',
          builder: (_, state) => Scaffold(body: Text('profile ${state.pathParameters['id']}'))),
    ]);
    await tester.pumpWidget(ProviderScope(
      overrides: [
        databaseServiceProvider.overrideWithValue(db),
        appUserProvider.overrideWith(
            (ref) => Stream.value(const AppUser(id: 'u', name: 'Owner', email: 'o@example.com', role: UserRole.owner))),
        myLocationProvider.overrideWith((ref) async => null),
      ],
      child: MaterialApp.router(theme: AppTheme.light, routerConfig: router),
    ));
    await tester.pumpAndSettle();
  }

  final unreadDots = find.byWidgetPredicate((w) => w is CircleAvatar && w.backgroundColor == AppColors.primary);

  bool badgeShown(WidgetTester tester) => tester.widget<Badge>(find.byType(Badge)).isLabelVisible;

  group('notifications', () {
    testWidgets('the bell shows the real unread count, and no badge at zero', (tester) async {
      await pump(tester, const NotificationBell(), notifications: [note('1'), note('2'), note('3', read: true)]);
      expect(find.text('2'), findsOneWidget);
      expect(find.byTooltip('Notifications, 2 unread'), findsOneWidget);

      await pump(tester, const NotificationBell(), notifications: [note('1', read: true)]);
      expect(badgeShown(tester), isFalse);
      await pump(tester, const NotificationBell());
      expect(badgeShown(tester), isFalse);
    });

    testWidgets('opening one marks it read, updates the badge and opens its page', (tester) async {
      await pump(tester, const NotificationBell(), notifications: [note('1'), note('2')]);
      await tester.tap(find.byType(NotificationBell));
      await tester.pumpAndSettle();
      expect(find.text('Title 1'), findsOneWidget);
      expect(unreadDots, findsNWidgets(2));

      await tester.tap(find.text('Title 1'));
      await tester.pumpAndSettle();
      expect(find.text('at ${Routes.ownerBookings}'), findsOneWidget);
      expect(db.notifications.where((n) => !n.isRead).map((n) => n.id), ['2']);

      GoRouter.of(tester.element(find.text('at ${Routes.ownerBookings}'))).go('/');
      await tester.pumpAndSettle();
      expect(find.byTooltip('Notifications, 1 unread'), findsOneWidget);
      await tester.tap(find.byType(NotificationBell));
      await tester.pumpAndSettle();
      expect(unreadDots, findsOneWidget);
    });

    testWidgets('mark all read clears the badge', (tester) async {
      await pump(tester, const NotificationsScreen(), notifications: [note('1'), note('2')]);
      await tester.tap(find.text('Mark all read'));
      await tester.pumpAndSettle();
      expect(db.notifications.every((n) => n.isRead), isTrue);
      expect(find.text('Mark all read'), findsNothing);
      expect(unreadDots, findsNothing);
    });

    testWidgets('empty list explains what will appear', (tester) async {
      await pump(tester, const NotificationsScreen());
      expect(find.text('No notifications yet'), findsOneWidget);
    });
  });

  group('search', () {
    testWidgets('opens with the keyboard ready and waits for two letters', (tester) async {
      await pump(tester, const SearchScreen());
      expect(tester.widget<TextField>(find.byType(TextField)).autofocus, isTrue);
      await tester.enterText(find.byType(TextField), 'p');
      await tester.pumpAndSettle(const Duration(milliseconds: 400));
      expect(find.text('Search pet care'), findsOneWidget);
      expect(db.searches, isEmpty);
    });

    testWidgets('searches once after typing stops and opens a result', (tester) async {
      await pump(tester, const SearchScreen());
      for (final text in ['h', 'ha', 'hap', 'happy']) {
        await tester.enterText(find.byType(TextField), text);
        await tester.pump(const Duration(milliseconds: 100));
      }
      await tester.pumpAndSettle(const Duration(milliseconds: 400));
      expect(db.searches, ['happy']);
      expect(find.text('Happy Paws Grooming'), findsOneWidget);
      expect(find.text('Paws & Claws Vet'), findsNothing);

      await tester.tap(find.text('Happy Paws Grooming'));
      await tester.pumpAndSettle();
      expect(find.text('profile happy'), findsOneWidget);
    });

    testWidgets('shows an empty state and the clear button resets it', (tester) async {
      await pump(tester, const SearchScreen());
      await tester.enterText(find.byType(TextField), 'zebra');
      await tester.pumpAndSettle(const Duration(milliseconds: 400));
      expect(find.text('No providers found'), findsOneWidget);
      await tester.tap(find.byTooltip('Clear search'));
      await tester.pumpAndSettle();
      expect(find.text('Search pet care'), findsOneWidget);
      expect(tester.widget<TextField>(find.byType(TextField)).controller!.text, isEmpty);
    });
  });
}
