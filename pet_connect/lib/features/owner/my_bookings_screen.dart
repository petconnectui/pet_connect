import 'package:flutter/material.dart';
import 'package:flutter_riverpod/flutter_riverpod.dart';
import 'package:go_router/go_router.dart';
import 'package:qr_flutter/qr_flutter.dart';
import 'package:phosphor_flutter/phosphor_flutter.dart';

import '../../app/colors.dart';
import '../../app/routes.dart';
import '../../core/utils/format.dart';
import '../../core/widgets/choice_widgets.dart';
import '../../core/widgets/common.dart';
import '../../core/widgets/location_widgets.dart';
import '../../core/widgets/primary_button.dart';
import '../../core/widgets/status_chip.dart';
import '../../models/booking.dart';
import '../../services/providers.dart';
import 'book_service_screen.dart';
import 'open_provider_chat.dart';
import 'visit_answer.dart';

/// My bookings (Upcoming / Completed / Cancelled).
class MyBookingsScreen extends ConsumerStatefulWidget {
  const MyBookingsScreen({super.key, this.id});

  final String? id;

  @override
  ConsumerState<MyBookingsScreen> createState() => _MyBookingsScreenState();
}

class _MyBookingsScreenState extends ConsumerState<MyBookingsScreen> {
  int _tab = 0;

  @override
  Widget build(BuildContext context) {
    final bookings = ref.watch(myBookingsProvider);

    return Scaffold(
      appBar: AppBar(title: const Text('My bookings'), automaticallyImplyLeading: false),
      body: Column(
        children: [
          Padding(
            padding: const EdgeInsets.fromLTRB(20, 4, 20, 12),
            child: PillTabs(
              labels: const ['Upcoming', 'Completed', 'Cancelled'],
              index: _tab,
              onChanged: (i) => setState(() => _tab = i),
            ),
          ),
          Expanded(
            child: AsyncView(
              value: bookings,
              onRetry: () => ref.invalidate(myBookingsProvider),
              builder: (all) {
                final list = all
                    .where((b) => switch (_tab) {
                          0 => b.isUpcoming,
                          1 => b.status == BookingStatus.completed,
                          _ => !b.isUpcoming && b.status != BookingStatus.completed,
                        })
                    .toList();
                if (_tab == 0) {
                  list.sort((a, b) {
                    final byDay = a.date.compareTo(b.date);
                    return byDay != 0 ? byDay : (Fmt.parseTime(a.time) ?? 0).compareTo(Fmt.parseTime(b.time) ?? 0);
                  });
                }
                return ListView(
                  padding: const EdgeInsets.fromLTRB(20, 0, 20, 24),
                  children: [
                    if (list.isEmpty)
                      Padding(
                        padding: const EdgeInsets.only(top: 40),
                        child: EmptyState(
                          icon: PhosphorIconsRegular.calendarBlank,
                          illustration: AppArt.noBookings,
                          title: const ['No upcoming visits', 'No completed visits', 'No cancelled bookings'][_tab],
                          message: _tab == 0 ? 'Book a groomer, vet or sitter and it shows up here.' : null,
                          action: _tab == 0
                              ? ElevatedButton(
                                  onPressed: () => context.go(Routes.ownerExplore),
                                  child: const Text('Find pet care'),
                                )
                              : null,
                        ),
                      ),
                    for (final b in list)
                      Padding(
                        padding: const EdgeInsets.only(bottom: 12),
                        child: _BookingCard(booking: b),
                      ),
                    const SizedBox(height: 8),
                    if (list.isNotEmpty) _HelpCard(onBrowse: () => context.go(Routes.ownerExplore)),
                  ],
                );
              },
            ),
          ),
        ],
      ),
    );
  }
}

class _BookingCard extends ConsumerWidget {
  const _BookingCard({required this.booking});

  final Booking booking;

