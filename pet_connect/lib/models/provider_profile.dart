import 'pet_type.dart';

enum VerificationStatus { pending, verified, suspended }

/// Service categories: chips on Find providers, cards on Filters.
class ProviderCategory {
  ProviderCategory._();
  static const grooming = 'grooming';
  static const vet = 'vet';
  static const sitting = 'sitting';
  static const daycare = 'daycare';
  static const walking = 'walking';
  static const training = 'training';
  static const all = [grooming, vet, sitting, daycare, walking, training];

  static String label(String c) => switch (c) {
        grooming => 'Grooming',
        vet => 'Vet',
        sitting => 'Sitting',
        daycare => 'Daycare',
        walking => 'Walking',
        training => 'Training',
        _ => c,
      };
}

/// A row in `providers`. [userId] is the provider's login (null for demo rows).
class ProviderProfile {
  const ProviderProfile({
    this.id = '',
    this.userId,
    required this.businessName,
    this.ownerName = '',
    this.category = ProviderCategory.grooming,
    this.address = '',
    this.phone = '',
    this.email = '',
    this.description = '',
    this.lat = 0,
    this.lng = 0,
    this.rating = 0,
    this.reviewCount = 0,
    this.verified = VerificationStatus.pending,
    this.acceptingBookings = true,
    this.openTime = '9:00 AM',
    this.closeTime = '7:00 PM',
    this.startingPrice = 0,
    this.photoUrl,
    this.logoUrl,
    this.coverUrl,
    this.gallery = const [],
    this.petTypes = const [],
    this.specialistFor = const [],
    this.documents = const {},
    this.createdAt,
  });

  final String id;
  final String? userId;
  final String businessName;
  final String ownerName;
  final String category;
  final String address;
  final String phone;
  final String email;
  final String description; // "Full grooming, bathing & spa"
  final double lat;
  final double lng;
  final double rating;
  final int reviewCount;
  final VerificationStatus verified;
  final bool acceptingBookings;
  final String openTime;
  final String closeTime;
  final int startingPrice; // "From Tk 350"
  final String? photoUrl;

  /// Round business logo (falls back to the first letter).
  final String? logoUrl;

  /// Wide banner on the business page (falls back to [photoUrl], then a pattern).
  final String? coverUrl;

  /// Extra photos the provider shows off (shop, happy pets...).
  final List<String> gallery;

  final List<PetType> petTypes;

  /// The [petTypes] this business specialises in.
  final List<PetType> specialistFor;

  /// Storage paths in the `documents` bucket: {'nid': path, 'trade_license': path, 'tin': path}
  final Map<String, String> documents;
  final DateTime? createdAt;

  bool get isVerified => verified == VerificationStatus.verified;
  bool get hasLocation => lat != 0 || lng != 0;
  String get hours => '$openTime - $closeTime';
  String? get bannerUrl => _nonEmpty(coverUrl) ?? _nonEmpty(photoUrl);
  String? get avatarUrl => _nonEmpty(logoUrl) ?? _nonEmpty(photoUrl);

  static String? _nonEmpty(String? s) => s == null || s.isEmpty ? null : s;

  factory ProviderProfile.fromMap(Map<String, dynamic> map) => ProviderProfile(
        id: map['id'] as String,
        userId: map['user_id'] as String?,
        businessName: (map['business_name'] as String?) ?? '',
        ownerName: (map['owner_name'] as String?) ?? '',
        category: (map['category'] as String?) ?? ProviderCategory.grooming,
        address: (map['address'] as String?) ?? '',
        phone: (map['phone'] as String?) ?? '',
        email: (map['email'] as String?) ?? '',
        description: (map['description'] as String?) ?? '',
        lat: (map['lat'] as num?)?.toDouble() ?? 0,
        lng: (map['lng'] as num?)?.toDouble() ?? 0,
        rating: (map['rating'] as num?)?.toDouble() ?? 0,
        reviewCount: (map['review_count'] as num?)?.toInt() ?? 0,
        verified: VerificationStatus.values.asNameMap()[map['verified']] ?? VerificationStatus.pending,
        acceptingBookings: (map['accepting_bookings'] as bool?) ?? true,
        openTime: (map['open_time'] as String?) ?? '9:00 AM',
        closeTime: (map['close_time'] as String?) ?? '7:00 PM',
        startingPrice: (map['starting_price'] as num?)?.toInt() ?? 0,
        photoUrl: map['photo_url'] as String?,
        logoUrl: map['logo_url'] as String?,
        coverUrl: map['cover_url'] as String?,
        gallery: ((map['gallery'] as List?) ?? const []).map((e) => e.toString()).toList(),
        petTypes: PetType.parseList(map['pet_types']),
        specialistFor: PetType.parseList(map['specialist_for']),
        documents: ((map['documents'] as Map?) ?? const {}).map((k, v) => MapEntry(k.toString(), v.toString())),
        createdAt: DateTime.tryParse((map['created_at'] as String?) ?? ''),
      );

  /// Fields a provider may write. verified/rating/user_id are set by the database.
  Map<String, dynamic> toMap() => {
        'business_name': businessName,
        'owner_name': ownerName,
        'category': category,
        'address': address,
        'phone': phone,
        'email': email,
        'description': description,
        'lat': lat,
        'lng': lng,
        'accepting_bookings': acceptingBookings,
        'open_time': openTime,
        'close_time': closeTime,
        'starting_price': startingPrice,
        'photo_url': photoUrl,
        'documents': documents,
        'pet_types': [for (final t in petTypes) t.name],
        'specialist_for': [for (final t in specialistFor) t.name],
      };
}
