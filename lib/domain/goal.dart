import 'debt.dart' show calendarDays;
import 'validation.dart';

class GoalDraft {
  const GoalDraft({
    required this.id,
    required this.name,
    required this.iconKey,
    required this.target,
    this.targetDate,
  });
  final String id;
  final String name;
  final String iconKey;
  final int target;
  final DateTime? targetDate;
}

/// Money put aside (positive) or taken back out (negative).
class GoalEntry {
  const GoalEntry(this.id, this.amount, this.at);
  final String id;
  final int amount;
  final DateTime at;
}

/// A goal earmarks money the user already has. It changes neither the balance
/// nor income and expense.
class Goal {
  const Goal({
    required this.id,
    required this.name,
    required this.iconKey,
    required this.target,
    required this.entries,
    this.targetDate,
  });

  final String id;
  final String name;
  final String iconKey;
  final int target;
  final DateTime? targetDate;

  /// Newest first.
  final List<GoalEntry> entries;

  int get saved => entries.fold(0, (a, e) => a + e.amount);
  int get remaining => saved >= target ? 0 : target - saved;
  double get ratio => saved / target;
  bool get isComplete => saved >= target;

  int? daysLeft(DateTime now) =>
      targetDate == null ? null : calendarDays(now, targetDate!);

  /// What to put aside each month to arrive on time, rounded up to a whole
  /// taka. Null without a future date or when nothing is left to save.
  int? monthlyNeeded(DateTime now) {
    final days = daysLeft(now);
    if (days == null || days <= 0 || isComplete) return null;
    final d = targetDate!;
    var months = (d.year - now.year) * 12 + d.month - now.month;
    if (d.day > now.day || months == 0) months++;
    final perMonth = (remaining + months - 1) ~/ months;
    return (perMonth + 99) ~/ 100 * 100;
  }
}

ValidationIssue? validateGoal(GoalDraft g, {required DateTime now}) {
  if (g.name.trim().isEmpty) return ValidationIssue.nameRequired;
  if (g.name.length > maxNameLength) return ValidationIssue.textTooLong;
  return amountIssue(g.target);
}
