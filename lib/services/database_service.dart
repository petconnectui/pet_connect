import 'package:supabase_flutter/supabase_flutter.dart';

import '../models/app_user.dart';
import '../models/booking.dart';
import '../models/chat_message.dart';
import '../models/pet.dart';
import '../models/pet_service.dart';
import '../models/provider_profile.dart';

/// Every database read and write lives here, so screens stay simple.
/// `watch...` methods return live streams (Supabase Realtime);
/// they update by themselves when the data changes.
class DatabaseService {
  SupabaseClient get _db => Supabase.instance.client;

  String get _uid => _db.auth.currentUser!.id;

  // ================================================================ Providers

  /// Owner screens 06, 07, 10. Only verified providers, best rated first.
  Stream<List<ProviderProfile>> watchVerifiedProviders() => _db
      .from('providers')
      .stream(primaryKey: ['id'])
      .eq('verified', VerificationStatus.verified.name)
      .map((rows) => rows.map(ProviderProfile.fromMap).toList()
        ..sort((a, b) => b.rating.compareTo(a.rating)));

  Stream<ProviderProfile?> watchProvider(String providerId) => _db
      .from('providers')
      .stream(primaryKey: ['id'])
      .eq('id', providerId)
      .map((rows) => rows.isEmpty ? null : ProviderProfile.fromMap(rows.first));

  /// The logged-in provider's own business (null until screen 16 is done).
  Stream<ProviderProfile?> watchMyProvider() => _db
      .from('providers')
      .stream(primaryKey: ['id'])
      .eq('user_id', _uid)
      .map((rows) => rows.isEmpty ? null : ProviderProfile.fromMap(rows.first));

  /// Screen 16. The database sets user_id, verified = pending and rating.
  Future<ProviderProfile> registerProvider(ProviderProfile provider) async {
    final row = await _db.from('providers').insert(provider.toMap()).select().single();
    return ProviderProfile.fromMap(row);
  }

  /// Screens 20, 24: change some fields of a provider.
  Future<void> updateProvider(String providerId, Map<String, dynamic> changes) =>
      _db.from('providers').update(changes).eq('id', providerId);

  Future<void> setAcceptingBookings(String providerId, bool value) =>
      updateProvider(providerId, {'accepting_bookings': value});

  /// Admin screens 26, 27, 29: every provider.
  Stream<List<ProviderProfile>> watchAllProviders() => _db
      .from('providers')
      .stream(primaryKey: ['id'])
      .order('created_at')
      .map((rows) => rows.map(ProviderProfile.fromMap).toList());

  Future<void> setProviderVerification(String providerId, VerificationStatus status) =>
      updateProvider(providerId, {'verified': status.name});

  // ================================================================ Services

  /// Screens 08, 11 (activeOnly) and 19 (all). Cheapest first.
  Stream<List<PetService>> watchServices(String providerId, {bool activeOnly = false}) => _db
      .from('services')
      .stream(primaryKey: ['id'])
      .eq('provider_id', providerId)
      .map((rows) {
        final list = rows.map(PetService.fromMap).toList()
          ..sort((a, b) => a.price.compareTo(b.price));
        return activeOnly ? list.where((s) => s.active).toList() : list;
      });

  /// Screen 19. An empty id creates a new service.
  Future<void> saveService(PetService service) => service.id.isEmpty
      ? _db.from('services').insert(service.toMap())
      : _db.from('services').update(service.toMap()).eq('id', service.id);

  Future<void> deleteService(String serviceId) =>
      _db.from('services').delete().eq('id', serviceId);

  // ================================================================ Slots

  /// Screens 12 and 20: slots of one provider on one day.
  Future<List<Map<String, dynamic>>> fetchSlots(String providerId, DateTime day) => _db
      .from('slots')
      .select()
      .eq('provider_id', providerId)
      .eq('date', Booking.dateOnly(day));

  Stream<List<Map<String, dynamic>>> watchSlots(String providerId) =>
      _db.from('slots').stream(primaryKey: ['id']).eq('provider_id', providerId);

