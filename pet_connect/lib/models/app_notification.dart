/// A row in `notifications`. The database creates them when a booking or a business changes.
class AppNotification {
  const AppNotification({
    required this.id,
    required this.title,
    required this.body,
    required this.link,
    required this.isRead,
    this.createdAt,
  });

  final String id;
  final String title;
  final String body;
  final String link;
  final bool isRead;
  final DateTime? createdAt;

  factory AppNotification.fromMap(Map<String, dynamic> map) => AppNotification(
        id: map['id'] as String,
        title: (map['title'] as String?) ?? '',
        body: (map['body'] as String?) ?? '',
        link: (map['link'] as String?) ?? '',
        isRead: (map['is_read'] as bool?) ?? false,
        createdAt: DateTime.tryParse((map['created_at'] as String?) ?? ''),
      );
}