  @override
  Widget build(BuildContext context, WidgetRef ref) {
    final b = booking;
    final completed = b.status == BookingStatus.completed;
    final text = Theme.of(context).textTheme;
    return AppCard(
      onTap: () => showBookingDetails(context, b),
      child: Column(
        children: [
          Row(
            crossAxisAlignment: CrossAxisAlignment.start,
            children: [
              DateBlock(date: b.date, color: b.isUpcoming ? AppColors.primaryLight : AppColors.surfaceMuted),
              const SizedBox(width: Space.md),
              Expanded(
                child: Column(
                  crossAxisAlignment: CrossAxisAlignment.start,
                  children: [
                    Text(b.serviceName, style: text.titleMedium),
                    Text(b.providerName, style: const TextStyle(color: AppColors.textMuted)),
                    const SizedBox(height: Space.xs),
                    Text(
                      [b.isToday ? 'Today' : Fmt.weekday(b.date), b.time, if (b.petName.isNotEmpty) b.petName]
                          .join(' · '),
                      style: const TextStyle(fontSize: 13, color: AppColors.textMuted),
                    ),
                  ],
                ),
              ),
            ],
          ),
          const SizedBox(height: Space.md),
          Row(
            children: [
              Expanded(child: Align(alignment: Alignment.centerLeft, child: StatusChip.booking(b.status))),
              Text(Fmt.tk(b.price), style: const TextStyle(fontSize: 16, fontWeight: FontWeight.w700)),
            ],
          ),
          if (b.isUpcoming || completed) ...[
            const SizedBox(height: Space.md),
            Row(
              children: [
                if (b.isUpcoming)
                  Expanded(
                    child: OutlinedButton(
                      style: _compact,
                      onPressed: b.status == BookingStatus.checkedIn ? null : () => showReschedule(context, b),
                      child: const FitLabel('Reschedule'),
                    ),
                  )
                else
                  Expanded(
                    child: OutlinedButton(
                      style: _compact,
                      onPressed: () => showBookingDetails(context, b),
                      child: const FitLabel('Details'),
                    ),
                  ),
                const SizedBox(width: Space.sm),
                Expanded(
                  child: ElevatedButton(
                    style: _compact,
                    onPressed: () =>
                        completed ? context.push(Routes.providerProfile(b.providerId)) : showBookingDetails(context, b),
                    child: FitLabel(completed ? 'Rebook' : 'Details'),
                  ),
                ),
                const SizedBox(width: Space.sm),
                IconButton(
                  tooltip: 'Message ${b.providerName}',
                  style: IconButton.styleFrom(
                    minimumSize: const Size(46, 46),
                    side: const BorderSide(color: AppColors.borderStrong),
                  ),
                  onPressed: () =>
                      openProviderChat(context, ref, providerId: b.providerId, providerName: b.providerName),
                  icon: const Icon(PhosphorIconsRegular.chatCircle),
                ),
              ],
            ),
          ],
        ],
      ),
    );
  }

  static const _compact = ButtonStyle(
    minimumSize: WidgetStatePropertyAll(Size(0, 46)),
    padding: WidgetStatePropertyAll(EdgeInsets.symmetric(horizontal: Space.sm)),
  );
}

class _HelpCard extends StatelessWidget {
  const _HelpCard({required this.onBrowse});

  final VoidCallback onBrowse;

  @override
  Widget build(BuildContext context) {
    return Container(
      padding: const EdgeInsets.all(16),
      decoration: BoxDecoration(color: AppColors.lavenderLight, borderRadius: BorderRadius.circular(Radii.lg)),
      child: Row(
        children: [
          const Expanded(
            child: Column(
              crossAxisAlignment: CrossAxisAlignment.start,
              children: [
                Text('Looking for more care?', style: TextStyle(fontSize: 15, fontWeight: FontWeight.w600)),
                Text('Browse verified groomers, vets and sitters.',
                    style: TextStyle(fontSize: 13, color: AppColors.textMuted)),
              ],
            ),
          ),
          const SizedBox(width: Space.md),
          OutlinedButton(
            style: OutlinedButton.styleFrom(
              foregroundColor: AppColors.accent,
              side: const BorderSide(color: AppColors.accent),
              minimumSize: const Size(0, 38),
            ),
            onPressed: onBrowse,
            child: const Text('Explore'),
          ),
        ],
      ),
    );
  }
}

/// Booking details: QR for check-in, cancel, message provider, review.
Future<void> showBookingDetails(BuildContext context, Booking b) => showModalBottomSheet(
      context: context,
      isScrollControlled: true,
      backgroundColor: AppColors.surface,
      builder: (_) => _DetailsSheet(booking: b),
    );

class _DetailsSheet extends ConsumerStatefulWidget {
  const _DetailsSheet({required this.booking});

  final Booking booking;

  @override
  ConsumerState<_DetailsSheet> createState() => _DetailsSheetState();
}

class _DetailsSheetState extends ConsumerState<_DetailsSheet> {
  int _stars = 5;
  bool _reviewed = false;

