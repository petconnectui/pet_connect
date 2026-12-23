import 'package:fl_chart/fl_chart.dart';
import 'package:flutter/material.dart';
import 'package:flutter/services.dart';
import 'package:flutter_riverpod/flutter_riverpod.dart';
import 'package:phosphor_flutter/phosphor_flutter.dart';

import '../../app/colors.dart';
import '../../core/utils/format.dart';
import '../../core/widgets/app_text_field.dart';
import '../../core/widgets/choice_widgets.dart';
import '../../core/widgets/common.dart';
import '../../core/widgets/primary_button.dart';
import '../../models/booking.dart';
import '../../models/expense.dart';
import '../../models/provider_profile.dart';
import '../../services/providers.dart';
import 'money_summary.dart';
import 'provider_gate.dart';

const _incomeColor = Color(0xFFE0651F);
const _expenseColor = AppColors.accent;

final expensesProvider = FutureProvider.autoDispose<List<Expense>>(
  (ref) => ref.watch(databaseServiceProvider).fetchExpenses(),
);

IconData _icon(ExpenseType type) => switch (type) {
      ExpenseType.supplies => PhosphorIconsRegular.drop,
      ExpenseType.staff => PhosphorIconsRegular.users,
      ExpenseType.rent => PhosphorIconsRegular.house,
      ExpenseType.bills => PhosphorIconsRegular.lightning,
      ExpenseType.repair => PhosphorIconsRegular.wrench,
      ExpenseType.other => PhosphorIconsRegular.dotsThree,
    };

class MoneyScreen extends ConsumerStatefulWidget {
  const MoneyScreen({super.key});

  @override
  ConsumerState<MoneyScreen> createState() => _MoneyScreenState();
}

class _MoneyScreenState extends ConsumerState<MoneyScreen> {
  int _tab = 1;

  @override
  Widget build(BuildContext context) {
    return Scaffold(
      appBar: AppBar(title: const Text('Money'), automaticallyImplyLeading: false),
      body: ProviderGate(builder: _content),
    );
  }

  Widget _content(ProviderProfile p) {
    final bookings = ref.watch(providerBookingsProvider(p.id));
    return AsyncView(
      value: ref.watch(expensesProvider),
      onRetry: () => ref.invalidate(expensesProvider),
      builder: (expenses) => AsyncView(
        value: bookings,
        onRetry: () => ref.invalidate(providerBookingsProvider(p.id)),
        builder: (all) => ListView(
          padding: const EdgeInsets.fromLTRB(Space.screen, 0, Space.screen, Space.xl),
          children: [
            PillTabs(
              labels: const ['Today', 'This month', '6 months'],
              index: _tab,
              onChanged: (i) => setState(() => _tab = i),
            ),
            const SizedBox(height: Space.md),
            ...switch (_tab) {
              0 => _today(all, expenses),
              1 => _month(all, expenses),
              _ => _halfYear(all, expenses),
            },
          ],
        ),
      ),
    );
  }

  Widget _addButton() => Padding(
        padding: const EdgeInsets.only(top: Space.lg),
        child: PrimaryButton(
            label: 'Add expense', icon: PhosphorIconsRegular.plus, onPressed: () => _showExpenseSheet(context)),
      );

  List<Widget> _today(List<Booking> bookings, List<Expense> expenses) {
    final today = Fmt.day(DateTime.now());
    final s = MoneySummary(bookings, expenses, today, today);
    final visits = bookings
        .where((b) =>
            Fmt.day(b.date) == today &&
            !const {BookingStatus.cancelled, BookingStatus.declined, BookingStatus.expired}.contains(b.status))
        .toList()
      ..sort((a, b) => a.startsAt.compareTo(b.startsAt));
    return [
      _ProfitCard(title: 'Profit today', summary: s),
      SectionHeader(title: visits.isEmpty ? 'Bookings today' : 'Bookings today (${visits.length})'),
      if (visits.isEmpty)
        const Text('No bookings today.', style: TextStyle(color: AppColors.textMuted))
      else
        AppCard(
          padding: const EdgeInsets.symmetric(horizontal: Space.lg),
          child: Column(
            children: [
              for (final (i, b) in visits.indexed) ...[
                if (i > 0) const Divider(height: 1),
                Padding(
                  padding: const EdgeInsets.symmetric(vertical: 11),
                  child: Row(
                    children: [
                      SizedBox(
                          width: 74,
                          child: Text(b.time, style: const TextStyle(fontSize: 13, color: AppColors.textMuted))),
                      Expanded(
                        child: Text('${b.serviceName}\n${b.ownerName}',
                            maxLines: 2, overflow: TextOverflow.ellipsis, style: const TextStyle(height: 1.35)),
                      ),
                      const SizedBox(width: Space.sm),
                      Text(
                        b.status == BookingStatus.completed ? '+${Fmt.tk(b.price)}' : b.status.label,
                        style: TextStyle(
                          fontWeight: FontWeight.w700,
                          color: switch (b.status) {
                            BookingStatus.completed => AppColors.success,
                            BookingStatus.missed => AppColors.danger,
                            _ => AppColors.textMuted,
                          },
                        ),
                      ),
                    ],
                  ),
                ),
              ],
            ],
          ),
        ),
      const SectionHeader(title: 'Expenses today'),
      _ExpenseList(expenses: expenses, from: today, to: today, empty: 'Nothing spent today.'),
      _addButton(),
    ];
  }

