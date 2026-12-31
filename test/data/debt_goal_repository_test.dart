import 'package:aay_byay/data/db/database.dart';
import 'package:aay_byay/data/repositories/debt_repository.dart';
import 'package:aay_byay/data/repositories/goal_repository.dart';
import 'package:aay_byay/data/repositories/ledger_repository.dart';
import 'package:aay_byay/domain/debt.dart';
import 'package:aay_byay/domain/entities.dart';
import 'package:aay_byay/domain/goal.dart';
import 'package:aay_byay/domain/ledger.dart';
import 'package:aay_byay/domain/validation.dart';
import 'package:drift/native.dart';
import 'package:flutter_test/flutter_test.dart';

Matcher failsWith(ValidationIssue issue) =>
    throwsA(isA<ValidationException>().having((e) => e.issue, 'issue', issue));

void main() {
  late AppDatabase db;
  late LedgerRepository ledger;
  late DebtRepository debts;
  late GoalRepository goals;
  final now = DateTime(2026, 5, 10, 12);
  final today = DateTime(2026, 5, 10);

  setUp(() async {
    db = AppDatabase(NativeDatabase.memory());
    ledger = LedgerRepository(db, now: () => now);
    debts = DebtRepository(db, now: () => now);
    goals = GoalRepository(db, now: () => now);
    await ledger.setOpeningBalance('cash', 100000);
  });
  tearDown(() => db.close());

  Future<int> cash() async =>
      (await ledger.watchBalances().first).byAccount['cash']!;
  Future<DebtTotals> owed() async => DebtTotals.of(await debts.getDebts());
  DebtDraft draft({
    String id = 'd',
    DebtKind kind = DebtKind.lent,
    int amount = 50000,
    String? account = 'cash',
    DateTime? start,
    DateTime? due,
    String person = 'রহিম',
  }) => DebtDraft(
    id: id,
    kind: kind,
    person: person,
    amount: amount,
    startedOn: start ?? today,
    dueOn: due,
    accountId: account,
  );
  Future<void> repay(
    String id,
    int amount, {
    String? account = 'cash',
    DateTime? on,
    String debt = 'd',
  }) => debts.addRepayment(
    id: id,
    debtId: debt,
    amount: amount,
    paidOn: on ?? today,
    accountId: account,
  );

  test(
    'lending: cash falls, receivable rises, repayments reverse it',
    () async {
      await debts.saveDebt(draft());
      expect((await cash(), (await owed()).receivable), (50000, 50000));
      await repay('r1', 20000);
      expect((await cash(), (await owed()).receivable), (70000, 30000));
      expect((await debts.getDebts()).single.status, DebtStatus.partial);
      await repay('r2', 30000);
      expect((await cash(), (await owed()).receivable), (100000, 0));
      expect((await debts.getDebts()).single.status, DebtStatus.paid);
    },
  );

  test('borrowing: cash and payable rise, repayments lower both', () async {
    await debts.saveDebt(draft(kind: DebtKind.borrowed));
    expect((await cash(), (await owed()).payable), (150000, 50000));
    await repay('r1', 50000);
    expect((await cash(), (await owed()).payable), (100000, 0));
  });

  test('debts are never income, expense or transactions', () async {
    await debts.saveDebt(draft());
    await debts.saveDebt(draft(id: 'b', kind: DebtKind.borrowed));
    await repay('r', 100);
    final all = await ledger.getTransactions(const TransactionFilter());
    expect(all, isEmpty);
    expect(Totals.of(all).net, 0);
  });

  test('without an account the balance does not move', () async {
    await debts.saveDebt(draft(account: null));
    await repay('r', 10000, account: null);
    expect((await cash(), (await owed()).receivable), (100000, 40000));
  });

  test('cannot repay more than is owed, even with two taps at once', () async {
    await debts.saveDebt(draft());
    await expectLater(
      repay('x', 50001),
      failsWith(ValidationIssue.repaymentTooLarge),
    );
    final results = await Future.wait([
      for (final id in ['a', 'b'])
        repay(id, 30000).then((_) => true, onError: (_) => false),
    ]);
    expect(results.where((ok) => ok), hasLength(1));
    expect((await owed()).receivable, 20000);
    await repay('a', 30000); // same id again: ignored
    expect((await owed()).receivable, 20000);
  });

  test('editing keeps repayments and rejects impossible values', () async {
    await debts.saveDebt(draft(start: DateTime(2026, 5, 1)));
    await repay('r', 20000, on: DateTime(2026, 5, 5));
    await expectLater(
      debts.saveDebt(draft(amount: 19999, start: DateTime(2026, 5, 1))),
      failsWith(ValidationIssue.amountBelowRepaid),
    );
    await expectLater(
      debts.saveDebt(draft(start: DateTime(2026, 5, 6))),
      failsWith(ValidationIssue.repaidBeforeStart),
    );
    await debts.saveDebt(draft(amount: 60000, start: DateTime(2026, 5, 1)));
    expect((await owed()).receivable, 40000);
    expect(await cash(), 60000);
  });

  test('validation', () async {
    await expectLater(
      debts.saveDebt(draft(person: ' ')),
      failsWith(ValidationIssue.nameRequired),
    );
    await expectLater(
      debts.saveDebt(draft(amount: 0)),
      failsWith(ValidationIssue.amountRequired),
    );
    await expectLater(
      debts.saveDebt(draft(start: DateTime(2026, 5, 11))),
      failsWith(ValidationIssue.futureDate),
    );
    await expectLater(
      debts.saveDebt(draft(due: DateTime(2026, 5, 9))),
      failsWith(ValidationIssue.dueBeforeStart),
    );
    await debts.saveDebt(draft());
    await expectLater(
      repay('r', 1, on: DateTime(2026, 5, 9)),
      failsWith(ValidationIssue.repaidBeforeStart),
    );
  });

  test('deleting and restoring a debt takes its repayments along', () async {
    await debts.saveDebt(draft());
    await repay('r', 20000);
    await debts.deleteDebt('d');
    expect(await cash(), 100000);
    expect(await debts.getDebts(), isEmpty);
    await debts.restoreDebt('d');
    expect((await cash(), (await owed()).receivable), (70000, 30000));
    await debts.deleteRepayment('r');
    expect((await cash(), (await owed()).receivable), (50000, 50000));
  });

  test('balances, debts and goals watched together all see changes', () async {
    int? total;
    var debtCount = 0, goalCount = 0;
    final subs = [
      debts.watchDebts().listen((d) => debtCount = d.length),
      goals.watchGoals().listen((g) => goalCount = g.length),
      ledger.watchBalances().listen((b) => total = b.total),
    ];
    await pumpEventQueue();
    await goals.saveGoal(
      const GoalDraft(id: 'g', name: 'x', iconKey: 'car', target: 100),
    );
    await ledger.setOpeningBalance('cash', 200000);
    await debts.saveDebt(draft());
    await pumpEventQueue();
    expect((total, debtCount, goalCount), (150000, 1, 1));
    for (final s in subs) {
      await s.cancel();
    }
  });

  test('reminders and order', () async {
    await debts.saveDebt(draft(id: 'none'));
    await debts.saveDebt(
      draft(id: 'late', start: DateTime(2026, 4, 1), due: DateTime(2026, 5, 8)),
    );
    await debts.saveDebt(draft(id: 'soon', due: DateTime(2026, 5, 13)));
    await debts.saveDebt(draft(id: 'later', due: DateTime(2026, 5, 14)));
    await debts.saveDebt(draft(id: 'done', due: today));
    await repay('r', 50000, debt: 'done');
    final all = await debts.getDebts();
    expect(
      [for (final d in all) d.id],
      ['late', 'soon', 'later', 'none', 'done'],
    );
    expect(
      [
        for (final d in all)
          if (d.needsAttention(now)) d.id,
      ],
      ['late', 'soon'],
    );
    expect(all.first.daysLeft(now), -2);
  });

  group('goals', () {
    Goal goal(int saved, {DateTime? date}) => Goal(
      id: 'g',
      name: 'g',
      iconKey: 'car',
      target: 100000,
      targetDate: date,
      entries: [if (saved != 0) GoalEntry('e', saved, now)],
    );
    test(
      'saving, withdrawing and completing never touch the balance',
      () async {
        await goals.saveGoal(
          const GoalDraft(
            id: 'g',
            name: 'গাড়ি',
            iconKey: 'car',
            target: 100000,
          ),
          initial: 30000,
        );
        await goals.addEntry(id: 'e1', goalId: 'g', amount: 80000);
        await goals.addEntry(
          id: 'e1',
          goalId: 'g',
          amount: 80000,
        ); // repeated tap
        var g = (await goals.getGoals()).single;
        expect((g.saved, g.isComplete, g.remaining), (110000, true, 0));
        await goals.addEntry(id: 'e2', goalId: 'g', amount: -60000);
        g = (await goals.getGoals()).single;
        expect((g.saved, g.isComplete, g.entries.length), (50000, false, 3));
        await expectLater(
          goals.addEntry(id: 'e3', goalId: 'g', amount: -50001),
          failsWith(ValidationIssue.withdrawTooLarge),
        );
        expect(await cash(), 100000);
      },
    );
    test('editing does not record the first saving again', () async {
      const g = GoalDraft(id: 'g', name: 'x', iconKey: 'car', target: 100000);
      await goals.saveGoal(g, initial: 100);
      await goals.saveGoal(g, initial: 100);
      expect((await goals.getGoals()).single.saved, 100);
    });
    test('monthly amount needed', () {
      expect(goal(0).monthlyNeeded(now), isNull);
      expect(
        goal(100000, date: DateTime(2026, 9, 10)).monthlyNeeded(now),
        isNull,
      );
      expect(goal(0, date: DateTime(2026, 5, 9)).monthlyNeeded(now), isNull);
      expect(goal(0, date: DateTime(2026, 9, 10)).monthlyNeeded(now), 25000);
      expect(goal(0, date: DateTime(2026, 5, 20)).monthlyNeeded(now), 100000);
      // 1000 taka over 3 months is 333.33, rounded up to a whole taka.
      expect(goal(0, date: DateTime(2026, 8, 10)).monthlyNeeded(now), 33400);
    });
  });

  test(
    'removing sample data keeps sample debts and goals the user acted on',
    () async {
      await ledger.loadSampleData();
      expect(await debts.getDebts(), hasLength(4));
      expect((await goals.getGoals()).where((g) => g.isComplete), hasLength(1));
      await repay('mine', 100, debt: 'sample-debt-1');
      await goals.addEntry(id: 'mine', goalId: 'sample-goal-0', amount: 100);
      await ledger.removeSampleData();
      expect([for (final d in await debts.getDebts()) d.id], ['sample-debt-1']);
      expect([for (final g in await goals.getGoals()) g.id], ['sample-goal-0']);
    },
  );
}