  @override
  Widget build(BuildContext context) {
    final b = widget.booking;
    final db = ref.read(databaseServiceProvider);
    final text = Theme.of(context).textTheme;
    final provider = ref.watch(providerByIdProvider(b.providerId)).valueOrNull;

    return SafeArea(
      child: SingleChildScrollView(
        padding: const EdgeInsets.fromLTRB(20, 0, 20, 20),
        child: Column(
          mainAxisSize: MainAxisSize.min,
          children: [
            Row(
              children: [
                Expanded(
                  child: Column(
                    crossAxisAlignment: CrossAxisAlignment.start,
                    children: [
                      Text(b.serviceName, style: text.titleLarge),
                      Text(b.providerName, style: const TextStyle(color: AppColors.textMuted)),
                    ],
                  ),
                ),
                const SizedBox(width: Space.md),
                StatusChip.booking(b.status),
              ],
            ),
            const SizedBox(height: 12),
            if (b.isUpcoming) ...[
              Container(
                width: double.infinity,
                padding: const EdgeInsets.all(Space.lg),
                decoration: BoxDecoration(color: AppColors.lavender, borderRadius: BorderRadius.circular(Radii.lg)),
                child: Column(
                  children: [
                    Container(
                      padding: const EdgeInsets.all(Space.sm),
                      decoration: BoxDecoration(color: Colors.white, borderRadius: BorderRadius.circular(Radii.md)),
                      child: QrImageView(
                        data: b.id,
                        size: 176,
                        semanticsLabel: 'Check-in QR code',
                        eyeStyle: const QrEyeStyle(eyeShape: QrEyeShape.square, color: AppColors.text),
                      ),
                    ),
                    const SizedBox(height: Space.md),
                    const Text('Show this code at the salon to check in',
                        textAlign: TextAlign.center, style: TextStyle(fontWeight: FontWeight.w500)),
                  ],
                ),
              ),
              const SizedBox(height: Space.md),
            ],
            InfoRow(label: 'Booking ID', value: b.code),
            InfoRow(label: 'Pet', value: b.petName),
            InfoRow(label: 'Date and time', value: '${Fmt.date(b.date)} · ${b.time}'),
            InfoRow(label: 'Length', value: Fmt.duration(b.durationMin)),
            if (provider != null && provider.address.isNotEmpty) InfoRow(label: 'Address', value: provider.address),
            if (b.note.isNotEmpty) InfoRow(label: 'Note', value: b.note),
            const InfoRow(label: 'Payment', value: 'Pay at salon'),
            InfoRow(label: 'Total', value: Fmt.tk(b.price), bold: true),
            const SizedBox(height: 16),
            if (VisitAnswer.shownFor(b, DateTime.now())) ...[VisitAnswer(booking: b), const SizedBox(height: Space.lg)],
            if (b.isUpcoming && provider != null && provider.hasDirections) ...[
              SizedBox(
                width: double.infinity,
                child: OutlinedButton.icon(
                  icon: const Icon(PhosphorIconsRegular.navigationArrow, size: 20),
                  label: const Text('Get directions'),
                  onPressed: () => openDirections(context, provider),
                ),
              ),
              const SizedBox(height: 10),
            ],
            SizedBox(
              width: double.infinity,
              child: OutlinedButton.icon(
                icon: const Icon(PhosphorIconsRegular.chatCircle, size: 20),
                label: const Text('Message provider'),
                onPressed: () => openProviderChat(context, ref,
                    providerId: b.providerId, providerName: b.providerName, closeSheet: true),
              ),
            ),
            if (b.status == BookingStatus.pending || b.status == BookingStatus.accepted) ...[
              const SizedBox(height: 10),
              SizedBox(
                width: double.infinity,
                child: OutlinedButton(
                  style: OutlinedButton.styleFrom(foregroundColor: AppColors.danger),
                  onPressed: () async {
                    final nav = Navigator.of(context);
                    final ok = await showDialog<bool>(
                      context: context,
                      builder: (c) => AlertDialog(
                        title: const Text('Cancel booking?'),
                        content: Text('${b.serviceName} on ${Fmt.shortDate(b.date)} at ${b.time}'),
                        actions: [
                          TextButton(onPressed: () => Navigator.pop(c, false), child: const Text('Keep')),
                          TextButton(onPressed: () => Navigator.pop(c, true), child: const Text('Cancel booking')),
                        ],
                      ),
                    );
                    if (ok != true || !context.mounted) return;
                    final done = await runWithSnack(
                      ref,
                      context,
                      () => db.updateBookingStatus(b, BookingStatus.cancelled),
                      success: 'Booking cancelled',
                    );
                    if (done) nav.pop();
                  },
                  child: const Text('Cancel booking'),
                ),
              ),
            ],
            if (b.status == BookingStatus.completed && !_reviewed) ...[
              const Divider(height: 32),
              Text('Rate this visit', style: text.titleMedium),
              Row(
                mainAxisAlignment: MainAxisAlignment.center,
                children: [
                  for (var i = 1; i <= 5; i++)
                    IconButton(
                      tooltip: '$i ${i == 1 ? 'star' : 'stars'}',
                      onPressed: () => setState(() => _stars = i),
                      icon: Icon(i <= _stars ? PhosphorIconsFill.star : PhosphorIconsRegular.star,
                          color: AppColors.rating, size: 32),
                    ),
                ],
              ),
              PrimaryButton(
                label: 'Submit review',
                onPressed: () async {
                  final ok = await runWithSnack(
                    ref,
                    context,
                    () => db.addReview(booking: b, stars: _stars),
                    success: 'Thanks for your review!',
                  );
                  if (ok && mounted) setState(() => _reviewed = true);
                },
              ),
            ],
          ],
        ),
      ),
    );
  }
}