  List<Widget> _month(List<Booking> bookings, List<Expense> expenses) {
    final now = DateTime.now();
    final s = MoneySummary.month(bookings, expenses, now, now);
    final types = s.byType.entries.toList()..sort((a, b) => b.value.compareTo(a.value));
    return [
      _ProfitCard(title: 'Profit in ${Fmt.monthYear(now)}', summary: s),
      const SizedBox(height: Space.md),
      Row(
        children: [
          Expanded(child: StatTile(value: '${s.completed.length}', label: 'Completed')),
          const SizedBox(width: Space.sm),
          Expanded(child: StatTile(value: '${s.missed}', label: 'Missed')),
          const SizedBox(width: Space.sm),
          Expanded(
              child: StatTile(
                  value: s.completed.isEmpty ? '–' : Fmt.tk(s.income ~/ s.completed.length), label: 'Average')),
        ],
      ),
      const SectionHeader(title: 'Where the money went'),
      if (types.isEmpty)
        const Text('No expenses this month. Add rent, staff, supplies and bills to see your real profit.',
            style: TextStyle(color: AppColors.textMuted, height: 1.4))
      else
        AppCard(
          child: Column(
            children: [
              for (final (i, e) in types.indexed) ...[
                if (i > 0) const SizedBox(height: Space.md),
                Row(
                  children: [
                    Icon(_icon(e.key), size: 20, color: AppColors.textMuted),
                    const SizedBox(width: Space.md),
                    Expanded(
                      child: Column(
                        children: [
                          Row(
                            children: [
                              Expanded(child: Text(e.key.label)),
                              Text(Fmt.tk(e.value), style: const TextStyle(fontWeight: FontWeight.w700)),
                            ],
                          ),
                          const SizedBox(height: 5),
                          LinearProgressIndicator(
                            value: e.value / types.first.value,
                            minHeight: 6,
                            color: _expenseColor,
                            backgroundColor: AppColors.surfaceMuted,
                            borderRadius: BorderRadius.circular(4),
                          ),
                        ],
                      ),
                    ),
                  ],
                ),
              ],
            ],
          ),
        ),
      const SectionHeader(title: 'Expenses this month'),
      _ExpenseList(expenses: expenses, from: s.from, to: s.to, empty: 'Nothing added yet.'),
      _addButton(),
    ];
  }

