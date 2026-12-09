/// A row in `pets`.
class Pet {
  const Pet({
    this.id = '',
    this.ownerId = '',
    required this.name,
    required this.breed,
    this.ageYears,
    this.photoUrl,
    this.notes,
  });

  final String id; // empty for a new pet
  final String ownerId;
  final String name;
  final String breed;
  final int? ageYears;
  final String? photoUrl;
  final String? notes;

  /// "Max (Golden Retriever)" - used on booking screens.
  String get label => breed.isEmpty ? name : '$name ($breed)';

  /// "Golden Retriever · 3 yrs"
  String get subtitle => [
        if (breed.isNotEmpty) breed,
        if (ageYears != null) '$ageYears ${ageYears == 1 ? 'yr' : 'yrs'}',
      ].join(' · ');

  factory Pet.fromMap(Map<String, dynamic> map) => Pet(
        id: map['id'] as String,
        ownerId: (map['owner_id'] as String?) ?? '',
        name: (map['name'] as String?) ?? '',
        breed: (map['breed'] as String?) ?? '',
        ageYears: (map['age_years'] as num?)?.toInt(),
        photoUrl: map['photo_url'] as String?,
        notes: map['notes'] as String?,
      );

  /// owner_id is filled in by the database (default auth.uid()).
  Map<String, dynamic> toMap() => {
        'name': name,
        'breed': breed,
        'age_years': ageYears,
        'photo_url': photoUrl,
        'notes': notes,
      };
}
