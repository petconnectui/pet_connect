import 'package:flutter/material.dart';
import 'package:flutter_riverpod/flutter_riverpod.dart';
import 'package:go_router/go_router.dart';
import 'package:phosphor_flutter/phosphor_flutter.dart';

import '../../app/colors.dart';
import '../../app/routes.dart';
import '../../core/utils/format.dart';
import '../../core/widgets/choice_widgets.dart';
import '../../core/widgets/common.dart';
import '../../core/widgets/playful.dart';
import '../../core/widgets/primary_button.dart';
import '../../models/pet.dart';
import '../../services/providers.dart';
import '../auth/account_prompt.dart';
import 'owner_state.dart';
import 'pet_form_sheet.dart';

/// Booked times of one provider on one day (from the slots table).
final bookedTimesProvider = FutureProvider.autoDispose.family<Set<String>, (String, DateTime)>((ref, key) async {
  final rows = await ref.watch(databaseServiceProvider).fetchSlots(key.$1, key.$2);
  return {
    for (final r in rows)
      if (r['status'] == 'booked') r['time'] as String
  };
});

/// Reads the slot again just before booking, so a time another owner took meanwhile is not booked twice.
Future<bool> slotTaken(WidgetRef ref, String providerId, DateTime day, String time) async {
  final rows = await ref.read(databaseServiceProvider).fetchSlots(providerId, day);
  final taken = rows.any((r) => r['time'] == time && r['status'] == 'booked');
  if (taken) ref.invalidate(bookedTimesProvider((providerId, day)));
  return taken;
}

String slotTakenMessage(String time) => '$time was just booked by someone else. Please pick another time.';

/// Extra times the provider added on the Schedule screen for that day.
final customTimesProvider = FutureProvider.autoDispose.family<List<String>, (String, DateTime)>((ref, key) async {
  final rows = await ref.watch(databaseServiceProvider).fetchSlots(key.$1, key.$2);
  return [for (final r in rows) r['time'] as String];
});