  List<Widget> _halfYear(List<Booking> bookings, List<Expense> expenses) {
    final now = DateTime.now();
    final months = [
      for (var i = 5; i >= 0; i--) MoneySummary.month(bookings, expenses, DateTime(now.year, now.month - i), now),
    ];
    final profit = months.fold(0, (sum, m) => sum + m.profit);
    final top = months.fold(0, (max, m) => [max, m.income, m.spent].reduce((a, b) => a > b ? a : b));
    // Round the axis up to 1, 2, 4, 5 or 10 times a power of ten so the grid lines are easy to read.
    var step = 100.0;
    while (step * 4 < top) {
      step *= step.toStringAsFixed(0).startsWith('2') ? 2.5 : 2;
    }
    Widget cell(String t, {bool bold = false, TextAlign align = TextAlign.right}) => Expanded(
          child: Text(t,
              textAlign: align,
              maxLines: 1,
              style: TextStyle(fontSize: 13, fontWeight: bold ? FontWeight.w700 : FontWeight.w400)),
        );
    String n(int v) => Fmt.tk(v).replaceFirst('Tk ', '');
    return [
      AppCard(
        child: Column(
          crossAxisAlignment: CrossAxisAlignment.start,
          children: [
            Text('Profit, ${Fmt.month(months.first.from)} to ${Fmt.month(now)}',
                style: const TextStyle(color: AppColors.textMuted)),
            Text(Fmt.tk(profit), style: Theme.of(context).textTheme.headlineMedium),
            const SizedBox(height: Space.sm),
            const Row(children: [
              _Legend(_incomeColor, 'Income'),
              SizedBox(width: Space.lg),
              _Legend(_expenseColor, 'Expenses'),
            ]),
            const SizedBox(height: Space.lg),
            SizedBox(
              height: 180,
              child: BarChart(
                BarChartData(
                  maxY: step * 4,
                  alignment: BarChartAlignment.spaceAround,
                  borderData: FlBorderData(show: false),
                  gridData: FlGridData(
                    drawVerticalLine: false,
                    horizontalInterval: step,
                    getDrawingHorizontalLine: (_) => const FlLine(color: AppColors.border, strokeWidth: 1),
                  ),
                  titlesData: FlTitlesData(
                    topTitles: const AxisTitles(),
                    rightTitles: const AxisTitles(),
                    leftTitles: AxisTitles(
                      sideTitles: SideTitles(
                        showTitles: true,
                        reservedSize: 38,
                        interval: step,
                        getTitlesWidget: (v, _) => Text(
                          v >= 1000 ? '${(v / 1000).toStringAsFixed(v % 1000 == 0 ? 0 : 1)}k' : v.toStringAsFixed(0),
                          style: const TextStyle(fontSize: 11, color: AppColors.textMuted),
                        ),
                      ),
                    ),
                    bottomTitles: AxisTitles(
                      sideTitles: SideTitles(
                        showTitles: true,
                        reservedSize: 24,
                        getTitlesWidget: (v, _) => Padding(
                          padding: const EdgeInsets.only(top: 6),
                          child: Text(Fmt.month(months[v.toInt()].from),
                              style: const TextStyle(fontSize: 11, color: AppColors.textMuted)),
                        ),
                      ),
                    ),
                  ),
                  barTouchData: BarTouchData(
                    touchTooltipData: BarTouchTooltipData(
                      getTooltipColor: (_) => AppColors.text,
                      getTooltipItem: (group, _, rod, i) => BarTooltipItem(
                        '${i == 0 ? 'Income' : 'Expenses'}\n${Fmt.tk(rod.toY.round())}',
                        const TextStyle(color: Colors.white, fontSize: 12, fontWeight: FontWeight.w700),
                      ),
                    ),
                  ),
                  barGroups: [
                    for (final (i, m) in months.indexed)
                      BarChartGroupData(x: i, barsSpace: 2, barRods: [
                        for (final (value, color) in [(m.income, _incomeColor), (m.spent, _expenseColor)])
                          BarChartRodData(
                            toY: value.toDouble(),
                            width: 13,
                            color: color,
                            borderRadius: const BorderRadius.vertical(top: Radius.circular(4)),
                          ),
                      ]),
                  ],
                ),
              ),
            ),
          ],
        ),
      ),
      const SizedBox(height: Space.md),
      AppCard(
        child: Column(
          children: [
            Row(children: [cell('Month', align: TextAlign.left), cell('Income'), cell('Expenses'), cell('Profit')]),
            for (final m in months.reversed) ...[
              const Divider(height: 17),
              Row(children: [
                cell(Fmt.month(m.from), align: TextAlign.left),
                cell(n(m.income)),
                cell(n(m.spent)),
                cell(n(m.profit), bold: true),
              ]),
            ],
          ],
        ),
      ),
      const SizedBox(height: Space.lg),
      PrimaryButton(
        label: 'Copy report',
        icon: PhosphorIconsRegular.copy,
        secondary: true,
        onPressed: () async {
          final messenger = ScaffoldMessenger.of(context);
          await Clipboard.setData(ClipboardData(
              text: [
            'Month\tIncome (Tk)\tExpenses (Tk)\tProfit (Tk)',
            for (final m in months) '${Fmt.monthYear(m.from)}\t${m.income}\t${m.spent}\t${m.profit}',
          ].join('\n')));
          messenger.showSnackBar(const SnackBar(content: Text('Copied. Paste it into a message or a spreadsheet.')));
        },
      ),
    ];
  }
}

