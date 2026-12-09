/// A row in `chats`: one conversation between an owner and a provider.
class Chat {
  const Chat({
    required this.id,
    required this.ownerId,
    required this.providerId,
    required this.ownerName,
    required this.providerName,
    this.lastMessage = '',
    this.updatedAt,
  });

  final String id;
  final String ownerId;
  final String providerId;
  final String ownerName;
  final String providerName;
  final String lastMessage;
  final DateTime? updatedAt;

  factory Chat.fromMap(Map<String, dynamic> map) => Chat(
        id: map['id'] as String,
        ownerId: (map['owner_id'] as String?) ?? '',
        providerId: (map['provider_id'] as String?) ?? '',
        ownerName: (map['owner_name'] as String?) ?? '',
        providerName: (map['provider_name'] as String?) ?? '',
        lastMessage: (map['last_message'] as String?) ?? '',
        updatedAt: DateTime.tryParse((map['updated_at'] as String?) ?? ''),
      );
}

/// A row in `messages`.
class ChatMessage {
  const ChatMessage({
    required this.id,
    required this.chatId,
    required this.senderId,
    required this.text,
    this.sentAt,
  });

  final String id;
  final String chatId;
  final String senderId;
  final String text;
  final DateTime? sentAt;

  factory ChatMessage.fromMap(Map<String, dynamic> map) => ChatMessage(
        id: map['id'] as String,
        chatId: (map['chat_id'] as String?) ?? '',
        senderId: (map['sender_id'] as String?) ?? '',
        text: (map['text'] as String?) ?? '',
        sentAt: DateTime.tryParse((map['sent_at'] as String?) ?? '')?.toLocal(),
      );
}
