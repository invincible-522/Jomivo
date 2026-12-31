import 'package:drift/drift.dart';

import '../../domain/debt.dart';
import '../../domain/validation.dart';
import '../db/database.dart';
import '../db/mapping.dart';

class DebtRepository {
  DebtRepository(this._db, {this._now = DateTime.now});

  final AppDatabase _db;
  final DateTime Function() _now;

  Stream<List<Debt>> watchDebts() =>
      _db.watchTables({_db.debts, _db.debtRepayments, _db.accounts}, getDebts);

  Future<List<Debt>> getDebts() => _db.transaction(() async {
    final accounts = {
      for (final a in await _db.select(_db.accounts).get())
        a.id: accountFromRow(a),
    };
    final payments = <String, List<Repayment>>{};
    final rows =
        await (_db.select(_db.debtRepayments)
              ..where((r) => r.deletedAt.isNull())
              ..orderBy([
                (r) => OrderingTerm.desc(r.paidOn),
                (r) => OrderingTerm.desc(r.updatedAt),
              ]))
            .get();
    for (final r in rows) {
      (payments[r.debtId] ??= []).add(
        Repayment(
          id: r.id,
          amount: r.amount,
          paidOn: r.paidOn,
          account: accounts[r.accountId],
        ),
      );
    }
    final debts = await (_db.select(
      _db.debts,
    )..where((d) => d.deletedAt.isNull())).get();
    return sortDebts([
      for (final d in debts)
        Debt(
          id: d.id,
          kind: d.kind,
          person: d.person,
          amount: d.amount,
          startedOn: d.startedOn,
          dueOn: d.dueOn,
          account: accounts[d.accountId],
          notes: d.notes,
          repayments: payments[d.id] ?? const [],
        ),
    ]);
  });

  Future<Debt?> _find(String id) async =>
      (await getDebts()).where((d) => d.id == id).firstOrNull;

  /// Inserts or updates. As with transactions, the id comes from the form.
  Future<void> saveDebt(DebtDraft d) => _db.transaction(() async {
    final existing = await _find(d.id);
    final issue = validateDebt(
      d,
      now: _now(),
      alreadyRepaid: existing?.repaid ?? 0,
    );
    if (issue != null) throw ValidationException(issue);
    if (existing != null &&
        existing.repayments.any(
          (r) => calendarDays(d.startedOn, r.paidOn) < 0,
        )) {
      throw const ValidationException(ValidationIssue.repaidBeforeStart);
    }
    await _db
        .into(_db.debts)
        .insertOnConflictUpdate(
          DebtsCompanion.insert(
            id: d.id,
            kind: existing?.kind ?? d.kind,
            person: d.person.trim(),
            amount: d.amount,
            startedOn: d.startedOn,
            dueOn: Value(d.dueOn),
            accountId: Value(d.accountId),
            notes: Value(d.notes.trim()),
            isSample: const Value(false),
            updatedAt: _now(),
            dirty: const Value(true),
          ),
        );
  });

  /// Checked and written in one transaction, so two quick taps can never repay
  /// more than is owed.
  Future<void> addRepayment({
    required String id,
    required String debtId,
    required int amount,
    required DateTime paidOn,
    String? accountId,
  }) => _db.transaction(() async {
    final debt = await _find(debtId);
    if (debt == null) throw StateError('Debt $debtId does not exist');
    if (debt.repayments.any((r) => r.id == id)) return;
    final issue = validateRepayment(debt, amount, paidOn, now: _now());
    if (issue != null) throw ValidationException(issue);
    await _db
        .into(_db.debtRepayments)
        .insert(
          DebtRepaymentsCompanion.insert(
            id: id,
            debtId: debtId,
            amount: amount,
            paidOn: paidOn,
            accountId: Value(accountId),
            updatedAt: _now(),
          ),
        );
    // Once the user records something against a sample debt, it is theirs.
    await (_db.update(_db.debts)..where((d) => d.id.equals(debtId))).write(
      const DebtsCompanion(isSample: Value(false)),
    );
  });

  Future<void> deleteRepayment(String id) async {
    final n =
        await (_db.update(
          _db.debtRepayments,
        )..where((r) => r.id.equals(id))).write(
          DebtRepaymentsCompanion(
            deletedAt: Value(_now()),
            updatedAt: Value(_now()),
            dirty: const Value(true),
          ),
        );
    if (n == 0) throw StateError('Repayment $id does not exist');
  }

  /// Repayments stay as they are: they stop counting with their debt and come
  /// back with it.
  Future<void> deleteDebt(String id) => _setDeleted(id, _now());
  Future<void> restoreDebt(String id) => _setDeleted(id, null);

  Future<void> _setDeleted(String id, DateTime? at) async {
    final n = await (_db.update(_db.debts)..where((d) => d.id.equals(id)))
        .write(
          DebtsCompanion(
            deletedAt: Value(at),
            updatedAt: Value(_now()),
            dirty: const Value(true),
          ),
        );
    if (n == 0) throw StateError('Debt $id does not exist');
  }
}
