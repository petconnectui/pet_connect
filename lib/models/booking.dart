/// pending -> accepted -> checkedIn -> completed
///         -> declined            (provider says no)
/// any state before check-in -> cancelled
enum BookingStatus { pending, accepted, declined, checkedIn, completed, cancelled }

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

  bool get isUpcoming =>
      status == BookingStatus.pending ||
      status == BookingStatus.accepted ||
      status == BookingStatus.checkedIn;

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
