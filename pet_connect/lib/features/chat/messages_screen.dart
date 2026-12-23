import 'package:flutter/material.dart';
import 'package:flutter_riverpod/flutter_riverpod.dart';
import 'package:go_router/go_router.dart';
import 'package:phosphor_flutter/phosphor_flutter.dart';

import '../../app/colors.dart';
import '../../app/routes.dart';
import '../../core/utils/format.dart';
import '../../core/widgets/common.dart';
import '../../core/widgets/doodles.dart';
import '../../core/widgets/initial_avatar.dart';
import '../../models/chat_message.dart';
import '../../services/providers.dart';
import '../provider/provider_gate.dart';

final _providerChatsProvider = StreamProvider.autoDispose.family<List<Chat>, String>(
  (ref, providerId) => ref.watch(databaseServiceProvider).watchChats(providerId: providerId),
);

final _ownerChatsProvider = StreamProvider.autoDispose.family<List<Chat>, String>(
  (ref, ownerId) => ref.watch(databaseServiceProvider).watchChats(ownerId: ownerId),
);

/// The provider's conversations with pet owners.
class MessagesScreen extends ConsumerWidget {
  const MessagesScreen({super.key, this.id});

  final String? id;

  @override
  Widget build(BuildContext context, WidgetRef ref) {
    return Scaffold(
      appBar: AppBar(title: const Text('Messages')),
      body: ProviderGate(
        builder: (p) => _ChatList(
          chats: ref.watch(_providerChatsProvider(p.id)),
          onRetry: () => ref.invalidate(_providerChatsProvider(p.id)),
          nameOf: (c) => c.ownerName,
          empty: const EmptyState(
            icon: PhosphorIconsRegular.chatCircle,
            illustration: PetFriends.asset,
            title: 'No messages yet',
            message: 'When a pet owner messages you, it shows up here.',
          ),
        ),
      ),
    );
  }
}

/// The pet owner's conversations with service providers.
class OwnerMessagesScreen extends ConsumerWidget {
  const OwnerMessagesScreen({super.key});

  @override
  Widget build(BuildContext context, WidgetRef ref) {
    final userId = ref.watch(appUserProvider.select((user) => user.valueOrNull?.id));
    return Scaffold(
      appBar: AppBar(title: const Text('Messages')),
      body: userId == null
          ? const LoadingView()
          : _ChatList(
              chats: ref.watch(_ownerChatsProvider(userId)),
              onRetry: () => ref.invalidate(_ownerChatsProvider(userId)),
              nameOf: (c) => c.providerName,
              empty: EmptyState(
                icon: PhosphorIconsRegular.chatCircle,
                illustration: PetFriends.asset,
                title: 'No messages yet',
                message: 'Open a provider and tap Message to ask a question.',
                action: ElevatedButton(
                  onPressed: () => context.go(Routes.ownerExplore),
                  child: const Text('Find pet care'),
                ),
              ),
            ),
    );
  }
}

class _ChatList extends StatelessWidget {
  const _ChatList({required this.chats, required this.onRetry, required this.nameOf, required this.empty});

  final AsyncValue<List<Chat>> chats;
  final VoidCallback onRetry;

  /// The other person's name.
  final String Function(Chat) nameOf;
  final Widget empty;

  @override
  Widget build(BuildContext context) {
    return AsyncView(
      value: chats,
      onRetry: onRetry,
      builder: (chats) => chats.isEmpty
          ? empty
          : ListView.separated(
              padding: const EdgeInsets.fromLTRB(Space.screen, Space.sm, Space.screen, Space.xl),
              itemCount: chats.length,
              separatorBuilder: (_, __) => const SizedBox(height: 10),
              itemBuilder: (_, i) {
                final c = chats[i];
                final name = nameOf(c);
                return AppCard(
                  onTap: () => context.push(Routes.chat(c.id)),
                  child: Row(
                    children: [
                      InitialAvatar(name: name, size: 46),
                      const SizedBox(width: 12),
                      Expanded(
                        child: Column(
                          crossAxisAlignment: CrossAxisAlignment.start,
                          children: [
                            Text(name, style: const TextStyle(fontWeight: FontWeight.w700)),
                            Text(
                              c.lastMessage.isEmpty ? 'No messages yet' : c.lastMessage,
                              maxLines: 1,
                              overflow: TextOverflow.ellipsis,
                              style: const TextStyle(fontSize: 13, color: AppColors.textMuted),
                            ),
                          ],
                        ),
                      ),
                      Text(Fmt.chatTime(c.updatedAt), style: const TextStyle(fontSize: 11, color: AppColors.textMuted)),
                    ],
                  ),
                );
              },
            ),
    );
  }
}
