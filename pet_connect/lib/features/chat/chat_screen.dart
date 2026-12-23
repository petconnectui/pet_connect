import 'package:flutter/material.dart';
import 'package:flutter_riverpod/flutter_riverpod.dart';
import 'package:url_launcher/url_launcher.dart';
import 'package:phosphor_flutter/phosphor_flutter.dart';

import '../../app/colors.dart';
import '../../core/utils/format.dart';
import '../../core/widgets/common.dart';
import '../../core/widgets/doodles.dart';
import '../../core/widgets/status_chip.dart';
import '../../models/app_user.dart';
import '../../models/chat_message.dart';
import '../../services/providers.dart';

final _chatProvider = StreamProvider.autoDispose.family<Chat?, String>(
  (ref, id) => ref.watch(databaseServiceProvider).watchChat(id),
);
final _messagesProvider = StreamProvider.autoDispose.family<List<ChatMessage>, String>(
  (ref, id) => ref.watch(databaseServiceProvider).watchMessages(id),
);

/// Chat between an owner and a provider. [id] = chat id.
class ChatScreen extends ConsumerStatefulWidget {
  const ChatScreen({super.key, this.id});

  final String? id;

  @override
  ConsumerState<ChatScreen> createState() => _ChatScreenState();
}

class _ChatScreenState extends ConsumerState<ChatScreen> {
  final _text = TextEditingController();
  final _scroll = ScrollController();
  bool _sending = false;

  @override
  void dispose() {
    _text.dispose();
    _scroll.dispose();
    super.dispose();
  }

  Future<void> _send() async {
    final text = _text.text.trim();
    if (text.isEmpty || _sending) return;
    setState(() => _sending = true);
    final ok = await runWithSnack(ref, context, () => ref.read(databaseServiceProvider).sendMessage(widget.id!, text));
    if (ok) _text.clear();
    if (mounted) setState(() => _sending = false);
  }

