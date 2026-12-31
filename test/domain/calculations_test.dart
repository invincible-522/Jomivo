import 'package:aay_byay/domain/budget.dart';
import 'package:aay_byay/domain/csv.dart';
import 'package:aay_byay/domain/entities.dart';
import 'package:aay_byay/domain/ledger.dart';
import 'package:aay_byay/domain/period.dart';
import 'package:aay_byay/domain/report.dart';
import 'package:aay_byay/domain/validation.dart';
import 'package:flutter_test/flutter_test.dart';

const cash = Account(
  id: 'cash',
  nameBn: 'নগদ',
  nameEn: 'Cash',
  type: AccountType.cash,
  openingBalance: 10000,
);
const bank = Account(
  id: 'bank',
  nameBn: 'ব্যাংক',
  nameEn: 'Bank',
  type: AccountType.bank,
  openingBalance: 50000,
);
Category cat(String id, [TxType t = TxType.expense]) => Category(
  id: id,
  nameBn: id,
  nameEn: id,
  type: t,
  iconKey: 'other',
  colorValue: 0,
);

var _n = 0;
TransactionEntry tx(
  TxType type,
  int amount,
  DateTime at, {
  String category = 'food',
  String description = '',
}) => TransactionEntry(
  id: '${_n++}',
  type: type,
  amount: amount,
  account: cash,
  toAccount: type == TxType.transfer ? bank : null,
  category: type == TxType.transfer ? null : cat(category, type),
  method: PaymentMethod.cash,
  occurredAt: at,
  description: description,
);

