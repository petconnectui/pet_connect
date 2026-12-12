import 'package:flutter/material.dart';
import 'package:flutter_riverpod/flutter_riverpod.dart';
import 'package:go_router/go_router.dart';
import 'package:phosphor_flutter/phosphor_flutter.dart';

import '../../app/colors.dart';
import '../../app/routes.dart';
import '../../core/utils/format.dart';
import '../../core/widgets/common.dart';
import '../../models/app_notification.dart';
import '../../services/providers.dart';

/// Marks the notification as read in Supabase, then opens the page it is about.
Future<void> openNotification(WidgetRef ref, GoRouter router, AppNotification notification) async {
  if (!notification.isRead) {
    try {
      await ref.read(databaseServiceProvider).markNotificationRead(notification.id);
      ref.invalidate(myNotificationsProvider);
    } catch (_) {
      // Opening the page still helps; the notification stays unread and can be opened again.
    }
  }
  final link = notification.link;
  if (link.isEmpty) return;
  Routes.tabPaths.contains(link) ? router.go(link) : router.push(link);
}

class NotificationsScreen extends ConsumerWidget {
  const NotificationsScreen({super.key});

  Future<void> _markAllRead(BuildContext context, WidgetRef ref) async {
    final ok = await runWithSnack(ref, context, () => ref.read(databaseServiceProvider).markAllNotificationsRead());
    if (ok) ref.invalidate(myNotificationsProvider);
  }

  @override
  Widget build(BuildContext context, WidgetRef ref) {
    final notifications = ref.watch(myNotificationsProvider);
    final unread = ref.watch(unreadCountProvider);

    return Scaffold(
      appBar: AppBar(
        title: const Text('Notifications'),
        actions: [
          if (unread > 0) TextButton(onPressed: () => _markAllRead(context, ref), child: const Text('Mark all read')),
        ],
      ),
      body: AsyncView(
        value: notifications,
        onRetry: () => ref.invalidate(myNotificationsProvider),
        builder: (list) => list.isEmpty
            ? const EmptyState(
                icon: PhosphorIconsRegular.bell,
                title: 'No notifications yet',
                message: 'Booking updates will show up here.',
              )
            : ListView.separated(
                padding: const EdgeInsets.fromLTRB(Space.screen, Space.sm, Space.screen, Space.xl),
                itemCount: list.length,
                separatorBuilder: (_, __) => const SizedBox(height: Space.sm),
                itemBuilder: (context, i) => _NotificationTile(
                  notification: list[i],
                  onTap: () => openNotification(ref, GoRouter.of(context), list[i]),
                ),
              ),
      ),
    );
  }
}

class _NotificationTile extends StatelessWidget {
  const _NotificationTile({required this.notification, required this.onTap});

  final AppNotification notification;
  final VoidCallback onTap;

  @override
  Widget build(BuildContext context) {
    final n = notification;
    return Semantics(
      label: n.isRead ? null : 'Unread',
      child: AppCard(
        onTap: onTap,
        color: n.isRead ? AppColors.surface : AppColors.primaryLight,
        borderColor: n.isRead ? AppColors.border : AppColors.primaryLight,
        child: Row(
          crossAxisAlignment: CrossAxisAlignment.start,
          children: [
            Padding(
              padding: const EdgeInsets.only(top: 6, right: Space.md),
              child: CircleAvatar(radius: 4, backgroundColor: n.isRead ? Colors.transparent : AppColors.primary),
            ),
            Expanded(
              child: Column(
                crossAxisAlignment: CrossAxisAlignment.start,
                children: [
                  Row(
                    children: [
                      Expanded(
                        child:
                            Text(n.title, style: TextStyle(fontWeight: n.isRead ? FontWeight.w500 : FontWeight.w700)),
                      ),
                      Text(Fmt.chatTime(n.createdAt), style: const TextStyle(fontSize: 12, color: AppColors.textMuted)),
                    ],
                  ),
                  if (n.body.isNotEmpty) ...[
                    const SizedBox(height: 2),
                    Text(n.body, style: const TextStyle(fontSize: 14, color: AppColors.textMuted, height: 1.35)),
                  ],
                ],
              ),
            ),
          ],
        ),
      ),
    );
  }
}
