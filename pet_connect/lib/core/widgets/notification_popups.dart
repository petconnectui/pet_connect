import 'dart:async';

import 'package:flutter/material.dart';
import 'package:flutter/services.dart';
import 'package:flutter_riverpod/flutter_riverpod.dart';
import 'package:phosphor_flutter/phosphor_flutter.dart';

import '../../app/colors.dart';
import '../../app/router.dart';
import '../../features/notifications/notifications_screen.dart';
import '../../models/app_notification.dart';
import '../../services/providers.dart';
import '../utils/device_prefs.dart';

/// Shows a pop-up at the top of every screen when a new notification arrives.
class NotificationPopups extends ConsumerStatefulWidget {
  const NotificationPopups({super.key, required this.child});

  final Widget child;

  @override
  ConsumerState<NotificationPopups> createState() => _NotificationPopupsState();
}

class _NotificationPopupsState extends ConsumerState<NotificationPopups> {
  static const showFor = Duration(seconds: 6);

  String? _userId;
  Set<String>? _seen;
  final _queue = <AppNotification>[];
  AppNotification? _current;
  Timer? _timer;

  @override
  void dispose() {
    _timer?.cancel();
    super.dispose();
  }

  void _reset(String? userId) {
    _userId = userId;
    _seen = null;
    _queue.clear();
    _timer?.cancel();
    _current = null;
  }

  // Notifications that were already there when the app opened never pop up.
  void _onList(List<AppNotification> list) {
    final ids = {for (final n in list) n.id};
    if (_seen == null) {
      _seen = ids;
      return;
    }
    final fresh = list.where((n) => !n.isRead && !_seen!.contains(n.id)).toList().reversed;
    _seen!.addAll(ids);
    if (fresh.isEmpty || !ref.read(alertsEnabledProvider)) return;
    _queue.addAll(fresh);
    WidgetsBinding.instance.addPostFrameCallback((_) {
      if (mounted && _current == null) _showNext();
    });
  }

  void _showNext() {
    _timer?.cancel();
    if (!mounted) return;
    setState(() => _current = _queue.isEmpty ? null : _queue.removeAt(0));
    if (_current != null) {
      HapticFeedback.mediumImpact();
      _timer = Timer(showFor, _showNext);
    }
  }

  void _open(AppNotification n) {
    openNotification(ref, ref.read(routerProvider), n);
    _showNext();
  }

  @override
  Widget build(BuildContext context) {
    final userId = ref.watch(appUserProvider).valueOrNull?.id;
    if (userId != _userId) _reset(userId);
    ref.listen(myNotificationsProvider, (_, next) => next.whenData(_onList));
    ref.watch(alertsEnabledProvider);

    final n = _current;
    return Stack(
      children: [
        widget.child,
        Positioned(
          top: 0,
          left: 0,
          right: 0,
          child: SafeArea(
            bottom: false,
            child: Center(
              child: ConstrainedBox(
                constraints: const BoxConstraints(maxWidth: 520),
                child: AnimatedSwitcher(
                  duration: const Duration(milliseconds: 300),
                  child: n == null
                      ? const SizedBox.shrink()
                      : _PopupCard(
                          key: ValueKey(n.id),
                          notification: n,
                          more: _queue.length,
                          onOpen: () => _open(n),
                          onClose: _showNext,
                        ),
                ),
              ),
            ),
          ),
        ),
      ],
    );
  }
}

class _PopupCard extends StatelessWidget {
  const _PopupCard({
    super.key,
    required this.notification,
    required this.more,
    required this.onOpen,
    required this.onClose,
  });

  final AppNotification notification;
  final int more;
  final VoidCallback onOpen;
  final VoidCallback onClose;

  @override
  Widget build(BuildContext context) {
    return Padding(
      padding: const EdgeInsets.fromLTRB(12, 10, 12, 0),
      child: Dismissible(
        key: ValueKey('dismiss-${notification.id}'),
        direction: DismissDirection.up,
        onDismissed: (_) => onClose(),
        child: Material(
          color: AppColors.surface,
          elevation: 8,
          shadowColor: Colors.black.withValues(alpha: 0.18),
          shape: RoundedRectangleBorder(
            borderRadius: BorderRadius.circular(Radii.lg),
            side: const BorderSide(color: AppColors.border),
          ),
          clipBehavior: Clip.antiAlias,
          child: InkWell(
            onTap: onOpen,
            child: Padding(
              padding: const EdgeInsets.fromLTRB(14, 12, 6, 12),
              child: Row(
                children: [
                  Container(
                    width: 40,
                    height: 40,
                    decoration:
                        BoxDecoration(color: AppColors.primaryLight, borderRadius: BorderRadius.circular(Radii.md)),
                    child: const Icon(PhosphorIconsRegular.bellRinging, color: AppColors.primaryText, size: 20),
                  ),
                  const SizedBox(width: 12),
                  Expanded(
                    child: Column(
                      mainAxisSize: MainAxisSize.min,
                      crossAxisAlignment: CrossAxisAlignment.start,
                      children: [
                        Text(notification.title,
                            style: const TextStyle(fontWeight: FontWeight.w700, fontSize: 14, color: AppColors.text)),
                        const SizedBox(height: 2),
                        Text(notification.body,
                            maxLines: 2,
                            overflow: TextOverflow.ellipsis,
                            style: const TextStyle(fontSize: 13, color: AppColors.textMuted, height: 1.3)),
                        if (more > 0)
                          Padding(
                            padding: const EdgeInsets.only(top: 4),
                            child: Text('+$more more',
                                style: const TextStyle(
                                    fontSize: 11, fontWeight: FontWeight.w700, color: AppColors.textSubtle)),
                          ),
                      ],
                    ),
                  ),
                  IconButton(
                    tooltip: 'Close',
                    visualDensity: VisualDensity.compact,
                    onPressed: onClose,
                    icon: const Icon(PhosphorIconsRegular.x, size: 18, color: AppColors.textMuted),
                  ),
                ],
              ),
            ),
          ),
        ),
      ),
    );
  }
}
