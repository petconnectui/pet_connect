import 'package:flutter/material.dart';
import 'package:flutter_riverpod/flutter_riverpod.dart';
import 'package:phosphor_flutter/phosphor_flutter.dart';

import '../../app/colors.dart';
import '../../core/utils/format.dart';
import '../../core/widgets/choice_widgets.dart';
import '../../core/widgets/common.dart';
import '../../core/widgets/primary_button.dart';
import '../../models/booking.dart';
import '../../models/provider_profile.dart';
import '../../services/providers.dart';
import 'provider_gate.dart';

final _slotsProvider = StreamProvider.autoDispose.family<List<Map<String, dynamic>>, String>(
  (ref, providerId) => ref.watch(databaseServiceProvider).watchSlots(providerId),
);

/// My schedule (availability, working hours, time slots).
class ScheduleScreen extends ConsumerWidget {
  const ScheduleScreen({super.key, this.id});

  final String? id;

  @override
  Widget build(BuildContext context, WidgetRef ref) {
    return Scaffold(
      appBar: AppBar(title: const Text('My schedule')),
      body: ProviderGate(builder: (p) => _ScheduleBody(provider: p)),
    );
  }
}

class _ScheduleBody extends ConsumerStatefulWidget {
  const _ScheduleBody({required this.provider});

  final ProviderProfile provider;

  @override
  ConsumerState<_ScheduleBody> createState() => _ScheduleBodyState();
}

class _ScheduleBodyState extends ConsumerState<_ScheduleBody> {
  late String _open = widget.provider.openTime;
  late String _close = widget.provider.closeTime;
  late bool _available = widget.provider.acceptingBookings;
  final _days = List.generate(14, (i) => Fmt.day(DateTime.now()).add(Duration(days: i)));
  late DateTime _day = _days.first;
  bool _saving = false;

  Future<void> _pickTime(bool start) async {
    final t = await showTimePicker(context: context, initialTime: Fmt.toTimeOfDay(start ? _open : _close));
    if (t == null) return;
    setState(() {
      if (start) {
        _open = Fmt.fromTimeOfDay(t);
      } else {
        _close = Fmt.fromTimeOfDay(t);
      }
    });
  }

  Future<void> _addSlot() async {
    final t = await showTimePicker(context: context, initialTime: const TimeOfDay(hour: 12, minute: 0));
    if (t == null || !mounted) return;
    await runWithSnack(
        ref, context, () => ref.read(databaseServiceProvider).addSlot(widget.provider.id, _day, Fmt.fromTimeOfDay(t)),
        success: 'Slot added');
  }

  Future<void> _save() async {
    if ((Fmt.parseTime(_close) ?? 0) <= (Fmt.parseTime(_open) ?? 0)) {
      ScaffoldMessenger.of(context).showSnackBar(const SnackBar(content: Text('End time must be after start time')));
      return;
    }
    setState(() => _saving = true);
    await runWithSnack(
      ref,
      context,
      () => ref.read(databaseServiceProvider).updateProvider(widget.provider.id, {
        'open_time': _open,
        'close_time': _close,
        'accepting_bookings': _available,
      }),
      success: 'Schedule saved',
    );
    if (mounted) setState(() => _saving = false);
  }

