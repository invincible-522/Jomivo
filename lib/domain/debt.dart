import 'entities.dart';
import 'validation.dart';

/// Which way the money went first.
enum DebtKind {
  lent,
  borrowed;

  /// Effect on the account when the debt starts; repayments do the opposite.
  int get startSign => this == lent ? -1 : 1;
}

enum DebtStatus { unpaid, partial, paid }

class DebtDraft {
  const DebtDraft({
    required this.id,
    required this.kind,
    required this.person,
    required this.amount,
    required this.startedOn,
    this.dueOn,
    this.accountId,
    this.notes = '',
  });

  final String id;
  final DebtKind kind;
  final String person;
  final int amount;
  final DateTime startedOn;
  final DateTime? dueOn;

  /// Null when the money should not touch any balance, such as an old debt
  /// already reflected in the opening balance.
  final String? accountId;
  final String notes;
}

class Repayment {
  const Repayment({
    required this.id,
    required this.amount,
    required this.paidOn,
    this.account,
  });
  final String id;
  final int amount;
  final DateTime paidOn;
  final Account? account;
}

/// Lending and borrowing. Never part of income or expense.
class Debt {
  const Debt({
    required this.id,
    required this.kind,
    required this.person,
    required this.amount,
    required this.startedOn,
    required this.repayments,
    this.dueOn,
    this.account,
    this.notes = '',
  });

  final String id;
  final DebtKind kind;
  final String person;
  final int amount;
  final DateTime startedOn;
  final DateTime? dueOn;
  final Account? account;
  final String notes;

  /// Newest first.
  final List<Repayment> repayments;

  int get repaid => repayments.fold(0, (a, r) => a + r.amount);
  int get outstanding => amount - repaid;
  double get ratio => repaid / amount;

  DebtStatus get status => outstanding <= 0
      ? DebtStatus.paid
      : repaid > 0
      ? DebtStatus.partial
      : DebtStatus.unpaid;

  /// Whole days until the due date; negative once overdue.
  int? daysLeft(DateTime now) =>
      dueOn == null ? null : calendarDays(now, dueOn!);

  static const remindWithinDays = 3;

  bool needsAttention(DateTime now) {
    final d = daysLeft(now);
    return status != DebtStatus.paid && d != null && d <= remindWithinDays;
  }
}

class DebtTotals {
  const DebtTotals({this.receivable = 0, this.payable = 0});

  factory DebtTotals.of(Iterable<Debt> debts) {
    int sum(DebtKind k) =>
        debts.where((d) => d.kind == k).fold(0, (a, d) => a + d.outstanding);
    return DebtTotals(
      receivable: sum(DebtKind.lent),
      payable: sum(DebtKind.borrowed),
    );
  }

  final int receivable;
  final int payable;

  int of(DebtKind k) => k == DebtKind.lent ? receivable : payable;
}

/// Open debts first, the most urgent on top; settled ones after, newest first.
List<Debt> sortDebts(Iterable<Debt> debts) => debts.toList()
  ..sort((a, b) {
    final aDone = a.status == DebtStatus.paid,
        bDone = b.status == DebtStatus.paid;
    if (aDone != bDone) return aDone ? 1 : -1;
    if (!aDone && a.dueOn != b.dueOn) {
      if (a.dueOn == null) return 1;
      if (b.dueOn == null) return -1;
      return a.dueOn!.compareTo(b.dueOn!);
    }
    return b.startedOn.compareTo(a.startedOn);
  });

int calendarDays(DateTime from, DateTime to) => DateTime.utc(
  to.year,
  to.month,
  to.day,
).difference(DateTime.utc(from.year, from.month, from.day)).inDays;

ValidationIssue? validateDebt(
  DebtDraft d, {
  required DateTime now,
  int alreadyRepaid = 0,
}) {
  if (d.person.trim().isEmpty) return ValidationIssue.nameRequired;
  if (amountIssue(d.amount) case final i?) return i;
  if (d.amount < alreadyRepaid) return ValidationIssue.amountBelowRepaid;
  if (calendarDays(now, d.startedOn) > 0) return ValidationIssue.futureDate;
  if (d.dueOn != null && calendarDays(d.startedOn, d.dueOn!) < 0) {
    return ValidationIssue.dueBeforeStart;
  }
  if (d.person.length > maxNameLength || d.notes.length > maxNotesLength) {
    return ValidationIssue.textTooLong;
  }
  return null;
}

ValidationIssue? validateRepayment(
  Debt debt,
  int amount,
  DateTime paidOn, {
  required DateTime now,
}) {
  if (amountIssue(amount) case final i?) return i;
  if (amount > debt.outstanding) return ValidationIssue.repaymentTooLarge;
  if (calendarDays(now, paidOn) > 0) return ValidationIssue.futureDate;
  if (calendarDays(debt.startedOn, paidOn) < 0) {
    return ValidationIssue.repaidBeforeStart;
  }
  return null;
}
