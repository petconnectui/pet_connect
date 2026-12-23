import 'package:supabase_flutter/supabase_flutter.dart';

import '../models/app_notification.dart';
import '../models/app_user.dart';
import '../models/booking.dart';
import '../models/chat_message.dart';
import '../models/expense.dart';
import '../models/pet.dart';
import '../models/pet_service.dart';
import '../models/provider_profile.dart';
import 'auth_service.dart';

/// Every database read and write lives here, so screens stay simple.
/// `watch...` methods return live streams (Supabase Realtime);
/// they update by themselves when the data changes.
class DatabaseService {
  SupabaseClient get _db => Supabase.instance.client;

  String get _uid => _db.auth.currentUser!.id;

  bool get _isVisitor => _db.auth.currentUser == null;

  // The database refuses phone, email, owner name and documents to visitors, so those are not asked for.
  static const _visitorColumns = 'id, business_name, category, description, address, lat, lng, rating, review_count, '
      'verified, accepting_bookings, open_time, close_time, starting_price, photo_url, logo_url, cover_url, gallery, '
      'pet_types, specialist_for, created_at';

  String get _providerColumns => _isVisitor ? _visitorColumns : '*';

  // ================================================================ Providers

  /// Only verified providers, best rated first.
  /// Live for signed-in users; visitors get the list once.
  Stream<List<ProviderProfile>> watchVerifiedProviders() {
    final verified = VerificationStatus.verified.name;
    final rows = _isVisitor
        ? Stream.fromFuture(_db.from('providers').select(_visitorColumns).eq('verified', verified))
        : _db.from('providers').stream(primaryKey: ['id']).eq('verified', verified);
    return rows.map((list) => list.map(ProviderProfile.fromMap).toList()..sort((a, b) => b.rating.compareTo(a.rating)));
  }

  Stream<ProviderProfile?> watchProvider(String providerId) {
    final rows = _isVisitor
        ? Stream.fromFuture(_db.from('providers').select(_visitorColumns).eq('id', providerId))
        : _db.from('providers').stream(primaryKey: ['id']).eq('id', providerId);
    return rows.map((list) => list.isEmpty ? null : ProviderProfile.fromMap(list.first));
  }

  /// The logged-in provider's own business (null until they register it).
  Stream<ProviderProfile?> watchMyProvider() => _db
      .from('providers')
      .stream(primaryKey: ['id'])
      .eq('user_id', _uid)
      .map((rows) => rows.isEmpty ? null : ProviderProfile.fromMap(rows.first));

  /// The database sets user_id, verified = pending and rating.
  Future<ProviderProfile> registerProvider(ProviderProfile provider) async {
    final row = await _db.from('providers').insert(provider.toMap()).select().single();
    return ProviderProfile.fromMap(row);
  }

  Future<void> updateProvider(String providerId, Map<String, dynamic> changes) =>
      _db.from('providers').update(changes).eq('id', providerId);

  Future<void> setAcceptingBookings(String providerId, bool value) =>
      updateProvider(providerId, {'accepting_bookings': value});

  Stream<List<ProviderProfile>> watchAllProviders() => _db
      .from('providers')
      .stream(primaryKey: ['id'])
      .order('created_at')
      .map((rows) => rows.map(ProviderProfile.fromMap).toList());

  /// Approved providers whose business name contains [text], best rated first.
  Future<List<ProviderProfile>> searchProviders(String text) async {
    final words = text.replaceAll(RegExp(r'[%_\\]'), '').trim();
    final rows = await _db
        .from('providers')
        .select(_providerColumns)
        .eq('verified', VerificationStatus.verified.name)
        .ilike('business_name', '%$words%')
        .order('rating', ascending: false)
        .limit(30);
    return rows.map(ProviderProfile.fromMap).toList();
  }

  Future<void> setProviderVerification(String providerId, VerificationStatus status) =>
      updateProvider(providerId, {'verified': status.name});

  // ================================================================ Services

  Stream<List<PetService>> watchServices(String providerId, {bool activeOnly = false}) {
    final rows = _isVisitor
        ? Stream.fromFuture(_db.from('services').select().eq('provider_id', providerId))
        : _db.from('services').stream(primaryKey: ['id']).eq('provider_id', providerId);
    return rows.map((list) {
      final services = list.map(PetService.fromMap).toList()..sort((a, b) => a.price.compareTo(b.price));
      return activeOnly ? services.where((s) => s.active).toList() : services;
    });
  }

