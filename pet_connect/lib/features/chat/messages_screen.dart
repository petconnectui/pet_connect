import 'package:flutter/material.dart';
import 'package:flutter_riverpod/flutter_riverpod.dart';
import 'package:go_router/go_router.dart';
import 'package:phosphor_flutter/phosphor_flutter.dart';

import '../../app/colors.dart';
import '../../app/routes.dart';
import '../../core/utils/format.dart';
import '../../core/widgets/common.dart';
import '../../core/widgets/initial_avatar.dart';
import '../../models/chat_message.dart';
import '../../services/providers.dart';
import '../provider/provider_gate.dart';

final _providerChatsProvider = StreamProvider.autoDispose.family<List<Chat>, String>(
  (ref, providerId) => ref.watch(databaseServiceProvider).watchChats(providerId: providerId),
);

/// Screen 23 (list): provider's conversations with pet owners.
class MessagesScreen extends ConsumerWidget {
  const MessagesScreen({super.key, this.id});

  final String? id;

  @override
  Widget build(BuildContext context, WidgetRef ref) {
    return Scaffold(
      appBar: AppBar(title: const Text('Messages'), automaticallyImplyLeading: false),
      body: ProviderGate(
        builder: (p) => AsyncView(
          value: ref.watch(_providerChatsProvider(p.id)),
          onRetry: () => ref.invalidate(_providerChatsProvider(p.id)),
          builder: (chats) => chats.isEmpty
              ? const EmptyState(
                  icon: PhosphorIconsRegular.chatCircle,
                  illustration: AppArt.noMessages,
                  title: 'No messages yet',
                  message: 'When a pet owner messages you, it shows up here.',
                )
              : ListView.separated(
                  padding: const EdgeInsets.fromLTRB(Space.screen, Space.sm, Space.screen, Space.xl),
                  itemCount: chats.length,
                  separatorBuilder: (_, __) => const SizedBox(height: 10),
                  itemBuilder: (_, i) {
                    final c = chats[i];
                    return AppCard(
                      onTap: () => context.push(Routes.chat(c.id)),
                      child: Row(
                        children: [
                          InitialAvatar(name: c.ownerName, size: 46),
                          const SizedBox(width: 12),
                          Expanded(
                            child: Column(
                              crossAxisAlignment: CrossAxisAlignment.start,
                              children: [
                                Text(c.ownerName, style: const TextStyle(fontWeight: FontWeight.w700)),
                                Text(
                                  c.lastMessage.isEmpty ? 'No messages yet' : c.lastMessage,
                                  maxLines: 1,
                                  overflow: TextOverflow.ellipsis,
                                  style: const TextStyle(fontSize: 13, color: AppColors.textMuted),
                                ),
                              ],
                            ),
                          ),
                          Text(Fmt.chatTime(c.updatedAt),
                              style: const TextStyle(fontSize: 11, color: AppColors.textMuted)),
                        ],
                      ),
                    );
                  },
                ),
        ),
      ),
    );
  }
}
