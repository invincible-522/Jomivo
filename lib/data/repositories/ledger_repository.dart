import 'package:drift/drift.dart';

import '../../domain/budget.dart';
import '../../domain/entities.dart';
import '../../domain/ledger.dart';
import '../../domain/money.dart';
import '../../domain/validation.dart';
import '../db/database.dart';
import '../db/mapping.dart';
import '../db/seed.dart';

/// The only way the app reads or writes financial data.
class LedgerRepository {
  LedgerRepository(this._db, {this._now = DateTime.now});

  final AppDatabase _db;
  final DateTime Function() _now;

  // --- Reference data -------------------------------------------------------

  Stream<List<Account>> watchAccounts() =>
      (_db.select(_db.accounts)
            ..where((a) => a.deletedAt.isNull())
            ..orderBy([(a) => OrderingTerm(expression: a.sortOrder)]))
          .watch()
          .map((rows) => rows.map(accountFromRow).toList());

  Stream<List<Category>> watchCategories() =>
      (_db.select(_db.categories)
            ..where((c) => c.deletedAt.isNull())
            ..orderBy([
              (c) => OrderingTerm(expression: c.type),
              (c) => OrderingTerm(expression: c.sortOrder),
            ]))
          .watch()
          .map((rows) => rows.map(_category).toList());

  Future<void> setOpeningBalance(String accountId, int amount) async {
    if (amount.abs() > Money.maxMinor) {
      throw const ValidationException(ValidationIssue.amountTooLarge);
    }
    final n =
        await (_db.update(
          _db.accounts,
        )..where((a) => a.id.equals(accountId))).write(
          AccountsCompanion(
            openingBalance: Value(amount),
            updatedAt: Value(_now()),
            dirty: const Value(true),
          ),
        );
    if (n == 0) throw StateError('Account $accountId does not exist');
  }

  // --- Transactions ---------------------------------------------------------

  Stream<List<TransactionEntry>> watchTransactions(TransactionFilter f) =>
      _query(f).watch().map((rows) => rows.map(_entry).toList());

  Future<List<TransactionEntry>> getTransactions(TransactionFilter f) async =>
      (await _query(f).get()).map(_entry).toList();

  Stream<TransactionEntry?> watchTransaction(String id) {
    final q = _joined()
      ..where(
        _db.transactions.id.equals(id) & _db.transactions.deletedAt.isNull(),
      );
    return q.watchSingleOrNull().map((r) => r == null ? null : _entry(r));
  }

  /// Inserts or updates. The id is created with the form, not here, so saving
  /// the same form twice can never create two transactions.
  Future<void> saveTransaction(TransactionDraft d) async {
    final issue = validateDraft(d, now: _now());
    if (issue != null) throw ValidationException(issue);
    if (d.categoryId case final id?) {
      final c = await (_db.select(
        _db.categories,
      )..where((c) => c.id.equals(id))).getSingleOrNull();
      if (c == null || c.type != d.type) {
        throw const ValidationException(ValidationIssue.categoryRequired);
      }
    }
    await _db
        .into(_db.transactions)
        .insertOnConflictUpdate(
          TransactionsCompanion.insert(
            id: d.id,
            type: d.type,
            amount: d.amount,
            categoryId: Value(d.type == TxType.transfer ? null : d.categoryId),
            accountId: d.accountId,
            toAccountId: Value(
              d.type == TxType.transfer ? d.toAccountId : null,
            ),
            method: d.method,
            occurredAt: d.occurredAt,
            description: Value(d.description.trim()),
            notes: Value(d.notes.trim()),
            // An edited sample row belongs to the user from then on.
            isSample: const Value(false),
            updatedAt: _now(),
            dirty: const Value(true),
          ),
        );
  }