  /// An empty id creates a new service.
  Future<void> saveService(PetService service) => service.id.isEmpty
      ? _db.from('services').insert(service.toMap())
      : _db.from('services').update(service.toMap()).eq('id', service.id);

  Future<void> deleteService(String serviceId) =>
      _deleteOne('services', serviceId, 'This service could not be deleted. Please try again.');

  // ================================================================ Slots

  /// And 20: slots of one provider on one day.
  Future<List<Map<String, dynamic>>> fetchSlots(String providerId, DateTime day) =>
      _db.from('slots').select('time, status').eq('provider_id', providerId).eq('date', Booking.dateOnly(day));

  Stream<List<Map<String, dynamic>>> watchSlots(String providerId) =>
      _db.from('slots').stream(primaryKey: ['id']).eq('provider_id', providerId);

  Future<void> addSlot(String providerId, DateTime day, String time) => _db.from('slots').upsert(
        {'provider_id': providerId, 'date': Booking.dateOnly(day), 'time': time, 'status': 'available'},
        onConflict: 'provider_id,date,time',
      );

  Future<void> deleteSlot(String slotId) =>
      _deleteOne('slots', slotId, 'This time could not be removed. Please try again.');

  // Supabase returns no error when Row Level Security skips a row, so check that one was really deleted.
  Future<void> _deleteOne(String table, String id, String failMessage) async {
    final deleted = await _db.from(table).delete().eq('id', id).select('id');
    if (deleted.isEmpty) throw AppException(failMessage);
  }

  // ================================================================ Pets

  Stream<List<Pet>> watchMyPets() => _db
      .from('pets')
      .stream(primaryKey: ['id'])
      .eq('owner_id', _uid)
      .order('created_at')
      .map((rows) => rows.map(Pet.fromMap).toList());

  Future<Pet> addPet(Pet pet) async {
    final row = await _db.from('pets').insert(pet.toMap()).select().single();
    return Pet.fromMap(row);
  }

  Future<void> updatePet(Pet pet) => _db.from('pets').update(pet.toMap()).eq('id', pet.id);

  Future<void> deletePet(String petId) => _deleteOne('pets', petId, 'This pet could not be removed. Please try again.');

  // ================================================================ Bookings

  // The database keeps time slots in step with bookings, refuses a time that is
  // already booked, and sets the price and names (migration 005).

  Future<Booking> createBooking(Booking booking) async {
    final row = await _db.from('bookings').insert(booking.toInsertMap()).select().single();
    return Booking.fromMap(row);
  }

  Stream<Booking?> watchBooking(String bookingId) => _db
      .from('bookings')
      .stream(primaryKey: ['id'])
      .eq('id', bookingId)
      .map((rows) => rows.isEmpty ? null : Booking.fromMap(rows.first));

  /// (QR scan / enter code). Accepts a booking id or a #PC- code.
  Future<Booking?> findBooking(String idOrCode) async {
    final value = idOrCode.trim();
    final isCode = value.toUpperCase().startsWith('#PC-') || value.toUpperCase().startsWith('PC-');
    final query = _db.from('bookings').select();
    final row = isCode
        ? await query.eq('code', value.startsWith('#') ? value.toUpperCase() : '#${value.toUpperCase()}').maybeSingle()
        : await query.eq('id', value).maybeSingle();
    return row == null ? null : Booking.fromMap(row);
  }

  Stream<List<Booking>> watchMyBookings() =>
      _watchBookings(_db.from('bookings').stream(primaryKey: ['id']).eq('owner_id', _uid));

  Stream<List<Booking>> watchProviderBookings(String providerId) =>
      _watchBookings(_db.from('bookings').stream(primaryKey: ['id']).eq('provider_id', providerId));

  Stream<List<Booking>> watchAllBookings() => _watchBookings(_db.from('bookings').stream(primaryKey: ['id']));

  Stream<List<Booking>> _watchBookings(Stream<List<Map<String, dynamic>>> stream) =>
      stream.map((rows) => rows.map(Booking.fromMap).toList()
        ..sort((a, b) => (b.createdAt ?? DateTime(2100)).compareTo(a.createdAt ?? DateTime(2100))));

  /// Accept / decline (18), check in and complete (21), cancel (15).
  Future<void> updateBookingStatus(Booking booking, BookingStatus status) =>
      _db.from('bookings').update({'status': status.value}).eq('id', booking.id);

