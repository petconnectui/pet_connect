import 'package:flutter/material.dart';
import 'package:flutter_riverpod/flutter_riverpod.dart';
import 'package:go_router/go_router.dart';

import '../../app/colors.dart';
import '../../app/routes.dart';
import '../../core/utils/format.dart';
import '../../core/widgets/common.dart';
import '../../core/widgets/initial_avatar.dart';
import '../../core/widgets/primary_button.dart';
import '../../models/pet.dart';
import '../../services/providers.dart';
import 'owner_state.dart';
import 'pet_form_sheet.dart';

/// Booked times of one provider on one day (from the slots table).
final bookedTimesProvider =
    FutureProvider.autoDispose.family<Set<String>, (String, DateTime)>((ref, key) async {
  final rows = await ref.watch(databaseServiceProvider).fetchSlots(key.$1, key.$2);
  return {for (final r in rows) if (r['status'] == 'booked') r['time'] as String};
});

/// Extra times the provider added on the Schedule screen for that day.
final customTimesProvider =
    FutureProvider.autoDispose.family<List<String>, (String, DateTime)>((ref, key) async {
  final rows = await ref.watch(databaseServiceProvider).fetchSlots(key.$1, key.$2);
  return [for (final r in rows) r['time'] as String];
});

/// Screen 12: Book service (date, time and pet). [id] = provider id.
class BookServiceScreen extends ConsumerStatefulWidget {
  const BookServiceScreen({super.key, this.id});

  final String? id;

  @override
  ConsumerState<BookServiceScreen> createState() => _BookServiceScreenState();
}

class _BookServiceScreenState extends ConsumerState<BookServiceScreen> {
  late final _note = TextEditingController(text: ref.read(bookingDraftProvider).note);
  final _days = List.generate(14, (i) => Fmt.day(DateTime.now()).add(Duration(days: i)));

  @override
  void dispose() {
    _note.dispose();
    super.dispose();
  }

