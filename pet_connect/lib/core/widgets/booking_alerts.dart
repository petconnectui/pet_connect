import 'dart:async';

import 'package:flutter/material.dart';
import 'package:flutter/services.dart';
import 'package:flutter_riverpod/flutter_riverpod.dart';
import 'package:phosphor_flutter/phosphor_flutter.dart';

import '../../app/colors.dart';
import '../../app/router.dart';
import '../../app/routes.dart';
import '../../models/app_user.dart';
import '../../models/booking.dart';
import '../../services/providers.dart';
import '../utils/device_prefs.dart';
import '../utils/format.dart';

/// One pop-up message about a booking.
class BookingAlert {
  const BookingAlert({
    required this.bookingId,
    required this.title,
    required this.message,
    required this.icon,
    required this.color,
    required this.route,
    this.action = 'View',
  });

  final String bookingId;
  final String title;
  final String message;
  final IconData icon;
  final Color color;

  /// Where "View" goes.
  final String route;
  final String action;
}

/// Compares the booking list before and after a live update and returns the
/// pop-ups to show. Only the OTHER person's actions make a pop-up:
/// - provider: new booking request, cancelled by the owner, rescheduled
/// - owner:    confirmed, declined, checked in, completed
/// [before] is null on the first load, which never makes pop-ups.
List<BookingAlert> bookingAlertsFor({
  required Map<String, Booking>? before,
  required List<Booking> now,
  required bool asProvider,
}) {
  if (before == null) return const [];
  final out = <BookingAlert>[];
  for (final b in now) {
    final old = before[b.id];
    final when = '${Fmt.shortDate(b.date)} at ${b.time}';
    if (asProvider) {
      const route = Routes.providerBookings;
      if (old == null && b.status == BookingStatus.pending) {
        out.add(BookingAlert(
          bookingId: b.id,
          title: 'New booking request',
          message: '${_name(b.ownerName, 'A pet owner')} booked ${b.serviceName}'
              '${b.petName.isEmpty ? '' : ' for ${b.petName}'} · $when',
          icon: PhosphorIconsRegular.bellRinging,
          color: AppColors.accent,
          route: route,
          action: 'Review',
        ));
      } else if (old != null && old.status != b.status && b.status == BookingStatus.cancelled) {
        out.add(BookingAlert(
          bookingId: b.id,
          title: 'Booking cancelled',
          message: '${_name(b.ownerName, 'The pet owner')} cancelled ${b.serviceName} · $when',
          icon: PhosphorIconsRegular.calendarX,
          color: AppColors.danger,
          route: route,
        ));
      } else if (old != null &&
          // A moved booking goes back to pending, also when it was already accepted.
          (old.status == b.status || b.status == BookingStatus.pending) &&
          (old.date != b.date || old.time != b.time)) {
        out.add(BookingAlert(
          bookingId: b.id,
          title: 'Booking rescheduled',
          message: '${_name(b.ownerName, 'The pet owner')} moved ${b.serviceName} to $when',
          icon: PhosphorIconsRegular.arrowsClockwise,
          color: AppColors.info,
          route: route,
        ));
      }
    } else {
      if (old == null || old.status == b.status) continue;
      const route = Routes.ownerBookings;
      final who = _name(b.providerName, 'Your provider');
      final alert = switch (b.status) {
        BookingStatus.accepted => BookingAlert(
            bookingId: b.id,
            title: 'Booking confirmed',
            message: '$who confirmed ${b.serviceName} · $when',
            icon: PhosphorIconsRegular.checkCircle,
            color: AppColors.success,
            route: route,
          ),
        BookingStatus.declined => BookingAlert(
            bookingId: b.id,
            title: 'Booking declined',
            message: '$who can\'t take ${b.serviceName} on ${Fmt.shortDate(b.date)}. Try another time.',
            icon: PhosphorIconsRegular.xCircle,
            color: AppColors.danger,
            route: Routes.ownerExplore,
            action: 'Find another',
          ),
        BookingStatus.checkedIn => BookingAlert(
            bookingId: b.id,
            title: 'Checked in',
            message: '${b.petName.isEmpty ? 'Your pet' : b.petName} is checked in at $who.',
            icon: PhosphorIconsRegular.qrCode,
            color: AppColors.primaryText,
            route: route,
          ),
        BookingStatus.completed => BookingAlert(
            bookingId: b.id,
            title: 'Service completed',
            message: '${b.serviceName} is complete. How was $who? Leave a review.',
            icon: PhosphorIconsRegular.star,
            color: AppColors.accent,
            route: route,
            action: 'Review',
          ),
        _ => null,
      };
      if (alert != null) out.add(alert);
    }
  }
  return out;
}

String _name(String n, String fallback) => n.trim().isEmpty ? fallback : n.trim();

/// Wraps the whole app and shows booking pop-ups at the top of the screen,
/// on any page, as soon as a booking changes (Supabase realtime).
class BookingAlerts extends ConsumerStatefulWidget {
  const BookingAlerts({super.key, required this.child});

  final Widget child;

  @override
  ConsumerState<BookingAlerts> createState() => _BookingAlertsState();
}

