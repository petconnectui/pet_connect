/// pending -> accepted -> checkedIn -> completed
///         -> declined            (provider says no)
///         -> missed              (15 minutes after the start, set by the provider)
/// pending -> expired             (no answer before the start, set by the database)
/// any state before check-in -> cancelled
enum BookingStatus { pending, accepted, declined, checkedIn, completed, cancelled, missed, expired }

extension BookingStatusX on BookingStatus {
  /// Value stored in the database.
  String get value => switch (this) {
        BookingStatus.checkedIn => 'checked_in',
        _ => name,
      };

  /// Text shown on status chips.
  String get label => switch (this) {
        BookingStatus.pending => 'Pending',
        BookingStatus.accepted => 'Confirmed',
        BookingStatus.declined => 'Declined',
        BookingStatus.checkedIn => 'Checked in',
        BookingStatus.completed => 'Completed',
        BookingStatus.cancelled => 'Cancelled',
        BookingStatus.missed => 'Missed',
        BookingStatus.expired => 'Expired',
      };

  static BookingStatus parse(String? value) => switch (value) {
        'checked_in' => BookingStatus.checkedIn,
        _ => BookingStatus.values.asNameMap()[value] ?? BookingStatus.pending,
      };
}

/// A row in `bookings`. Names and prices are copied in so lists need one query.
class Booking {
  const Booking({
    this.id = '',
    this.code = '',
    this.ownerId = '',
    required this.ownerName,
    required this.providerId,
    required this.providerName,
    required this.petId,
    required this.petName,
    required this.serviceId,
    required this.serviceName,
    required this.price,
    required this.date,
    required this.time,
    this.note = '',
    this.status = BookingStatus.pending,
    this.payment = 'pay_at_salon',
    this.createdAt,
    this.durationMin = 30,
    this.lateMinutes,
    this.needsConfirmation = false,
  });

  final String id;
  final String code; // "#PC-10245", made by the database
  final String ownerId;
  final String ownerName;
  final String providerId;
  final String providerName;
  final String? petId;
  final String petName; // "Max (Golden Retriever)"
  final String? serviceId;
  final String serviceName;
  final int price;
  final DateTime date; // day only
  final String time; // "10:00 AM"
  final String note;
  final BookingStatus status;
  final String payment;
  final DateTime? createdAt;
  final int durationMin;

  /// The owner's answer for this visit: null = none, 0 = coming on time, 5, 10 or 15 minutes late.
  final int? lateMinutes;

  /// Asked of owners who missed 2 visits in the last 90 days.
  final bool needsConfirmation;

  /// The exact moment the visit starts. Times are always Bangladesh time (UTC+6), wherever the phone is.
  DateTime get startsAt {
    final m = RegExp(r'^\s*(\d{1,2}):(\d{2})\s*([AaPp])').firstMatch(time);
    final hour = m == null ? 0 : int.parse(m[1]!) % 12 + (m[3]!.toUpperCase() == 'P' ? 12 : 0);
    return DateTime.utc(date.year, date.month, date.day, hour - 6, m == null ? 0 : int.parse(m[2]!)).toLocal();
  }

  /// Until then a late customer keeps the visit.
  DateTime get lateLimit => startsAt.add(const Duration(minutes: 15));

  bool get isUpcoming =>
      status == BookingStatus.pending || status == BookingStatus.accepted || status == BookingStatus.checkedIn;

  bool get isToday {
    final now = DateTime.now();
    return date.year == now.year && date.month == now.month && date.day == now.day;
  }

  factory Booking.fromMap(Map<String, dynamic> map) => Booking(
        id: map['id'] as String,
        code: (map['code'] as String?) ?? '',
        ownerId: (map['owner_id'] as String?) ?? '',
        ownerName: (map['owner_name'] as String?) ?? '',
        providerId: (map['provider_id'] as String?) ?? '',
        providerName: (map['provider_name'] as String?) ?? '',
        petId: map['pet_id'] as String?,
        petName: (map['pet_name'] as String?) ?? '',
        serviceId: map['service_id'] as String?,
        serviceName: (map['service_name'] as String?) ?? '',
        price: (map['price'] as num?)?.toInt() ?? 0,
        date: DateTime.parse(map['date'] as String),
        time: (map['time'] as String?) ?? '',
        note: (map['note'] as String?) ?? '',
        status: BookingStatusX.parse(map['status'] as String?),
        payment: (map['payment'] as String?) ?? 'pay_at_salon',
        createdAt: DateTime.tryParse((map['created_at'] as String?) ?? ''),
        durationMin: (map['duration_min'] as num?)?.toInt() ?? 30,
        lateMinutes: (map['late_minutes'] as num?)?.toInt(),
        needsConfirmation: (map['needs_confirmation'] as bool?) ?? false,
      );

  Booking withStatus(BookingStatus newStatus) => Booking(
        id: id,
        code: code,
        ownerId: ownerId,
        ownerName: ownerName,
        providerId: providerId,
        providerName: providerName,
        petId: petId,
        petName: petName,
        serviceId: serviceId,
        serviceName: serviceName,
        price: price,
        date: date,
        time: time,
        note: note,
        status: newStatus,
        payment: payment,
        createdAt: createdAt,
        durationMin: durationMin,
        lateMinutes: lateMinutes,
        needsConfirmation: needsConfirmation,
      );

  /// For insert. id, code, owner_id, status and timestamps come from the database.
  Map<String, dynamic> toInsertMap() => {
        'owner_name': ownerName,
        'provider_id': providerId,
        'provider_name': providerName,
        'pet_id': petId,
        'pet_name': petName,
        'service_id': serviceId,
        'service_name': serviceName,
        'price': price,
        'date': dateOnly(date),
        'time': time,
        'note': note,
      };

  /// "2026-10-16"
  static String dateOnly(DateTime d) =>
      '${d.year.toString().padLeft(4, '0')}-${d.month.toString().padLeft(2, '0')}-${d.day.toString().padLeft(2, '0')}';
}
