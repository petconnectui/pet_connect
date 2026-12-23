import '../../core/utils/format.dart';
import '../../models/booking.dart';
import '../../models/expense.dart';

/// Income, expenses and profit of one period. Income is the price of every completed visit.
class MoneySummary {
  MoneySummary(List<Booking> bookings, List<Expense> expenses, this.from, this.to) {
    final inside = bookings.where((b) => !b.date.isBefore(from) && !b.date.isAfter(to));
    completed = [...inside.where((b) => b.status == BookingStatus.completed)];
    missed = inside.where((b) => b.status == BookingStatus.missed).length;
    income = completed.fold(0, (sum, b) => sum + b.price);
    for (final e in expenses) {
      final total = e.amount * e.datesBetween(from, to).length;
      if (total > 0) byType[e.type] = (byType[e.type] ?? 0) + total;
    }
    spent = byType.values.fold(0, (sum, amount) => sum + amount);
  }

  /// From the first day of the month until today, or the whole month when it is over.
  factory MoneySummary.month(List<Booking> bookings, List<Expense> expenses, DateTime month, DateTime today) {
    final end = DateTime(month.year, month.month + 1, 0);
    return MoneySummary(
        bookings, expenses, DateTime(month.year, month.month), end.isAfter(today) ? Fmt.day(today) : end);
  }

  final DateTime from;
  final DateTime to;
  late final List<Booking> completed;
  late final int missed;
  late final int income;
  late final int spent;
  final Map<ExpenseType, int> byType = {};

  int get profit => income - spent;
}
