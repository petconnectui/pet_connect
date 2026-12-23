// The owner's and the provider's side of one conversation, on a fake live database.
import 'dart:async';

import 'package:flutter/material.dart';
import 'package:flutter_riverpod/flutter_riverpod.dart';
import 'package:flutter_test/flutter_test.dart';
import 'package:pet_connect/app/router.dart';
import 'package:pet_connect/app/routes.dart';
import 'package:pet_connect/app/theme.dart';
import 'package:pet_connect/features/owner/owner_state.dart';
import 'package:pet_connect/models/app_notification.dart';
import 'package:pet_connect/models/app_user.dart';
import 'package:pet_connect/models/booking.dart';
import 'package:pet_connect/models/chat_message.dart';
import 'package:pet_connect/models/pet.dart';
import 'package:pet_connect/models/provider_profile.dart';
import 'package:pet_connect/services/auth_service.dart';
import 'package:pet_connect/services/database_service.dart';
import 'package:pet_connect/services/providers.dart';
import 'package:shared_preferences/shared_preferences.dart';

const _owner = AppUser(id: 'o1', name: 'Test Owner', email: 'o@example.com', role: UserRole.owner);
const _provider = AppUser(id: 'u1', name: 'Test Provider', email: 'p@example.com', role: UserRole.provider);
const _salon = ProviderProfile(
    id: 'p1',
    userId: 'u1',
    businessName: 'Test Salon',
    ownerName: 'X',
    category: 'grooming',
    verified: VerificationStatus.verified);

class _FakeAuth extends AuthService {
  @override
  Stream<void> get onPasswordRecovery => const Stream.empty();
}

/// Keeps chats in memory and tells every listener about changes, like Supabase Realtime.
class _FakeDb extends DatabaseService {
  _FakeDb(this.me);

  final AppUser me;
  final messages = <ChatMessage>[];
  final _changes = StreamController<void>.broadcast();
  String? askedOwner, askedProvider;

  void add(String sender, String text) {
    messages.add(ChatMessage(
        id: '${messages.length}', chatId: 'c1', senderId: sender, text: text, sentAt: DateTime(2026, 12, 24, 10)));
    _changes.add(null);
  }

  Chat get _chat => Chat(
      id: 'c1',
      ownerId: 'o1',
      providerId: 'p1',
      ownerName: 'Test Owner',
      providerName: 'Test Salon',
      lastMessage: messages.isEmpty ? '' : messages.last.text,
      updatedAt: DateTime(2026, 12, 24, 10));

  Stream<T> _live<T>(T Function() read) async* {
    yield read();
    yield* _changes.stream.map((_) => read());
  }

  @override
  Stream<List<Chat>> watchChats({String? ownerId, String? providerId}) {
    askedOwner = ownerId;
    askedProvider = providerId;
    return _live(() => messages.isEmpty ? const [] : [_chat]);
  }

  @override
  Stream<Chat?> watchChat(String chatId) => _live(() => _chat);
  @override
  Stream<List<ChatMessage>> watchMessages(String chatId) => _live(() => [...messages]);
  @override
  Future<void> sendMessage(String chatId, String text) async => add(me.id, text);

  @override
  Stream<List<ProviderProfile>> watchVerifiedProviders() => Stream.value(const [_salon]);
  @override
  Stream<ProviderProfile?> watchProvider(String id) => Stream.value(_salon);
  @override
  Stream<ProviderProfile?> watchMyProvider() => Stream.value(_salon);
  @override
  Stream<List<Pet>> watchMyPets() => Stream.value(const []);
  @override
  Stream<List<Booking>> watchMyBookings() => Stream.value(const []);
  @override
  Stream<List<Booking>> watchProviderBookings(String providerId) => Stream.value(const []);
  @override
  Stream<List<AppNotification>> watchMyNotifications() => Stream.value(const []);
}

void main() {
  Future<_FakeDb> pump(WidgetTester tester, AppUser me, {String? open}) async {
    SharedPreferences.setMockInitialValues({});
    tester.view.devicePixelRatio = 1;
    tester.view.physicalSize = const Size(390, 2400);
    addTearDown(tester.view.reset);
    final db = _FakeDb(me);
    final container = ProviderContainer(overrides: [
      authServiceProvider.overrideWithValue(_FakeAuth()),
      databaseServiceProvider.overrideWithValue(db),
      appUserProvider.overrideWith((ref) => Stream.value(me)),
      myLocationProvider.overrideWith((ref) async => null),
    ]);
    addTearDown(container.dispose);
    final router = container.read(routerProvider);
    await tester.pumpWidget(UncontrolledProviderScope(
      container: container,
      child: MaterialApp.router(theme: AppTheme.light, routerConfig: router),
    ));
    await tester.pumpAndSettle();
    if (open != null) {
      unawaited(router.push(open));
      await tester.pumpAndSettle();
    }
    return db;
  }

  testWidgets('owner opens Messages from home, sees new chats live and answers', (tester) async {
    final db = await pump(tester, _owner);
    await tester.tap(find.text('Messages'));
    await tester.pumpAndSettle();
    expect(find.text('No messages yet'), findsOneWidget);
    expect((db.askedOwner, db.askedProvider), ('o1', null));

    db.add('u1', 'Your visit is confirmed');
    await tester.pumpAndSettle();
    expect(find.text('Test Salon'), findsOneWidget);
    await tester.tap(find.text('Your visit is confirmed'));
    await tester.pumpAndSettle();

    await tester.enterText(find.byType(TextField), 'Thank you');
    await tester.tap(find.byTooltip('Send'));
    await tester.pumpAndSettle();
    expect((db.messages.last.senderId, db.messages.last.text), ('o1', 'Thank you'));
    db.add('u1', 'See you soon');
    await tester.pumpAndSettle();
    expect(find.text('See you soon'), findsOneWidget);
  });

  testWidgets('provider still sees the owner name in the list', (tester) async {
    final db = await pump(tester, _provider, open: Routes.providerMessages);
    db.add('o1', 'Hello');
    await tester.pumpAndSettle();
    expect(find.text('Test Owner'), findsOneWidget);
    expect(find.text('Hello'), findsOneWidget);
    expect((db.askedOwner, db.askedProvider), (null, 'p1'));
  });
}