  /// A different transaction that looks like the same event entered twice.
  Future<bool> hasLikelyDuplicate(TransactionDraft d) async {
    const window = Duration(minutes: 10);
    final t = _db.transactions;
    final row =
        await (_db.select(t)
              ..where(
                (r) =>
                    r.id.equals(d.id).not() &
                    r.deletedAt.isNull() &
                    r.type.equalsValue(d.type) &
                    r.amount.equals(d.amount) &
                    r.accountId.equals(d.accountId) &
                    r.categoryId.equalsNullable(d.categoryId) &
                    r.toAccountId.equalsNullable(d.toAccountId) &
                    r.occurredAt.isBetweenValues(
                      d.occurredAt.subtract(window),
                      d.occurredAt.add(window),
                    ),
              )
              ..limit(1))
            .getSingleOrNull();
    return row != null;
  }

  Future<void> deleteTransaction(String id) => _setDeleted(id, _now());
  Future<void> restoreTransaction(String id) => _setDeleted(id, null);

  Future<void> _setDeleted(String id, DateTime? at) async {
    final n =
        await (_db.update(
          _db.transactions,
        )..where((t) => t.id.equals(id))).write(
          TransactionsCompanion(
            deletedAt: Value(at),
            updatedAt: Value(_now()),
            dirty: const Value(true),
          ),
        );
    if (n == 0) throw StateError('Transaction $id does not exist');
  }

  // --- Balances -------------------------------------------------------------

  /// Summed in SQL so it stays fast however long the history gets.
  Stream<Balances> watchBalances() {
    final t = _db.transactions;
    final sum = t.amount.sum();
    final sums = _db.selectOnly(t)
      ..addColumns([t.type, t.accountId, t.toAccountId, sum])
      ..where(t.deletedAt.isNull())
      ..groupBy([t.type, t.accountId, t.toAccountId]);
    // Watch both tables: opening balances live on accounts.
    return _db.watchTables(
      {t, _db.accounts, _db.debts, _db.debtRepayments},
      () => _db.transaction(() async {
        final accounts = await (_db.select(
          _db.accounts,
        )..where((a) => a.deletedAt.isNull())).get();
        final rows = await sums.get();
        return computeBalances(accounts.map(accountFromRow), [
          for (final r in rows)
            MovementSum(
              r.readWithConverter(t.type)!,
              r.read(t.accountId)!,
              r.read(t.toAccountId),
              r.read(sum) ?? 0,
            ),
        ], await _debtMovements());
      }),
    );
  }

  /// Money that left or entered an account through lending and borrowing.
  Future<List<DebtMovement>> _debtMovements() async {
    final d = _db.debts, r = _db.debtRepayments;
    final started = await (_db.select(
      d,
    )..where((x) => x.deletedAt.isNull() & x.accountId.isNotNull())).get();
    final repaid =
        await (_db.select(r).join([innerJoin(d, d.id.equalsExp(r.debtId))])
              ..where(
                r.deletedAt.isNull() &
                    d.deletedAt.isNull() &
                    r.accountId.isNotNull(),
              ))
            .get();
    return [
      for (final x in started)
        DebtMovement(x.accountId!, x.kind.startSign * x.amount),
      for (final row in repaid)
        DebtMovement(
          row.readTable(r).accountId!,
          -row.readTable(d).kind.startSign * row.readTable(r).amount,
        ),
    ];
  }

  // --- Budgets --------------------------------------------------------------

  Stream<List<BudgetLimit>> watchBudgetLimits() => _limits().watch();
  Future<List<BudgetLimit>> getBudgetLimits() => _limits().get();

  Selectable<BudgetLimit> _limits() =>
      (_db.select(_db.budgets)..where((b) => b.deletedAt.isNull())).map(
        (r) => BudgetLimit(r.month, r.categoryId, r.amount),
      );

  /// Sets the limit from [month] onwards. Zero removes it.
  Future<void> setBudget(int month, String? categoryId, int amount) async {
    if (amount < 0 || amount > Money.maxMinor) {
      throw const ValidationException(ValidationIssue.amountTooLarge);
    }
    await _db
        .into(_db.budgets)
        .insertOnConflictUpdate(
          BudgetsCompanion.insert(
            id: budgetId(month, categoryId),
            month: month,
            categoryId: Value(categoryId),
            amount: amount,
            isSample: const Value(false),
            updatedAt: _now(),
            deletedAt: const Value(null),
            dirty: const Value(true),
          ),
        );
  }

  // --- Sample data ----------------------------------------------------------