  @override
  Widget build(BuildContext context) {
    final chatId = widget.id ?? '';
    final chat = ref.watch(_chatProvider(chatId)).valueOrNull;
    final me = ref.watch(appUserProvider).valueOrNull;
    final messages = ref.watch(_messagesProvider(chatId));
    final iAmOwner = me?.role == UserRole.owner;
    final title = chat == null ? 'Chat' : (iAmOwner ? chat.providerName : chat.ownerName);

    // Latest booking between the two, pinned at the top.
    final bookings = iAmOwner
        ? ref.watch(myBookingsProvider).valueOrNull
        : (chat == null ? null : ref.watch(providerBookingsProvider(chat.providerId)).valueOrNull);
    final pinned = chat == null
        ? null
        : bookings?.where((b) => b.providerId == chat.providerId && b.ownerId == chat.ownerId).firstOrNull;

    ref.listen(_messagesProvider(chatId), (_, __) {
      WidgetsBinding.instance.addPostFrameCallback((_) {
        if (_scroll.hasClients) {
          _scroll.animateTo(_scroll.position.maxScrollExtent,
              duration: const Duration(milliseconds: 250), curve: Curves.easeOut);
        }
      });
    });

    final phone = iAmOwner && chat != null ? ref.watch(providerByIdProvider(chat.providerId)).valueOrNull?.phone : null;

    return Scaffold(
      appBar: AppBar(
        title: Text(title),
        actions: [
          if (phone != null && phone.isNotEmpty)
            IconButton(
              tooltip: 'Call $title',
              icon: const Icon(PhosphorIconsRegular.phone),
              onPressed: () => launchUrl(Uri(scheme: 'tel', path: phone.replaceAll(' ', ''))),
            ),
        ],
      ),
      body: Column(
        children: [
          if (pinned != null)
            Padding(
              padding: const EdgeInsets.fromLTRB(16, 8, 16, 0),
              child: AppCard(
                child: Row(
                  children: [
                    Expanded(
                      child: Column(
                        crossAxisAlignment: CrossAxisAlignment.start,
                        children: [
                          Text('Booking · ${pinned.serviceName}', style: const TextStyle(fontWeight: FontWeight.w700)),
                          Text('${Fmt.shortDate(pinned.date)} · ${pinned.time}',
                              style: const TextStyle(fontSize: 12, color: AppColors.textMuted)),
                        ],
                      ),
                    ),
                    StatusChip.booking(pinned.status),
                  ],
                ),
              ),
            ),
          Expanded(
            child: AsyncView(
              value: messages,
              onRetry: () => ref.invalidate(_messagesProvider(chatId)),
              builder: (list) => list.isEmpty
                  ? EmptyState(
                      icon: PhosphorIconsRegular.handWaving,
                      illustration: PetFriends.asset,
                      title: 'Start the conversation',
                      message: chat == null ? null : 'Send $title a message about a visit or a question.',
                    )
                  : ListView.builder(
                      controller: _scroll,
                      padding: const EdgeInsets.all(16),
                      itemCount: list.length,
                      itemBuilder: (_, i) {
                        final m = list[i];
                        final mine = m.senderId == me?.id;
                        final newDay = i == 0 ||
                            (m.sentAt != null &&
                                list[i - 1].sentAt != null &&
                                Fmt.day(m.sentAt!) != Fmt.day(list[i - 1].sentAt!));
                        return Column(
                          children: [
                            if (newDay && m.sentAt != null)
                              Padding(
                                padding: const EdgeInsets.symmetric(vertical: 8),
                                child: Text(
                                  Fmt.day(m.sentAt!) == Fmt.day(DateTime.now()) ? 'Today' : Fmt.shortDate(m.sentAt!),
                                  style: const TextStyle(fontSize: 12, color: AppColors.textMuted),
                                ),
                              ),
                            _Bubble(message: m, mine: mine),
                          ],
                        );
                      },
                    ),
            ),
          ),
          SafeArea(
            top: false,
            child: Padding(
              padding: const EdgeInsets.fromLTRB(16, 8, 16, 12),
              child: Row(
                children: [
                  Expanded(
                    child: TextField(
                      controller: _text,
                      minLines: 1,
                      maxLines: 4,
                      textInputAction: TextInputAction.send,
                      onSubmitted: (_) => _send(),
                      decoration: InputDecoration(
                        hintText: 'Type a message',
                        contentPadding: const EdgeInsets.symmetric(horizontal: 18, vertical: 12),
                        border: OutlineInputBorder(
                          borderRadius: BorderRadius.circular(Radii.lg),
                          borderSide: const BorderSide(color: AppColors.border),
                        ),
                        enabledBorder: OutlineInputBorder(
                          borderRadius: BorderRadius.circular(Radii.lg),
                          borderSide: const BorderSide(color: AppColors.border),
                        ),
                      ),
                    ),
                  ),
                  const SizedBox(width: 10),
                  Material(
                    color: AppColors.primary,
                    shape: const CircleBorder(),
                    child: IconButton(
                      tooltip: 'Send',
                      icon: const Icon(PhosphorIconsRegular.paperPlaneRight, color: AppColors.onPrimary),
                      onPressed: _sending ? null : _send,
                    ),
                  ),
                ],
              ),
            ),
          ),
        ],
      ),
    );
  }
}

class _Bubble extends StatelessWidget {
  const _Bubble({required this.message, required this.mine});

  final ChatMessage message;
  final bool mine;

  @override
  Widget build(BuildContext context) {
    return Align(
      alignment: mine ? Alignment.centerRight : Alignment.centerLeft,
      child: Container(
        constraints: BoxConstraints(maxWidth: (MediaQuery.sizeOf(context).width * 0.75).clamp(0, 480)),
        margin: const EdgeInsets.symmetric(vertical: 4),
        padding: const EdgeInsets.symmetric(horizontal: 14, vertical: 10),
        decoration: BoxDecoration(
          color: mine ? AppColors.primary : AppColors.surface,
          border: mine ? null : Border.all(color: AppColors.border),
          borderRadius: BorderRadius.only(
            topLeft: const Radius.circular(Radii.lg),
            topRight: const Radius.circular(Radii.lg),
            bottomLeft: Radius.circular(mine ? 16 : 4),
            bottomRight: Radius.circular(mine ? 4 : 16),
          ),
        ),
        child: Column(
          crossAxisAlignment: CrossAxisAlignment.end,
          children: [
            Text(message.text, style: TextStyle(color: mine ? AppColors.onPrimary : AppColors.text)),
            if (message.sentAt != null)
              Text(Fmt.hm(message.sentAt!),
                  style: TextStyle(fontSize: 11, color: mine ? AppColors.onPrimary : AppColors.textMuted)),
          ],
        ),
      ),
    );
  }
}