void main() {
  final d = DateTime(2026, 5, 10, 12);

  group('balance', () {
    test('is opening + income - expense', () {
      final b = computeBalances(
        [cash, bank],
        const [
          MovementSum(TxType.income, 'cash', null, 5000),
          MovementSum(TxType.expense, 'cash', null, 2000),
          MovementSum(TxType.expense, 'bank', null, 60000),
        ],
      );
      expect(b.byAccount, {'cash': 13000, 'bank': -10000});
      expect(b.total, 3000);
    });
    test(
      'a transfer moves money and changes neither total, income nor expense',
      () {
        final b = computeBalances(
          [cash, bank],
          const [MovementSum(TxType.transfer, 'bank', 'cash', 20000)],
        );
        expect(b.byAccount, {'cash': 30000, 'bank': 30000});
        expect(b.total, 60000);
        final t = Totals.of([tx(TxType.transfer, 20000, d)]);
        expect((t.income, t.expense, t.net), (0, 0, 0));
      },
    );
  });

  test('savings rate has no value without income', () {
    expect(const Totals(expense: 10).savingsRate, isNull);
    expect(const Totals(income: 200, expense: 50).savingsRate, 0.75);
    expect(const Totals(income: 100, expense: 150).savingsRate, -0.5);
  });

  group('periods', () {
    test('weeks run Sunday to Saturday', () {
      // 13 May 2026 is a Wednesday.
      final p = Period.containing(PeriodKind.week, DateTime(2026, 5, 13));
      expect(p.start, DateTime(2026, 5, 10));
      expect(p.lastDay, DateTime(2026, 5, 16));
      expect(
        Period.containing(PeriodKind.week, DateTime(2026, 5, 10)).start,
        DateTime(2026, 5, 10),
      );
    });
    test('months cross year ends', () {
      final p = Period.containing(PeriodKind.month, DateTime(2026, 1, 31));
      expect(p.shift(-1).start, DateTime(2025, 12));
      expect(p.shift(1).range.end, DateTime(2026, 3));
    });
    test('buckets cover every period exactly once', () {
      final periods = [
        for (final k in PeriodKind.values)
          if (k != PeriodKind.custom)
            Period.containing(k, DateTime(2028, 2, 29)),
        for (final n in [1, 5, 8, 9, 56, 57, 400])
          Period.custom(DateTime(2026, 1, 20), DateTime(2026, 1, 19 + n)),
      ];
      for (final p in periods) {
        final b = p.buckets();
        expect(b.first.range.start, p.range.start);
        expect(b.last.range.end, p.range.end);
        for (var i = 1; i < b.length; i++) {
          expect(b[i].range.start, b[i - 1].range.end);
        }
      }
    });
    test(
      'a running period is compared with the same days of the previous one',
      () {
        final p = Period.containing(PeriodKind.month, d);
        expect(
          p.comparisonRange(d),
          DateRange(DateTime(2026, 4), DateTime(2026, 4, 11)),
        );
        expect(
          p.comparisonRange(DateTime(2026, 6, 2)),
          DateRange(DateTime(2026, 4), DateTime(2026, 5)),
        );
        // 31 March against a 28-day February stops at the end of February.
        final march = Period.containing(
          PeriodKind.month,
          DateTime(2026, 3, 31),
        );
        expect(
          march.comparisonRange(DateTime(2026, 3, 31)).end,
          DateTime(2026, 3),
        );
      },
    );
  });

  test('report totals, buckets, categories and comparison agree', () {
    final entries = [
      tx(TxType.income, 100000, DateTime(2026, 5, 1)),
      tx(TxType.expense, 3000, DateTime(2026, 5, 1)),
      tx(TxType.expense, 1000, DateTime(2026, 5, 9), category: 'rent'),
      tx(TxType.transfer, 9999, DateTime(2026, 5, 9)),
      tx(TxType.expense, 2000, DateTime(2026, 4, 10, 23, 59)),
      tx(TxType.expense, 7000, DateTime(2026, 4, 11)), // past the cut
    ];
    final r = Report.build(
      period: Period.containing(PeriodKind.month, d),
      entries: entries,
      now: d,
    );
    expect((r.totals.income, r.totals.expense), (100000, 4000));
    expect(r.previous.expense, 2000);
    expect(r.buckets.fold(0, (a, b) => a + b.totals.expense), 4000);
    expect(
      [for (final c in r.expenseByCategory) (c.category.id, c.share)],
      [('food', 0.75), ('rent', 0.25)],
    );
    expect(relativeChange(4000, 2000), 1.0);
    expect(relativeChange(4000, 0), isNull);
    expect(relativeChange(50, -100), 1.5);
  });

  group('budget', () {
    const limits = [
      BudgetLimit(202604, null, 5000),
      BudgetLimit(202604, 'food', 1000),
      BudgetLimit(202606, 'food', 0),
      BudgetLimit(202606, null, 9000),
    ];
    test('limits carry forward until changed or removed', () {
      expect(effectiveLimits(limits, 202603), isEmpty);
      expect(effectiveLimits(limits, 202605), {null: 5000, 'food': 1000});
      expect(effectiveLimits(limits, 202607), {null: 9000});
    });
    test('counts expenses only and finds alerts', () {
      final o = BudgetOverview.build(
        month: 202605,
        limits: limits,
        categories: [cat('food'), cat('rent')],
        monthEntries: [
          tx(TxType.expense, 800, d),
          tx(TxType.expense, 300, d, category: 'rent'),
          tx(TxType.income, 99999, d),
          tx(TxType.transfer, 99999, d),
        ],
      );
      expect(o.overall!.spent, 1100);
      expect(o.overall!.remaining, 3900);
      expect(o.alerts.single.category!.id, 'food');
      expect(o.alerts.single.level, BudgetLevel.warning);
    });
    test('level boundaries', () {
      BudgetLevel at(int spent) =>
          BudgetProgress(limit: 100, spent: spent).level;
      expect(
        [at(79), at(80), at(100), at(101)],
        [
          BudgetLevel.healthy,
          BudgetLevel.warning,
          BudgetLevel.warning,
          BudgetLevel.exceeded,
        ],
      );
    });
  });

  test('validation', () {
    TransactionDraft draft({
      TxType type = TxType.expense,
      int amount = 1,
      String? c = 'food',
      String? to,
      DateTime? at,
    }) => TransactionDraft(
      id: 'x',
      type: type,
      amount: amount,
      accountId: 'cash',
      categoryId: c,
      toAccountId: to,
      method: PaymentMethod.cash,
      occurredAt: at ?? d,
    );
    ValidationIssue? check(TransactionDraft x) => validateDraft(x, now: d);
    expect(check(draft()), isNull);
    expect(check(draft(amount: 0)), ValidationIssue.amountRequired);
    expect(check(draft(c: null)), ValidationIssue.categoryRequired);
    expect(
      check(draft(at: d.add(const Duration(hours: 1)))),
      ValidationIssue.futureDate,
    );
    expect(
      check(draft(type: TxType.transfer, c: null)),
      ValidationIssue.destinationRequired,
    );
    expect(
      check(draft(type: TxType.transfer, c: null, to: 'cash')),
      ValidationIssue.sameAccount,
    );
  });

  test('CSV quotes text and defuses spreadsheet formulas', () {
    final csv = transactionsToCsv(
      [
        tx(
          TxType.expense,
          12550,
          DateTime(2026, 5, 1, 9, 5),
          description: 'চাল, "ডাল"',
        ),
        tx(TxType.expense, 1, d, description: '=1+1'),
      ],
      header: ['a'],
      typeName: (t) => t.name,
      methodName: (m) => m.name,
      categoryName: (c) => c.nameEn,
      accountName: (a) => a.nameEn,
    );
    expect(csv.codeUnitAt(0), 0xFEFF);
    expect(
      csv,
      contains(
        '2026-05-01 09:05,expense,food,125.50,Cash,,cash,"চাল, ""ডাল""",',
      ),
    );
    expect(csv, contains("'=1+1"));
  });
}
