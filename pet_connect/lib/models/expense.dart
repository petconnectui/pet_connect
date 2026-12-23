/// The enum name is the value stored in the database.
enum ExpenseType {
  supplies('Supplies'),
  staff('Staff'),
  rent('Rent'),
  bills('Bills'),
  repair('Repair'),
  other('Other');

  const ExpenseType(this.label);

  final String label;
}

/// A row in `expenses`: money a business spent.
class Expense {
  const Expense({
    this.id = '',
    required this.type,
    required this.amount,
    required this.date,
    this.note = '',
    this.repeats = false,
    this.repeatUntil,
  });

  final String id;
  final ExpenseType type;
  final int amount;
  final DateTime date;
  final String note;

  /// Counted again every month on the same day, until [repeatUntil].
  final bool repeats;
  final DateTime? repeatUntil;

  factory Expense.fromMap(Map<String, dynamic> map) => Expense(
        id: map['id'] as String,
        type: ExpenseType.values.asNameMap()[map['type']] ?? ExpenseType.other,
        amount: (map['amount'] as num).toInt(),
        date: DateTime.parse(map['date'] as String),
        note: (map['note'] as String?) ?? '',
        repeats: (map['repeats'] as bool?) ?? false,
        repeatUntil: DateTime.tryParse((map['repeat_until'] as String?) ?? ''),
      );

  /// The days between [from] and [to] (both included) on which this money was spent.
  List<DateTime> datesBetween(DateTime from, DateTime to) {
    bool inside(DateTime d) => !d.isBefore(from) && !d.isAfter(to);
    if (!repeats) return [if (inside(date)) date];
    final days = <DateTime>[];
    for (var i = 0;; i++) {
      // The 31st becomes the last day of a shorter month.
      final lastDay = DateTime(date.year, date.month + i + 1, 0).day;
      final day = DateTime(date.year, date.month + i, date.day > lastDay ? lastDay : date.day);
      if (day.isAfter(to) || (repeatUntil != null && day.isAfter(repeatUntil!))) return days;
      if (inside(day)) days.add(day);
    }
  }
}