  @override
  Widget build(BuildContext context) {
    final draft = ref.watch(bookingDraftProvider);
    final notifier = ref.read(bookingDraftProvider.notifier);
    final provider = draft.provider;
    final pets = ref.watch(myPetsProvider).valueOrNull ?? const <Pet>[];
    final day = draft.date ?? _days.first;

    if (provider == null) {
      return Scaffold(
        appBar: AppBar(title: const Text('Book service')),
        body: const EmptyState(icon: Icons.error_outline, title: 'Choose a provider first'),
      );
    }

    final key = (provider.id, day);
    final booked = ref.watch(bookedTimesProvider(key)).valueOrNull ?? const <String>{};
    final custom = ref.watch(customTimesProvider(key)).valueOrNull ?? const <String>[];
    final times = {...Fmt.slotTimes(provider.openTime, provider.closeTime), ...custom}.toList()
      ..sort((a, b) => (Fmt.parseTime(a) ?? 0).compareTo(Fmt.parseTime(b) ?? 0));
    final now = DateTime.now();
    bool isPast(String t) =>
        Fmt.day(now) == day && (Fmt.parseTime(t) ?? 0) <= now.hour * 60 + now.minute;

    return Scaffold(
      appBar: AppBar(title: const Text('Book service')),
      body: ListView(
        padding: const EdgeInsets.all(20),
        children: [
          const StepProgress(step: 1, of: 2, label: 'Date, time and pet'),
          Padding(
            padding: const EdgeInsets.only(top: 20, bottom: 10),
            child: Row(
              children: [
                const Expanded(
                  child: Text('Select date', style: TextStyle(fontSize: 16, fontWeight: FontWeight.w700)),
                ),
                Text(Fmt.monthYear(day), style: const TextStyle(color: AppColors.textMuted)),
              ],
            ),
          ),
          SizedBox(
            height: 72,
            child: ListView.separated(
              scrollDirection: Axis.horizontal,
              itemCount: _days.length,
              separatorBuilder: (_, __) => const SizedBox(width: 8),
              itemBuilder: (_, i) {
                final d = _days[i];
                final selected = d == day;
                return GestureDetector(
                  onTap: () => notifier.state = draft.copyWith(date: d, time: () => null),
                  child: Container(
                    width: 58,
                    decoration: BoxDecoration(
                      color: selected ? AppColors.primary : AppColors.surface,
                      borderRadius: BorderRadius.circular(14),
                      border: Border.all(color: selected ? AppColors.primary : AppColors.border),
                    ),
                    child: Column(
                      mainAxisAlignment: MainAxisAlignment.center,
                      children: [
                        Text(Fmt.weekday(d),
                            style: TextStyle(fontSize: 12, color: selected ? Colors.white70 : AppColors.textMuted)),
                        const SizedBox(height: 4),
                        Text('${d.day}',
                            style: TextStyle(
                                fontSize: 18,
                                fontWeight: FontWeight.w700,
                                color: selected ? Colors.white : AppColors.text)),
                      ],
                    ),
                  ),
                );
              },
            ),
          ),
          const SectionHeader(title: 'Select time'),
          GridView.count(
            crossAxisCount: 3,
            shrinkWrap: true,
            physics: const NeverScrollableScrollPhysics(),
            mainAxisSpacing: 8,
            crossAxisSpacing: 8,
            childAspectRatio: 2.4,
            children: [
              for (final t in times)
                _TimeChip(
                  label: t,
                  selected: draft.time == t,
                  disabled: booked.contains(t) || isPast(t),
                  onTap: () => notifier.state = draft.copyWith(date: day, time: () => t),
                ),
            ],
          ),
          const SectionHeader(title: 'Select pet'),
          for (final p in pets)
            Padding(
              padding: const EdgeInsets.only(bottom: 8),
              child: AppCard(
                onTap: () => notifier.state = draft.copyWith(pet: p),
                borderColor: draft.pet?.id == p.id ? AppColors.primary : null,
                child: Row(
                  children: [
                    p.photoUrl != null
                        ? PhotoTile(url: p.photoUrl, size: 40)
                        : InitialAvatar(name: p.name, color: AppColors.accent),
                    const SizedBox(width: 12),
                    Expanded(
                      child: Column(
                        crossAxisAlignment: CrossAxisAlignment.start,
                        children: [
                          Text(p.name, style: const TextStyle(fontWeight: FontWeight.w600)),
                          Text(p.subtitle, style: const TextStyle(fontSize: 12, color: AppColors.textMuted)),
                        ],
                      ),
                    ),
                    Icon(
                      draft.pet?.id == p.id ? Icons.radio_button_checked : Icons.radio_button_unchecked,
                      color: draft.pet?.id == p.id ? AppColors.primary : AppColors.border,
                    ),
                  ],
                ),
              ),
            ),
          AppCard(
            onTap: () async {
              final pet = await showPetForm(context);
              if (pet != null) {
                notifier.state = ref.read(bookingDraftProvider).copyWith(pet: pet);
              }
            },
            child: const Row(
              children: [
                Icon(Icons.add, color: AppColors.primary),
                SizedBox(width: 8),
                Text('Add another pet', style: TextStyle(color: AppColors.primary, fontWeight: FontWeight.w600)),
              ],
            ),
          ),
          const SectionHeader(title: 'Note for provider (optional)'),
          TextField(
            controller: _note,
            maxLines: 3,
            decoration: const InputDecoration(hintText: 'E.g. sensitive skin'),
            onChanged: (v) => notifier.state = ref.read(bookingDraftProvider).copyWith(note: v),
          ),
        ],
      ),
      bottomNavigationBar: SafeArea(
        child: Padding(
          padding: const EdgeInsets.fromLTRB(20, 8, 20, 12),
          child: PrimaryButton(
            label: 'Review booking',
            onPressed: draft.copyWith(date: day).readyForReview
                ? () {
                    notifier.state = draft.copyWith(date: day, note: _note.text.trim());
                    context.push(Routes.confirmBooking);
                  }
                : null,
          ),
        ),
      ),
    );
  }
}

class _TimeChip extends StatelessWidget {
  const _TimeChip({required this.label, required this.selected, required this.disabled, required this.onTap});

  final String label;
  final bool selected;
  final bool disabled;
  final VoidCallback onTap;

  @override
  Widget build(BuildContext context) {
    return GestureDetector(
      onTap: disabled ? null : onTap,
      child: Container(
        alignment: Alignment.center,
        decoration: BoxDecoration(
          color: selected
              ? AppColors.primary
              : disabled
                  ? AppColors.background
                  : AppColors.surface,
          borderRadius: BorderRadius.circular(10),
          border: Border.all(color: selected ? AppColors.primary : AppColors.border),
        ),
        child: Text(
          label,
          style: TextStyle(
            fontSize: 13,
            fontWeight: FontWeight.w600,
            color: selected
                ? Colors.white
                : disabled
                    ? AppColors.border
                    : AppColors.text,
            decoration: disabled ? TextDecoration.lineThrough : null,
          ),
        ),
      ),
    );
  }
}