  /// Screen 20: add a custom slot.
  Future<void> addSlot(String providerId, DateTime day, String time) =>
      _db.from('slots').upsert(
        {'provider_id': providerId, 'date': Booking.dateOnly(day), 'time': time, 'status': 'available'},
        onConflict: 'provider_id,date,time',
      );

  Future<void> deleteSlot(String slotId) => _db.from('slots').delete().eq('id', slotId);

  Future<void> _setSlot(String providerId, DateTime day, String time, String status) =>
      _db.from('slots').upsert(
        {'provider_id': providerId, 'date': Booking.dateOnly(day), 'time': time, 'status': status},
        onConflict: 'provider_id,date,time',
      );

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

  Future<void> deletePet(String petId) => _db.from('pets').delete().eq('id', petId);

  // ================================================================ Bookings

  /// Screen 13 -> 14. Also marks the time slot as booked.
  Future<Booking> createBooking(Booking booking) async {
    final row = await _db.from('bookings').insert(booking.toInsertMap()).select().single();
    await _setSlot(booking.providerId, booking.date, booking.time, 'booked');
    return Booking.fromMap(row);
  }

  Stream<Booking?> watchBooking(String bookingId) => _db
      .from('bookings')
      .stream(primaryKey: ['id'])
      .eq('id', bookingId)
      .map((rows) => rows.isEmpty ? null : Booking.fromMap(rows.first));

  /// Screen 21 (QR scan / enter code). Accepts a booking id or a #PC- code.
  Future<Booking?> findBooking(String idOrCode) async {
    final value = idOrCode.trim();
    final isCode = value.toUpperCase().startsWith('#PC-') || value.toUpperCase().startsWith('PC-');
    final query = _db.from('bookings').select();
    final row = isCode
        ? await query
            .eq('code', value.startsWith('#') ? value.toUpperCase() : '#${value.toUpperCase()}')
            .maybeSingle()
        : await query.eq('id', value).maybeSingle();
    return row == null ? null : Booking.fromMap(row);
  }

  /// Screen 15 (owner). Newest first.
  Stream<List<Booking>> watchMyBookings() => _watchBookings(
      _db.from('bookings').stream(primaryKey: ['id']).eq('owner_id', _uid));

  /// Screens 17, 18, 22 (provider).
  Stream<List<Booking>> watchProviderBookings(String providerId) => _watchBookings(
      _db.from('bookings').stream(primaryKey: ['id']).eq('provider_id', providerId));

  /// Admin screens 26, 30.
  Stream<List<Booking>> watchAllBookings() =>
      _watchBookings(_db.from('bookings').stream(primaryKey: ['id']));

  Stream<List<Booking>> _watchBookings(Stream<List<Map<String, dynamic>>> stream) =>
      stream.map((rows) => rows.map(Booking.fromMap).toList()
        ..sort((a, b) => (b.createdAt ?? DateTime(2100)).compareTo(a.createdAt ?? DateTime(2100))));

  /// Accept / decline (18), check in and complete (21), cancel (15).
  /// Declining or cancelling frees the time slot again.
  Future<void> updateBookingStatus(Booking booking, BookingStatus status) async {
    await _db.from('bookings').update({'status': status.value}).eq('id', booking.id);
    if (status == BookingStatus.declined || status == BookingStatus.cancelled) {
      await _setSlot(booking.providerId, booking.date, booking.time, 'available');
    }
  }

  /// Screen 15: owner picks a new date/time; goes back to pending.
  Future<void> rescheduleBooking(Booking booking, DateTime date, String time) async {
    await _db.from('bookings').update({
      'date': Booking.dateOnly(date),
      'time': time,
      'status': BookingStatus.pending.value,
    }).eq('id', booking.id);
    await _setSlot(booking.providerId, booking.date, booking.time, 'available');
    await _setSlot(booking.providerId, date, time, 'booked');
  }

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

  /// Screen 28: 'active' or 'blocked'.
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

  /// Screen 23 list. Pass ownerId for an owner, providerId for a provider.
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
}