  Stream<bool> watchHasSampleData() =>
      (_db.select(_db.transactions)
            ..where((t) => t.isSample.equals(true) & t.deletedAt.isNull())
            ..limit(1))
          .watch()
          .map((r) => r.isNotEmpty);

  Future<void> loadSampleData() => insertSampleData(_db, _now());

  /// Hard delete: sample rows must never reach the cloud.
  Future<void> removeSampleData() => _db.transaction(() async {
    await (_db.delete(
      _db.transactions,
    )..where((t) => t.isSample.equals(true))).go();
    await (_db.delete(_db.budgets)..where((b) => b.isSample.equals(true))).go();
    final debts = _db.selectOnly(_db.debts)
      ..addColumns([_db.debts.id])
      ..where(_db.debts.isSample.equals(true));
    await (_db.delete(
      _db.debtRepayments,
    )..where((r) => r.debtId.isInQuery(debts))).go();
    await (_db.delete(_db.debts)..where((d) => d.isSample.equals(true))).go();
    final goals = _db.selectOnly(_db.goals)
      ..addColumns([_db.goals.id])
      ..where(_db.goals.isSample.equals(true));
    await (_db.delete(
      _db.goalEntries,
    )..where((e) => e.goalId.isInQuery(goals))).go();
    await (_db.delete(_db.goals)..where((g) => g.isSample.equals(true))).go();
  });

  // --- Mapping --------------------------------------------------------------

  late final _to = _db.alias(_db.accounts, 'to_account');

  JoinedSelectStatement<HasResultSet, dynamic> _joined() {
    final t = _db.transactions;
    return _db.select(t).join([
      leftOuterJoin(_db.categories, _db.categories.id.equalsExp(t.categoryId)),
      innerJoin(_db.accounts, _db.accounts.id.equalsExp(t.accountId)),
      leftOuterJoin(_to, _to.id.equalsExp(t.toAccountId)),
    ]);
  }

  JoinedSelectStatement<HasResultSet, dynamic> _query(TransactionFilter f) {
    final t = _db.transactions;
    final q = _joined()
      ..where(t.deletedAt.isNull())
      ..orderBy([OrderingTerm.desc(t.occurredAt), OrderingTerm.desc(t.id)]);
    if (f.type case final v?) q.where(t.type.equalsValue(v));
    if (f.categoryId case final v?) q.where(t.categoryId.equals(v));
    if (f.method case final v?) q.where(t.method.equalsValue(v));
    if (f.range case final r?) {
      q.where(
        t.occurredAt.isBiggerOrEqualValue(r.start) &
            t.occurredAt.isSmallerThanValue(r.end),
      );
    }
    final text = f.search.trim();
    if (text.isNotEmpty) {
      Expression<bool> has(Expression<String> c) =>
          // instr, not LIKE: "%" and "_" typed by the user are plain text.
          FunctionCallExpression<int>('instr', [
            c.lower(),
            Variable(text.toLowerCase()),
          ]).isBiggerThanValue(0);
      var match =
          has(t.description) |
          has(t.notes) |
          coalesce([
            has(_db.categories.nameBn) | has(_db.categories.nameEn),
            const Constant(false),
          ]);
      final amount = Money.parse(text);
      if (amount != null) match = match | t.amount.equals(amount);
      q.where(match);
    }
    if (f.limit case final n?) q.limit(n);
    return q;
  }

  Category _category(CategoryRow r) => Category(
    id: r.id,
    nameBn: r.nameBn,
    nameEn: r.nameEn,
    type: r.type,
    iconKey: r.iconKey,
    colorValue: r.colorValue,
  );

  TransactionEntry _entry(TypedResult r) {
    final t = r.readTable(_db.transactions);
    final c = r.readTableOrNull(_db.categories);
    final to = r.readTableOrNull(_to);
    return TransactionEntry(
      id: t.id,
      type: t.type,
      amount: t.amount,
      category: c == null ? null : _category(c),
      account: accountFromRow(r.readTable(_db.accounts)),
      toAccount: to == null ? null : accountFromRow(to),
      method: t.method,
      occurredAt: t.occurredAt,
      description: t.description,
      notes: t.notes,
    );
  }
}
