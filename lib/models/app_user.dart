enum UserRole { owner, provider, admin }

/// A row in `profiles` (one per login). Created automatically on sign-up.
class AppUser {
  const AppUser({
    required this.id,
    required this.name,
    required this.email,
    this.phone = '',
    this.photoUrl,
    this.coverUrl,
    this.role,
    this.status = 'active',
    this.createdAt,
  });

  final String id;
  final String name;
  final String email;
  final String phone;
  final String? photoUrl;

  /// Profile banner picture.
  final String? coverUrl;

  /// null until the user picks a role on the Role selection screen.
  final UserRole? role;

  /// 'active' or 'blocked' (only admins can change this).
  final String status;
  final DateTime? createdAt;

  String get firstName => name.trim().isEmpty ? 'there' : name.trim().split(' ').first;
  String get initial => name.trim().isEmpty ? '?' : name.trim()[0].toUpperCase();
  bool get isBlocked => status == 'blocked';

  factory AppUser.fromMap(Map<String, dynamic> map) => AppUser(
        id: map['id'] as String,
        name: (map['name'] as String?) ?? '',
        email: (map['email'] as String?) ?? '',
        phone: (map['phone'] as String?) ?? '',
        photoUrl: map['photo_url'] as String?,
        coverUrl: map['cover_url'] as String?,
        role: UserRole.values.asNameMap()[map['role']],
        status: (map['status'] as String?) ?? 'active',
        createdAt: DateTime.tryParse((map['created_at'] as String?) ?? ''),
      );
}