  /// Owner picks a new date/time; goes back to pending.
  Future<void> rescheduleBooking(Booking booking, DateTime date, String time) => _db.from('bookings').update({
        'date': Booking.dateOnly(date),
        'time': time,
        'status': BookingStatus.pending.value,
      }).eq('id', booking.id);

  /// The owner says how late they will be (0 = on time).
  Future<void> answerVisit(String bookingId, int lateMinutes) =>
      _db.from('bookings').update({'late_minutes': lateMinutes}).eq('id', bookingId);

  // ================================================================ Expenses (the provider's own)

  Future<List<Expense>> fetchExpenses() async {
    final rows = await _db.from('expenses').select().order('date', ascending: false);
    return rows.map(Expense.fromMap).toList();
  }

  Future<void> addExpense(Expense e) => _db.from('expenses').insert({
        'type': e.type.name,
        'amount': e.amount,
        'date': Booking.dateOnly(e.date),
        'note': e.note,
        'repeats': e.repeats,
      });

  Future<void> stopRepeating(String expenseId) =>
      _db.from('expenses').update({'repeat_until': Booking.dateOnly(DateTime.now())}).eq('id', expenseId);

  Future<void> deleteExpense(String expenseId) =>
      _deleteOne('expenses', expenseId, 'This expense could not be deleted. Please try again.');

  // ================================================================ Reviews

  Future<void> addReview({
    required Booking booking,
    required int stars,
    String text = '',
  }) =>
      _db.from('reviews').insert({
        'booking_id': booking.id,
        'provider_id': booking.providerId,
        'stars': stars,
        'text': text,
      });

  // ================================================================ Users (admin)

  Stream<List<AppUser>> watchAllUsers() => _db
      .from('profiles')
      .stream(primaryKey: ['id'])
      .order('created_at')
      .map((rows) => rows.map(AppUser.fromMap).toList());

  Future<void> setUserStatus(String userId, String status) =>
      _db.from('profiles').update({'status': status}).eq('id', userId);

  // ================================================================ Chat

  /// Opens (or creates) the chat between an owner and a provider.
  Future<Chat> openChat({
    required String ownerId,
    required String ownerName,
    required String providerId,
    required String providerName,
  }) async {
    final row = await _db
        .from('chats')
        .upsert({
          'owner_id': ownerId,
          'owner_name': ownerName,
          'provider_id': providerId,
          'provider_name': providerName,
        }, onConflict: 'owner_id,provider_id')
        .select()
        .single();
    return Chat.fromMap(row);
  }

  Stream<Chat?> watchChat(String chatId) => _db
      .from('chats')
      .stream(primaryKey: ['id'])
      .eq('id', chatId)
      .map((rows) => rows.isEmpty ? null : Chat.fromMap(rows.first));

  /// List. Pass ownerId for an owner, providerId for a provider.
  Stream<List<Chat>> watchChats({String? ownerId, String? providerId}) {
    final base = _db.from('chats').stream(primaryKey: ['id']);
    final stream = ownerId != null ? base.eq('owner_id', ownerId) : base.eq('provider_id', providerId!);
    return stream.map((rows) => rows.map(Chat.fromMap).toList()
      ..sort((a, b) => (b.updatedAt ?? DateTime(0)).compareTo(a.updatedAt ?? DateTime(0))));
  }

  Stream<List<ChatMessage>> watchMessages(String chatId) => _db
      .from('messages')
      .stream(primaryKey: ['id'])
      .eq('chat_id', chatId)
      .order('sent_at', ascending: true)
      .map((rows) => rows.map(ChatMessage.fromMap).toList());

  Future<void> sendMessage(String chatId, String text) =>
      _db.from('messages').insert({'chat_id': chatId, 'text': text.trim()});

  // ================================================================ Notifications

  Stream<List<AppNotification>> watchMyNotifications() => _db
      .from('notifications')
      .stream(primaryKey: ['id'])
      .eq('user_id', _uid)
      .order('created_at', ascending: false)
      .limit(50)
      .map((rows) => rows.map(AppNotification.fromMap).toList());

  Future<void> markNotificationRead(String notificationId) =>
      _db.from('notifications').update({'is_read': true}).eq('id', notificationId);

  Future<void> markAllNotificationsRead() =>
      _db.from('notifications').update({'is_read': true}).eq('user_id', _uid).eq('is_read', false);
}