  @override
  Widget build(BuildContext context) {
    final slotData = ref.watch(_slotsProvider(widget.provider.id));
    final slots = slotData.valueOrNull ?? const [];
    final dayKey = Booking.dateOnly(_day);
    final daySlots = {
      for (final s in slots)
        if (s['date'] == dayKey) s['time'] as String: s
    };
    final times = {...Fmt.slotTimes(_open, _close), ...daySlots.keys}.toList()
      ..sort((a, b) => (Fmt.parseTime(a) ?? 0).compareTo(Fmt.parseTime(b) ?? 0));

    return Column(
      children: [
        Expanded(
          child: ListView(
            padding: const EdgeInsets.all(20),
            children: [
              AppCard(
                padding: const EdgeInsets.symmetric(horizontal: 14, vertical: 4),
                child: SwitchListTile(
                  contentPadding: EdgeInsets.zero,
                  title: const Text('Available for booking', style: TextStyle(fontWeight: FontWeight.w600)),
                  value: _available,
                  onChanged: (v) => setState(() => _available = v),
                ),
              ),
              const SectionHeader(title: 'Working hours'),
              Row(
                children: [
                  Expanded(child: _TimeBox(label: 'Start', value: _open, onTap: () => _pickTime(true))),
                  const SizedBox(width: 12),
                  Expanded(child: _TimeBox(label: 'End', value: _close, onTap: () => _pickTime(false))),
                ],
              ),
              SectionHeader(title: 'Time slots  ·  ${Fmt.shortDate(_day)}'),
              SingleChildScrollView(
                scrollDirection: Axis.horizontal,
                child: Row(
                  children: [
                    for (final d in _days)
                      Padding(
                        padding: const EdgeInsets.only(right: 8),
                        child: PillChip(
                          label: Fmt.shortDate(d),
                          selected: d == _day,
                          onTap: () => setState(() => _day = d),
                        ),
                      ),
                  ],
                ),
              ),
              const SizedBox(height: 12),
              if (slotData.hasError)
                Padding(
                  padding: const EdgeInsets.only(bottom: Space.md),
                  child: Row(
                    children: [
                      const Expanded(
                        child:
                            Text('Could not check which times are booked.', style: TextStyle(color: AppColors.danger)),
                      ),
                      TextButton(
                        onPressed: () => ref.invalidate(_slotsProvider(widget.provider.id)),
                        child: const Text('Try again'),
                      ),
                    ],
                  ),
                ),
              ColumnsWrap(
                minWidth: 130,
                maxColumns: 4,
                spacing: Space.sm,
                children: [
                  for (final t in times)
                    _SlotTile(
                      time: t,
                      booked: daySlots[t]?['status'] == 'booked',
                      custom: daySlots.containsKey(t) && daySlots[t]?['status'] != 'booked',
                      onDelete: daySlots.containsKey(t) && daySlots[t]?['status'] != 'booked'
                          ? () async {
                              final removed = await runWithSnack(ref, context,
                                  () => ref.read(databaseServiceProvider).deleteSlot(daySlots[t]!['id'] as String));
                              if (removed) ref.invalidate(_slotsProvider(widget.provider.id));
                            }
                          : null,
                    ),
                ],
              ),
              const SizedBox(height: 12),
              PrimaryButton(
                label: 'Add a time',
                icon: PhosphorIconsRegular.plus,
                secondary: true,
                onPressed: _addSlot,
              ),
              const SizedBox(height: 8),
              const Text(
                  'Times are made every 90 minutes inside your working hours. Times you add are saved right away.',
                  style: TextStyle(fontSize: 13, color: AppColors.textMuted)),
            ],
          ),
        ),
        SafeArea(
          child: Padding(
            padding: const EdgeInsets.fromLTRB(20, 8, 20, 12),
            child: PrimaryButton(label: 'Save schedule', loading: _saving, onPressed: _save),
          ),
        ),
      ],
    );
  }
}

class _TimeBox extends StatelessWidget {
  const _TimeBox({required this.label, required this.value, required this.onTap});

  final String label;
  final String value;
  final VoidCallback onTap;

  @override
  Widget build(BuildContext context) => AppCard(
        onTap: onTap,
        child: Column(
          crossAxisAlignment: CrossAxisAlignment.start,
          children: [
            Text(label, style: const TextStyle(fontSize: 12, color: AppColors.textMuted)),
            const SizedBox(height: 4),
            Text(value, style: const TextStyle(fontSize: 18, fontWeight: FontWeight.w700)),
          ],
        ),
      );
}

class _SlotTile extends StatelessWidget {
  const _SlotTile({required this.time, required this.booked, required this.custom, this.onDelete});

  final String time;
  final bool booked;
  final bool custom;
  final VoidCallback? onDelete;

  @override
  Widget build(BuildContext context) {
    return Container(
      padding: const EdgeInsets.only(left: 14),
      constraints: const BoxConstraints(minHeight: 60),
      decoration: BoxDecoration(
        color: booked ? AppColors.accentLight : AppColors.surface,
        borderRadius: BorderRadius.circular(12),
        border: Border.all(color: booked ? AppColors.accent : AppColors.border),
      ),
      child: Row(
        children: [
          Expanded(
            child: Column(
              mainAxisSize: MainAxisSize.min,
              crossAxisAlignment: CrossAxisAlignment.start,
              children: [
                Text(time, style: const TextStyle(fontWeight: FontWeight.w700)),
                Text(
                  booked ? 'Booked' : (custom ? 'Added by you' : 'Available'),
                  style: TextStyle(fontSize: 12, color: booked ? AppColors.accent : AppColors.success),
                ),
              ],
            ),
          ),
          if (onDelete != null)
            IconButton(
              tooltip: 'Remove $time',
              onPressed: onDelete,
              icon: const Icon(PhosphorIconsRegular.x, size: 16, color: AppColors.textMuted),
            ),
        ],
      ),
    );
  }
}