class _BookingAlertsState extends ConsumerState<BookingAlerts> {
  static const showFor = Duration(seconds: 6);

  String? _userId;
  Map<String, Booking>? _seen;
  final _queue = <BookingAlert>[];
  BookingAlert? _current;
  Timer? _timer;

  @override
  void dispose() {
    _timer?.cancel();
    super.dispose();
  }

  /// Remember bookings that were already there when the app opened (no pop-ups for them).
  void _seed(List<Booking>? list) {
    if (_seen == null && list != null) _seen = {for (final b in list) b.id: b};
  }

  void _onBookings(List<Booking> list, {required bool asProvider}) {
    final alerts = bookingAlertsFor(before: _seen, now: list, asProvider: asProvider);
    _seen = {for (final b in list) b.id: b};
    if (alerts.isEmpty || !ref.read(alertsEnabledProvider)) return;
    _queue.addAll(alerts);
    // Show after this frame (this can be called while the widget is building).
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

  void _open(BookingAlert a) {
    ref.read(routerProvider).go(a.route);
    _showNext();
  }

  void _reset(String? uid) {
    _userId = uid;
    _seen = null;
    _queue.clear();
    _timer?.cancel();
    _current = null;
  }

  @override
  Widget build(BuildContext context) {
    final user = ref.watch(appUserProvider).valueOrNull;
    if (user?.id != _userId) _reset(user?.id);

    if (user?.role == UserRole.owner) {
      ref.listen(myBookingsProvider, (_, next) => next.whenData((l) => _onBookings(l, asProvider: false)));
      _seed(ref.read(myBookingsProvider).valueOrNull);
    } else if (user?.role == UserRole.provider) {
      final providerId = ref.watch(myProviderProvider).valueOrNull?.id;
      if (providerId != null) {
        ref.listen(
          providerBookingsProvider(providerId),
          (_, next) => next.whenData((l) => _onBookings(l, asProvider: true)),
        );
        _seed(ref.read(providerBookingsProvider(providerId)).valueOrNull);
      }
    }

    ref.watch(alertsEnabledProvider); // loads the saved choice before the first alert

    final a = _current;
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
                  duration: const Duration(milliseconds: 350),
                  switchInCurve: Curves.easeOutBack,
                  switchOutCurve: Curves.easeIn,
                  transitionBuilder: (child, anim) => SlideTransition(
                    position: Tween(begin: const Offset(0, -1.2), end: Offset.zero).animate(anim),
                    child: FadeTransition(opacity: anim, child: child),
                  ),
                  child: a == null
                      ? const SizedBox.shrink()
                      : _AlertCard(
                          key: ValueKey(a.bookingId + a.title),
                          alert: a,
                          more: _queue.length,
                          onOpen: () => _open(a),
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

class _AlertCard extends StatelessWidget {
  const _AlertCard({super.key, required this.alert, required this.more, required this.onOpen, required this.onClose});

  final BookingAlert alert;
  final int more;
  final VoidCallback onOpen;
  final VoidCallback onClose;

  @override
  Widget build(BuildContext context) {
    return Padding(
      padding: const EdgeInsets.fromLTRB(12, 10, 12, 0),
      child: Dismissible(
        key: ValueKey('dismiss-${alert.bookingId}-${alert.title}'),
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
            child: Container(
              constraints: const BoxConstraints(maxWidth: 520),
              padding: const EdgeInsets.fromLTRB(14, 12, 6, 12),
              child: Row(
                crossAxisAlignment: CrossAxisAlignment.center,
                children: [
                  Container(
                    width: 40,
                    height: 40,
                    decoration: BoxDecoration(
                        color: alert.color.withValues(alpha: 0.10), borderRadius: BorderRadius.circular(Radii.md)),
                    child: Icon(alert.icon, color: alert.color, size: 20),
                  ),
                  const SizedBox(width: 12),
                  Expanded(
                    child: Column(
                      mainAxisSize: MainAxisSize.min,
                      crossAxisAlignment: CrossAxisAlignment.start,
                      children: [
                        Text(alert.title,
                            style: const TextStyle(fontWeight: FontWeight.w600, fontSize: 14, color: AppColors.text)),
                        const SizedBox(height: 2),
                        Text(alert.message,
                            maxLines: 2,
                            overflow: TextOverflow.ellipsis,
                            style: const TextStyle(fontSize: 13, color: AppColors.textMuted, height: 1.3)),
                        if (more > 0)
                          Padding(
                            padding: const EdgeInsets.only(top: 4),
                            child: Text('+$more more',
                                style: const TextStyle(
                                    fontSize: 11, fontWeight: FontWeight.w600, color: AppColors.textSubtle)),
                          ),
                      ],
                    ),
                  ),
                  const SizedBox(width: 6),
                  TextButton(
                    onPressed: onOpen,
                    style: TextButton.styleFrom(
                      minimumSize: const Size(0, 34),
                      padding: const EdgeInsets.symmetric(horizontal: 10),
                      textStyle: Theme.of(context).textTheme.labelMedium?.copyWith(fontWeight: FontWeight.w600),
                    ),
                    child: Text(alert.action),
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
