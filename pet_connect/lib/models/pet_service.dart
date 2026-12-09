/// A row in `services`. Example: "Full grooming", Tk 1,500, 90 min, Most popular.
class PetService {
  const PetService({
    this.id = '',
    this.providerId = '',
    required this.name,
    required this.price,
    required this.durationMin,
    this.active = true,
    this.popular = false,
  });

  final String id; // empty for a new service
  final String providerId;
  final String name;
  final int price; // in Taka
  final int durationMin;
  final bool active;
  final bool popular;

  factory PetService.fromMap(Map<String, dynamic> map) => PetService(
        id: map['id'] as String,
        providerId: (map['provider_id'] as String?) ?? '',
        name: (map['name'] as String?) ?? '',
        price: (map['price'] as num?)?.toInt() ?? 0,
        durationMin: (map['duration_min'] as num?)?.toInt() ?? 30,
        active: (map['active'] as bool?) ?? true,
        popular: (map['popular'] as bool?) ?? false,
      );

  Map<String, dynamic> toMap() => {
        'provider_id': providerId,
        'name': name,
        'price': price,
        'duration_min': durationMin,
        'active': active,
        'popular': popular,
      };

  PetService copyWith({String? name, int? price, int? durationMin, bool? active, bool? popular}) =>
      PetService(
        id: id,
        providerId: providerId,
        name: name ?? this.name,
        price: price ?? this.price,
        durationMin: durationMin ?? this.durationMin,
        active: active ?? this.active,
        popular: popular ?? this.popular,
      );
}