/// Book service (date, time and pet). [id] = provider id.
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
  void initState() {
    super.initState();
    if (ref.read(bookingDraftProvider).continueAfterSignIn && ref.read(signedInProvider)) {
      WidgetsBinding.instance.addPostFrameCallback((_) {
        if (mounted) {
          ref.read(bookingDraftProvider.notifier).update((d) => d.copyWith(continueAfterSignIn: false));
        }
      });
    }
  }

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
    final service = draft.service;
    final visitor = !ref.watch(signedInProvider);
    final pets = ref.watch(myPetsProvider).valueOrNull ?? const <Pet>[];
    final pet = draft.pet ?? pets.firstOrNull;
    final day = draft.date ?? _days.first;

    if (provider == null || service == null) {
      return Scaffold(
        appBar: AppBar(title: const Text('Book service')),
        body: const EmptyState(icon: PhosphorIconsRegular.warningCircle, title: 'Choose a service first'),
      );
    }

    final key = (provider.id, day);
    final booked = ref.watch(bookedTimesProvider(key)).valueOrNull ?? const <String>{};
    final custom = ref.watch(customTimesProvider(key)).valueOrNull ?? const <String>[];
    final times = {...Fmt.slotTimes(provider.openTime, provider.closeTime), ...custom}.toList()
      ..sort((a, b) => (Fmt.parseTime(a) ?? 0).compareTo(Fmt.parseTime(b) ?? 0));
    final now = DateTime.now();
    bool isPast(String t) => Fmt.day(now) == day && (Fmt.parseTime(t) ?? 0) <= now.hour * 60 + now.minute;

    void askForAccount() {
      notifier.state = draft.copyWith(date: day, note: _note.text.trim(), continueAfterSignIn: true);
      showAccountPrompt(
        context,
        title: 'Almost booked',
        message: 'Create a free account so ${provider.businessName} knows who is coming. Your choice is saved.',
        summary: AppCard(
          color: AppColors.primaryLight,
          borderColor: AppColors.primaryLight,
          child: Row(
            children: [
              Expanded(
                child: Column(
                  crossAxisAlignment: CrossAxisAlignment.start,
                  children: [
                    Text(service.name, style: const TextStyle(fontWeight: FontWeight.w700)),
                    Text('${Fmt.shortDate(day)} at ${draft.time}',
                        style: const TextStyle(fontSize: 13, color: AppColors.textMuted)),
                  ],
                ),
              ),
              Text(Fmt.tk(service.price), style: const TextStyle(fontWeight: FontWeight.w700)),
            ],
          ),
        ),
      );
    }

    return Scaffold(
      appBar: AppBar(
        title: const Text('Book service'),
        // After signing in there is no page behind this one.
        leading: context.canPop() ? null : BackButton(onPressed: () => context.go(Routes.providerProfile(provider.id))),
      ),
      body: ListView(
        padding: const EdgeInsets.all(20),
        children: [
          StepProgress(step: 1, of: 2, label: visitor ? 'Date and time' : 'Date, time and pet'),
          const SizedBox(height: Space.lg),
          AppCard(
            child: Row(
              children: [
                Expanded(
                  child: Column(
                    crossAxisAlignment: CrossAxisAlignment.start,
                    children: [
                      Text(service.name, style: const TextStyle(fontSize: 16, fontWeight: FontWeight.w700)),
                      Text('${provider.businessName} · ${Fmt.duration(service.durationMin)}',
                          style: const TextStyle(fontSize: 13, color: AppColors.textMuted)),
                    ],
                  ),
                ),
                const SizedBox(width: Space.md),
                Text(Fmt.tk(service.price), style: const TextStyle(fontSize: 16, fontWeight: FontWeight.w700)),
              ],
            ),
          ),
          Padding(
            padding: const EdgeInsets.only(top: 20, bottom: 10),
            child: Row(
              children: [
                Expanded(child: Text('Select date', style: Theme.of(context).textTheme.titleMedium)),
                Text(Fmt.monthYear(day), style: const TextStyle(color: AppColors.textMuted)),
              ],
            ),
          ),
          SingleChildScrollView(
            scrollDirection: Axis.horizontal,
            clipBehavior: Clip.none,
            child: Row(
              children: [
                for (final d in _days)
                  Padding(
                    padding: const EdgeInsets.only(right: Space.sm),
                    child: ConstrainedBox(
                      constraints: const BoxConstraints(minWidth: 60),
                      child: ChoiceTile(
                        selected: d == day,
                        semanticLabel: Fmt.date(d),
                        onTap: () => notifier.state = draft.copyWith(date: d, time: () => null),
                        child: Column(
                          children: [
                            Text(Fmt.weekday(d),
                                style: TextStyle(
                                    fontSize: 13, color: d == day ? AppColors.onPrimary : AppColors.textMuted)),
                            Text('${d.day}', style: const TextStyle(fontSize: 18, fontWeight: FontWeight.w700)),
                          ],
                        ),
                      ),
                    ),
                  ),
              ],
            ),
          ),
          const SectionHeader(title: 'Select time'),
          if (times.every((t) => booked.contains(t) || isPast(t)))
            const Padding(
              padding: EdgeInsets.only(bottom: Space.md),
              child: Text('No times left on this day. Please pick another date.',
                  style: TextStyle(color: AppColors.textMuted)),
            ),
          ColumnsWrap(
            minWidth: 96,
            maxColumns: 5,
            spacing: Space.sm,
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
          if (!visitor) ...[
            const SectionHeader(title: 'Select pet'),
            for (final p in pets)
              Padding(
                padding: const EdgeInsets.only(bottom: 8),
                child: AppCard(
                  onTap: () => notifier.state = draft.copyWith(pet: p),
                  borderColor: pet?.id == p.id ? AppColors.primary : null,
                  padding: const EdgeInsets.all(Space.md),
                  child: Row(
                    children: [
                      LogoBadge(url: p.photoUrl, name: p.name, size: 48, color: AppColors.blush),
                      const SizedBox(width: 12),
                      Expanded(
                        child: Column(
                          crossAxisAlignment: CrossAxisAlignment.start,
                          children: [
                            Text(p.name, style: const TextStyle(fontSize: 15, fontWeight: FontWeight.w700)),
                            if (p.subtitle.isNotEmpty)
                              Text(p.subtitle, style: const TextStyle(fontSize: 13, color: AppColors.textMuted)),
                          ],
                        ),
                      ),
                      RadioMark(selected: pet?.id == p.id),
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
              child: Row(
                children: [
                  const Icon(PhosphorIconsRegular.plus, color: AppColors.primaryText),
                  const SizedBox(width: 8),
                  Text(pets.isEmpty ? 'Add a pet' : 'Add another pet',
                      style: const TextStyle(color: AppColors.primaryText, fontWeight: FontWeight.w700)),
                ],
              ),
            ),
          ],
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
            label: visitor ? 'Continue' : 'Review booking',
            onPressed: visitor
                ? (draft.time != null ? askForAccount : null)
                : draft.copyWith(date: day, pet: pet).readyForReview
                    ? () {
                        notifier.state = draft.copyWith(date: day, pet: pet, note: _note.text.trim());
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
    return ChoiceTile(
      selected: selected,
      disabled: disabled,
      onTap: onTap,
      semanticLabel: disabled ? '$label, not available' : label,
      child: Text(
        label,
        maxLines: 1,
        style: TextStyle(
          fontSize: 14,
          fontWeight: FontWeight.w700,
          color: disabled ? AppColors.textSubtle : AppColors.text,
          decoration: disabled ? TextDecoration.lineThrough : null,
        ),
      ),
    );
  }
}
