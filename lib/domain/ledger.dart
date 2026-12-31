import 'entities.dart';

/// Income and expense for some set of transactions. Transfers never count.
class Totals {
  const Totals({this.income = 0, this.expense = 0});

  factory Totals.of(Iterable<TransactionEntry> entries) {
    var income = 0, expense = 0;
    for (final e in entries) {
      switch (e.type) {
        case TxType.income:
          income += e.amount;
        case TxType.expense:
          expense += e.amount;
        case TxType.transfer:
          break;
      }
    }
    return Totals(income: income, expense: expense);
  }

  final int income;
  final int expense;

  int get net => income - expense;

  /// Share of income kept, or null when there was no income to save from.
  double? get savingsRate => income == 0 ? null : net / income;
}

/// Sum of one transaction type for one (from, to) account pair.
class MovementSum {
  const MovementSum(this.type, this.accountId, this.toAccountId, this.amount);
  final TxType type;
  final String accountId;
  final String? toAccountId;
  final int amount;
}

/// Money that moved because of lending, borrowing or a repayment.
class DebtMovement {
  const DebtMovement(this.accountId, this.delta);
  final String accountId;
  final int delta;
}

class Balances {
  const Balances(this.byAccount);
  final Map<String, int> byAccount;
  int get total => byAccount.values.fold(0, (a, b) => a + b);
}

/// Balance = opening + income − expense, per account.
/// Lending and borrowing move real money too, but are neither income nor expense.
/// A transfer moves money between accounts and leaves the total unchanged.
Balances computeBalances(
  Iterable<Account> accounts,
  Iterable<MovementSum> movements, [
  Iterable<DebtMovement> debts = const [],
]) {
  final m = {for (final a in accounts) a.id: a.openingBalance};
  void add(String id, int delta) => m[id] = (m[id] ?? 0) + delta;
  for (final s in movements) {
    switch (s.type) {
      case TxType.income:
        add(s.accountId, s.amount);
      case TxType.expense:
        add(s.accountId, -s.amount);
      case TxType.transfer:
        add(s.accountId, -s.amount);
        add(s.toAccountId!, s.amount);
    }
  }
  for (final d in debts) {
    add(d.accountId, d.delta);
  }
  return Balances(m);
}