class _Legend extends StatelessWidget {
  const _Legend(this.color, this.label);

  final Color color;
  final String label;

  @override
  Widget build(BuildContext context) => Row(
        children: [
          Container(
              width: 10, height: 10, decoration: BoxDecoration(color: color, borderRadius: BorderRadius.circular(3))),
          const SizedBox(width: 6),
          Text(label, style: const TextStyle(fontSize: 13)),
        ],
      );
}

class _ProfitCard extends StatelessWidget {
  const _ProfitCard({required this.title, required this.summary});

  final String title;
  final MoneySummary summary;

  @override
  Widget build(BuildContext context) {
    Widget part(String label, int amount) => Expanded(
          child: Column(
            crossAxisAlignment: CrossAxisAlignment.start,
            children: [
              Text(label, style: const TextStyle(fontSize: 13)),
              Text(Fmt.tk(amount), style: const TextStyle(fontSize: 17, fontWeight: FontWeight.w700)),
            ],
          ),
        );
    return Container(
      padding: const EdgeInsets.all(Space.screen),
      decoration: BoxDecoration(color: AppColors.lavender, borderRadius: BorderRadius.circular(Radii.lg)),
      child: Column(
        crossAxisAlignment: CrossAxisAlignment.start,
        children: [
          Text(title),
          Text(Fmt.tk(summary.profit), style: Theme.of(context).textTheme.headlineLarge),
          const Divider(height: Space.xl, color: Color(0xFFC5BBE6)),
          Row(children: [part('Income', summary.income), part('Expenses', summary.spent)]),
        ],
      ),
    );
  }
}

class _ExpenseList extends ConsumerWidget {
  const _ExpenseList({required this.expenses, required this.from, required this.to, required this.empty});

  final List<Expense> expenses;
  final DateTime from;
  final DateTime to;
  final String empty;

  Future<void> _remove(BuildContext context, WidgetRef ref, Expense e) async {
    final stop = e.repeats && e.repeatUntil == null;
    final sure = await confirmAction(
      context,
      title: stop ? 'Stop repeating ${e.type.label.toLowerCase()}?' : 'Delete this expense?',
      message: stop
          ? '${Fmt.tk(e.amount)} is no longer counted in the coming months. Earlier months stay the same.'
          : '${e.type.label}, ${Fmt.tk(e.amount)}. This cannot be undone.',
      action: stop ? 'Stop repeating' : 'Delete',
    );
    if (!sure || !context.mounted) return;
    final db = ref.read(databaseServiceProvider);
    final ok = await runWithSnack(ref, context, () => stop ? db.stopRepeating(e.id) : db.deleteExpense(e.id),
        success: stop ? 'It no longer repeats' : 'Expense deleted');
    if (ok) ref.invalidate(expensesProvider);
  }

  @override
  Widget build(BuildContext context, WidgetRef ref) {
    final rows = [
      for (final e in expenses)
        for (final day in e.datesBetween(from, to)) (day, e),
    ]..sort((a, b) => b.$1.compareTo(a.$1));
    if (rows.isEmpty) return Text(empty, style: const TextStyle(color: AppColors.textMuted));
    return AppCard(
      padding: const EdgeInsets.fromLTRB(Space.lg, Space.xs, Space.xs, Space.xs),
      child: Column(
        children: [
          for (final (day, e) in rows)
            Row(
              children: [
                Icon(_icon(e.type), size: 20, color: AppColors.textMuted),
                const SizedBox(width: Space.md),
                Expanded(
                  child: Column(
                    crossAxisAlignment: CrossAxisAlignment.start,
                    children: [
                      Text(e.note.isEmpty ? e.type.label : e.note,
                          maxLines: 1,
                          overflow: TextOverflow.ellipsis,
                          style: const TextStyle(fontWeight: FontWeight.w500)),
                      Text([Fmt.shortDate(day), if (e.repeats && e.repeatUntil == null) 'every month'].join(' · '),
                          style: const TextStyle(fontSize: 13, color: AppColors.textMuted)),
                    ],
                  ),
                ),
                Text(Fmt.tk(e.amount), style: const TextStyle(fontWeight: FontWeight.w700)),
                IconButton(
                  tooltip: 'Remove ${e.type.label}',
                  icon: const Icon(PhosphorIconsRegular.trash, size: 18, color: AppColors.textMuted),
                  onPressed: () => _remove(context, ref, e),
                ),
              ],
            ),
        ],
      ),
    );
  }
}

