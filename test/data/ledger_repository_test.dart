import 'package:aay_byay/data/db/database.dart';
import 'package:aay_byay/data/repositories/ledger_repository.dart';
import 'package:aay_byay/domain/budget.dart';
import 'package:aay_byay/domain/entities.dart';
import 'package:aay_byay/domain/validation.dart';
import 'package:drift/native.dart';
import 'package:flutter_test/flutter_test.dart';

void main() {
  late AppDatabase db;
  late LedgerRepository repo;
  final now = DateTime(2026, 5, 10, 12);

  setUp(() {
    db = AppDatabase(NativeDatabase.memory());
    repo = LedgerRepository(db, now: () => now);
  });
  tearDown(() => db.close());

  TransactionDraft draft(
    String id, {
    TxType type = TxType.expense,
    int amount = 5000,
    String? category = 'food',
    String? to,
    DateTime? at,
    String description = '',
  }) => TransactionDraft(
    id: id,
    type: type,
    amount: amount,
    categoryId: category,
    accountId: 'cash',
    toAccountId: to,
    method: PaymentMethod.cash,
    occurredAt: at ?? now,
    description: description,
  );
  Future<List<String>> ids(TransactionFilter f) async => [
    for (final e in await repo.watchTransactions(f).first) e.id,
  ];
  Future<int> total() async => (await repo.watchBalances().first).total;

  test('a new database has default accounts and categories', () async {
    expect(await repo.watchAccounts().first, hasLength(3));
    final c = await repo.watchCategories().first;
    expect(c.where((c) => c.type == TxType.income), hasLength(6));
    expect(c.where((c) => c.type == TxType.expense), hasLength(10));
  });

  test('balance follows create, edit, delete and restore', () async {
    await repo.setOpeningBalance('cash', 100000);
    await repo.saveTransaction(
      draft('i', type: TxType.income, amount: 20000, category: 'salary'),
    );
    await repo.saveTransaction(draft('e'));
    expect(await total(), 115000);
    await repo.saveTransaction(draft('e', amount: 7000));
    expect(await total(), 113000);
    await repo.deleteTransaction('e');
    expect(await total(), 120000);
    expect(await ids(const TransactionFilter()), ['i']);
    await repo.restoreTransaction('e');
    expect(await total(), 113000);
  });

  test('transfers keep the total', () async {
    await repo.setOpeningBalance('cash', 1000);
    await repo.saveTransaction(
      draft(
        't',
        type: TxType.transfer,
        amount: 400,
        category: null,
        to: 'bank',
      ),
    );
    final b = await repo.watchBalances().first;
    expect(
      (b.byAccount['cash'], b.byAccount['bank'], b.total),
      (600, 400, 1000),
    );
  });

  test('the balance stream emits after each change', () async {
    final seen = expectLater(
      repo.watchBalances().map((b) => b.total),
      emitsThrough(-5000),
    );
    await repo.saveTransaction(draft('a'));
    await seen;
  });

  test('saving the same form twice stores one transaction', () async {
    await Future.wait([
      repo.saveTransaction(draft('a')),
      repo.saveTransaction(draft('a')),
    ]);
    expect(await ids(const TransactionFilter()), ['a']);
  });

  test(
    'likely duplicates are found, but not the row itself or distant ones',
    () async {
      await repo.saveTransaction(draft('a'));
      expect(
        await repo.hasLikelyDuplicate(
          draft('b', at: now.subtract(const Duration(minutes: 5))),
        ),
        isTrue,
      );
      expect(await repo.hasLikelyDuplicate(draft('a')), isFalse);
      expect(await repo.hasLikelyDuplicate(draft('b', amount: 1)), isFalse);
      expect(
        await repo.hasLikelyDuplicate(draft('b', at: DateTime(2026, 5, 9))),
        isFalse,
      );
      await repo.deleteTransaction('a');
      expect(await repo.hasLikelyDuplicate(draft('b')), isFalse);
    },
  );

  test('bad input never reaches the table', () async {
    await expectLater(
      repo.saveTransaction(draft('a', amount: 0)),
      throwsA(isA<ValidationException>()),
    );
    await expectLater(
      repo.saveTransaction(draft('a', category: 'salary')),
      throwsA(isA<ValidationException>()),
    );
    await expectLater(repo.deleteTransaction('missing'), throwsStateError);
    expect(await ids(const TransactionFilter()), isEmpty);
  });

  test('filters and search', () async {
    await repo.saveTransaction(draft('a', description: 'Weekly Bazar 100%'));
    await repo.saveTransaction(
      draft(
        'b',
        type: TxType.income,
        amount: 99900,
        category: 'salary',
        at: DateTime(2026, 5, 1),
      ),
    );
    await repo.saveTransaction(
      draft(
        't',
        type: TxType.transfer,
        category: null,
        to: 'bank',
        at: DateTime(2026, 4, 30, 23, 59),
      ),
    );
    expect(await ids(const TransactionFilter()), ['a', 'b', 't']);
    expect(await ids(const TransactionFilter(type: TxType.income)), ['b']);
    expect(await ids(const TransactionFilter(categoryId: 'food')), ['a']);
    expect(
      await ids(const TransactionFilter(method: PaymentMethod.card)),
      isEmpty,
    );
    expect(
      await ids(
        TransactionFilter(
          range: DateRange(DateTime(2026, 5), DateTime(2026, 6)),
        ),
      ),
      ['a', 'b'],
    );
    expect(await ids(const TransactionFilter(search: 'bazar')), ['a']);
    expect(await ids(const TransactionFilter(search: '%')), ['a']);
    expect(await ids(const TransactionFilter(search: 'বেতন')), ['b']);
    expect(await ids(const TransactionFilter(search: '৯৯৯')), ['b']);
    expect(await ids(const TransactionFilter(limit: 1)), ['a']);
  });

  test('setting a budget twice in a month keeps one limit', () async {
    await repo.setBudget(202605, null, 100);
    await repo.setBudget(202605, null, 200);
    expect(effectiveLimits(await repo.watchBudgetLimits().first, 202605), {
      null: 200,
    });
  });

  test('removing sample data keeps what the user entered or edited', () async {
    await repo.saveTransaction(draft('mine'));
    await repo.loadSampleData();
    final all = await repo.watchTransactions(const TransactionFilter()).first;
    expect(all.length, greaterThan(100));
    expect(all.any((e) => e.occurredAt.isAfter(now)), isFalse);
    await repo.saveTransaction(
      draft('sample-0', type: TxType.income, category: 'salary'),
    );
    await repo.removeSampleData();
    expect((await ids(const TransactionFilter())).toSet(), {
      'mine',
      'sample-0',
    });
    expect(await repo.watchHasSampleData().first, isFalse);
  });
}
