import 'package:flutter/material.dart';
import 'package:flutter_riverpod/flutter_riverpod.dart';
import 'package:phosphor_flutter/phosphor_flutter.dart';

import '../../app/colors.dart';
import '../../core/utils/format.dart';
import '../../core/widgets/choice_widgets.dart';
import '../../core/widgets/clock_builder.dart';
import '../../core/widgets/common.dart';
import '../../core/widgets/primary_button.dart';
import '../../models/booking.dart';
import '../../services/providers.dart';
import '../../services/reminder_service.dart';

/// "I'm coming" and "Running late", from one day before a confirmed visit until 15 minutes after it starts.
class VisitAnswer extends ConsumerWidget {
  const VisitAnswer({super.key, required this.booking});

  final Booking booking;

  static bool shownFor(Booking b, DateTime now) =>
      b.status == BookingStatus.accepted &&
      now.isAfter(b.startsAt.subtract(const Duration(days: 1))) &&
      now.isBefore(b.lateLimit);

  @override
  Widget build(BuildContext context, WidgetRef ref) {
    final b = booking;
    return ClockBuilder(builder: (context, now) {
      if (!shownFor(b, now)) return const SizedBox.shrink();
      final late = b.lateMinutes;
      return Column(
        crossAxisAlignment: CrossAxisAlignment.stretch,
        children: [
          Text(
            switch (late) {
              null => b.needsConfirmation ? 'Please confirm this visit. Are you coming?' : 'Will you be there?',
              0 => 'You said you are coming. See you at ${b.time}.',
              _ => 'You said $late minutes late. Please arrive by ${Fmt.hm(b.lateLimit)}.',
            },
            style: const TextStyle(fontWeight: FontWeight.w600),
          ),
          const SizedBox(height: Space.sm),
          Row(
            children: [
              if (late != 0) ...[
                Expanded(
                  child: ElevatedButton(
                    style: ElevatedButton.styleFrom(minimumSize: const Size(0, 46)),
                    onPressed: () => runWithSnack(
                        ref, context, () => ref.read(databaseServiceProvider).answerVisit(b.id, 0),
                        success: 'Thanks. ${b.providerName} can see you are coming.'),
                    child: FitLabel(late == null ? "I'm coming" : 'On time now'),
                  ),
                ),
                const SizedBox(width: Space.sm),
              ],
              Expanded(
                child: OutlinedButton(
                  style: OutlinedButton.styleFrom(minimumSize: const Size(0, 46)),
                  onPressed: () => showLateSheet(context, b),
                  child: const FitLabel('Running late'),
                ),
              ),
            ],
          ),
        ],
      );
    });
  }
}

Future<void> showLateSheet(BuildContext context, Booking booking) => showModalBottomSheet(
      context: context,
      isScrollControlled: true,
      backgroundColor: AppColors.surface,
      builder: (_) => _LateSheet(booking: booking),
    );

class _LateSheet extends ConsumerStatefulWidget {
  const _LateSheet({required this.booking});

  final Booking booking;

  @override
  ConsumerState<_LateSheet> createState() => _LateSheetState();
}

class _LateSheetState extends ConsumerState<_LateSheet> {
  int _minutes = 5;
  bool _saving = false;

  Future<void> _send() async {
    final nav = Navigator.of(context);
    setState(() => _saving = true);
    final ok = await runWithSnack(
        ref, context, () => ref.read(databaseServiceProvider).answerVisit(widget.booking.id, _minutes),
        success: '${widget.booking.providerName} knows you are $_minutes minutes late.');
    if (mounted) setState(() => _saving = false);
    if (ok) nav.pop();
  }

  @override
  Widget build(BuildContext context) {
    final b = widget.booking;
    final limit = Fmt.hm(b.lateLimit);
    Widget info(IconData icon, Color color, Color background, String title, String body) => Container(
          width: double.infinity,
          padding: const EdgeInsets.all(14),
          margin: const EdgeInsets.only(bottom: Space.sm),
          decoration: BoxDecoration(color: background, borderRadius: BorderRadius.circular(Radii.md)),
          child: Row(
            crossAxisAlignment: CrossAxisAlignment.start,
            children: [
              Icon(icon, color: color, size: 20),
              const SizedBox(width: 10),
              Expanded(
                child: Column(
                  crossAxisAlignment: CrossAxisAlignment.start,
                  children: [
                    Text(title, style: TextStyle(color: color, fontWeight: FontWeight.w600)),
                    const SizedBox(height: 2),
                    Text(body, style: const TextStyle(height: 1.35)),
                  ],
                ),
              ),
            ],
          ),
        );

    return SafeArea(
      child: SingleChildScrollView(
        padding: const EdgeInsets.fromLTRB(Space.screen, 0, Space.screen, Space.screen),
        child: Column(
          mainAxisSize: MainAxisSize.min,
          crossAxisAlignment: CrossAxisAlignment.start,
          children: [
            Text('When will you arrive?', style: Theme.of(context).textTheme.titleLarge),
            const SizedBox(height: Space.xs),
            Text('${b.serviceName}, ${visitTimeRange(b)} (${Fmt.duration(b.durationMin)})',
                style: const TextStyle(color: AppColors.textMuted)),
            const SizedBox(height: Space.lg),
            Row(
              children: [
                for (final m in const [5, 10, 15]) ...[
                  if (m != 5) const SizedBox(width: Space.sm),
                  Expanded(
                    child: ChoiceTile(
                      selected: _minutes == m,
                      semanticLabel: '$m minutes late',
                      onTap: () => setState(() => _minutes = m),
                      child: Text('$m min late', maxLines: 1, style: const TextStyle(fontWeight: FontWeight.w600)),
                    ),
                  ),
                ],
              ],
            ),
            const SizedBox(height: Space.lg),
            info(PhosphorIconsFill.checkCircle, AppColors.success, AppColors.successLight, 'You keep your place',
                'Arrive by $limit. Part of your time may be used up, so the service can be shorter.'),
            info(PhosphorIconsFill.warning, AppColors.warning, AppColors.warningLight, 'After $limit',
                'The provider can mark the visit as missed.'),
            const SizedBox(height: Space.sm),
            PrimaryButton(label: 'Tell the provider', loading: _saving, onPressed: _send),
          ],
        ),
      ),
    );
  }
}