/// Pick a new date and time; the booking goes back to pending.
Future<void> showReschedule(BuildContext context, Booking b) => showModalBottomSheet(
      context: context,
      isScrollControlled: true,
      backgroundColor: AppColors.surface,
      builder: (_) => _RescheduleSheet(booking: b),
    );

class _RescheduleSheet extends ConsumerStatefulWidget {
  const _RescheduleSheet({required this.booking});

  final Booking booking;

  @override
  ConsumerState<_RescheduleSheet> createState() => _RescheduleSheetState();
}

class _RescheduleSheetState extends ConsumerState<_RescheduleSheet> {
  final _days = List.generate(14, (i) => Fmt.day(DateTime.now()).add(Duration(days: i)));
  late DateTime _day = _days.first;
  String? _time;
  bool _saving = false;

  @override
  Widget build(BuildContext context) {
    final b = widget.booking;
    final provider = ref.watch(providerByIdProvider(b.providerId)).valueOrNull;
    final booked = ref.watch(bookedTimesProvider((b.providerId, _day))).valueOrNull ?? const <String>{};
    final times = provider == null ? const <String>[] : Fmt.slotTimes(provider.openTime, provider.closeTime);

    final now = DateTime.now();
    final free = [
      for (final t in times)
        // Skip booked times, and times that already passed today.
        if (!booked.contains(t) && !(_day == Fmt.day(now) && (Fmt.parseTime(t) ?? 0) <= now.hour * 60 + now.minute)) t,
    ];

    return SafeArea(
      child: SingleChildScrollView(
        padding: const EdgeInsets.fromLTRB(20, 0, 20, 20),
        child: Column(
          mainAxisSize: MainAxisSize.min,
          crossAxisAlignment: CrossAxisAlignment.start,
          children: [
            Text('Reschedule', style: Theme.of(context).textTheme.titleLarge),
            const SizedBox(height: Space.xs),
            Text('Now: ${Fmt.shortDate(b.date)} at ${b.time}', style: const TextStyle(color: AppColors.textMuted)),
            const SizedBox(height: Space.lg),
            SingleChildScrollView(
              scrollDirection: Axis.horizontal,
              child: Row(
                children: [
                  for (final d in _days)
                    Padding(
                      padding: const EdgeInsets.only(right: Space.sm),
                      child: PillChip(
                        label: Fmt.shortDate(d),
                        selected: d == _day,
                        onTap: () => setState(() {
                          _day = d;
                          _time = null;
                        }),
                      ),
                    ),
                ],
              ),
            ),
            const SizedBox(height: Space.lg),
            if (provider == null)
              const Padding(padding: EdgeInsets.all(Space.lg), child: LoadingView())
            else if (free.isEmpty)
              const Text('No times left on this day. Please pick another date.',
                  style: TextStyle(color: AppColors.textMuted))
            else
              ColumnsWrap(
                minWidth: 96,
                maxColumns: 5,
                spacing: Space.sm,
                children: [
                  for (final t in free)
                    ChoiceTile(
                      selected: _time == t,
                      semanticLabel: t,
                      onTap: () => setState(() => _time = t),
                      child: Text(t, maxLines: 1, style: const TextStyle(fontWeight: FontWeight.w600)),
                    ),
                ],
              ),
            const SizedBox(height: 20),
            PrimaryButton(
              label: 'Save new time',
              loading: _saving,
              onPressed: _time == null
                  ? null
                  : () async {
                      final nav = Navigator.of(context);
                      final messenger = ScaffoldMessenger.of(context);
                      final day = _day, time = _time!;
                      setState(() => _saving = true);
                      var taken = false;
                      final ok = await runWithSnack(ref, context, () async {
                        taken = await slotTaken(ref, b.providerId, day, time);
                        if (!taken) await ref.read(databaseServiceProvider).rescheduleBooking(b, day, time);
                      });
                      if (ok) {
                        messenger.showSnackBar(SnackBar(
                          content: Text(
                              taken ? slotTakenMessage(time) : 'Rescheduled. Waiting for the provider to confirm.'),
                        ));
                      }
                      if (taken && mounted) setState(() => _time = null);
                      if (mounted) setState(() => _saving = false);
                      if (ok && !taken) nav.pop();
                    },
            ),
          ],
        ),
      ),
    );
  }
}