Future<void> _showExpenseSheet(BuildContext context) => showModalBottomSheet(
      context: context,
      isScrollControlled: true,
      backgroundColor: AppColors.surface,
      builder: (_) => const _ExpenseSheet(),
    );

class _ExpenseSheet extends ConsumerStatefulWidget {
  const _ExpenseSheet();

  @override
  ConsumerState<_ExpenseSheet> createState() => _ExpenseSheetState();
}

class _ExpenseSheetState extends ConsumerState<_ExpenseSheet> {
  final _formKey = GlobalKey<FormState>();
  final _amount = TextEditingController();
  final _note = TextEditingController();
  ExpenseType _type = ExpenseType.supplies;
  DateTime _date = Fmt.day(DateTime.now());
  bool _repeats = false;
  bool _saving = false;

  @override
  void dispose() {
    _amount.dispose();
    _note.dispose();
    super.dispose();
  }

  Future<void> _pickDate() async {
    final now = DateTime.now();
    final picked =
        await showDatePicker(context: context, initialDate: _date, firstDate: DateTime(now.year - 1), lastDate: now);
    if (picked != null) setState(() => _date = Fmt.day(picked));
  }

  Future<void> _save() async {
    if (!_formKey.currentState!.validate()) return;
    final nav = Navigator.of(context);
    setState(() => _saving = true);
    final ok = await runWithSnack(
      ref,
      context,
      () => ref.read(databaseServiceProvider).addExpense(Expense(
            type: _type,
            amount: int.parse(_amount.text.trim()),
            date: _date,
            note: _note.text.trim(),
            repeats: _repeats,
          )),
      success: 'Expense saved',
    );
    if (ok) ref.invalidate(expensesProvider);
    if (mounted) setState(() => _saving = false);
    if (ok) nav.pop();
  }

  @override
  Widget build(BuildContext context) {
    return SafeArea(
      child: SingleChildScrollView(
        padding:
            EdgeInsets.fromLTRB(Space.screen, 0, Space.screen, Space.screen + MediaQuery.viewInsetsOf(context).bottom),
        child: Form(
          key: _formKey,
          child: Column(
            mainAxisSize: MainAxisSize.min,
            crossAxisAlignment: CrossAxisAlignment.start,
            children: [
              Text('Add expense', style: Theme.of(context).textTheme.titleLarge),
              const SizedBox(height: Space.lg),
              AppTextField(
                label: 'Amount (Tk)',
                hint: 'e.g. 850',
                controller: _amount,
                keyboardType: TextInputType.number,
                validator: (v) {
                  final n = int.tryParse(v?.trim() ?? '');
                  return n == null || n < 1 || n > 100000000 ? 'Enter an amount in Taka' : null;
                },
              ),
              const SizedBox(height: Space.lg),
              ColumnsWrap(
                minWidth: 96,
                maxColumns: 3,
                spacing: Space.sm,
                children: [
                  for (final t in ExpenseType.values)
                    ChoiceTile(
                      selected: _type == t,
                      semanticLabel: t.label,
                      onTap: () => setState(() => _type = t),
                      child: Column(
                        children: [
                          Icon(_icon(t), size: 22, color: AppColors.text),
                          const SizedBox(height: 2),
                          Text(t.label, maxLines: 1, style: const TextStyle(fontWeight: FontWeight.w700)),
                        ],
                      ),
                    ),
                ],
              ),
              const SizedBox(height: Space.sm),
              ListTile(
                contentPadding: EdgeInsets.zero,
                leading: const Icon(PhosphorIconsRegular.calendarBlank),
                title: Text(Fmt.date(_date)),
                trailing: TextButton(onPressed: _pickDate, child: const Text('Change')),
                onTap: _pickDate,
              ),
              AppTextField(label: 'Note (optional)', hint: 'e.g. Shampoo and towels', controller: _note),
              SwitchListTile(
                contentPadding: EdgeInsets.zero,
                title: const Text('Repeat every month'),
                subtitle: const Text('For rent, salaries and other fixed costs'),
                value: _repeats,
                onChanged: (v) => setState(() => _repeats = v),
              ),
              const SizedBox(height: Space.sm),
              PrimaryButton(label: 'Save expense', loading: _saving, onPressed: _save),
            ],
          ),
        ),
      ),
    );
  }
}
