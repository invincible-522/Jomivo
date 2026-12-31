import 'package:drift/drift.dart';

import '../../domain/goal.dart';
import '../../domain/validation.dart';
import '../db/database.dart';

class GoalRepository {
  GoalRepository(this._db, {this._now = DateTime.now});

  final AppDatabase _db;
  final DateTime Function() _now;

  Stream<List<Goal>> watchGoals() =>
      _db.watchTables({_db.goals, _db.goalEntries}, getGoals);

  /// Goals in progress first, nearest date on top; completed ones after.
  Future<List<Goal>> getGoals() => _db.transaction(() async {
    final entries = <String, List<GoalEntry>>{};
    final rows =
        await (_db.select(_db.goalEntries)
              ..where((e) => e.deletedAt.isNull())
              ..orderBy([
                (e) => OrderingTerm.desc(e.at),
                (e) => OrderingTerm.desc(e.id),
              ]))
            .get();
    for (final r in rows) {
      (entries[r.goalId] ??= []).add(GoalEntry(r.id, r.amount, r.at));
    }
    final goals = await (_db.select(
      _db.goals,
    )..where((g) => g.deletedAt.isNull())).get();
    final far = DateTime(9999);
    return [
      for (final g in goals)
        Goal(
          id: g.id,
          name: g.name,
          iconKey: g.iconKey,
          target: g.target,
          targetDate: g.targetDate,
          entries: entries[g.id] ?? const [],
        ),
    ]..sort((a, b) {
      if (a.isComplete != b.isComplete) return a.isComplete ? 1 : -1;
      final byDate = (a.targetDate ?? far).compareTo(b.targetDate ?? far);
      return byDate != 0 ? byDate : a.name.compareTo(b.name);
    });
  });

  Future<Goal?> _find(String id) async =>
      (await getGoals()).where((g) => g.id == id).firstOrNull;

  /// [initial] is recorded as the first entry of a new goal.
  Future<void> saveGoal(GoalDraft g, {int initial = 0}) =>
      _db.transaction(() async {
        final issue = validateGoal(g, now: _now());
        if (issue != null) throw ValidationException(issue);
        final isNew = await _find(g.id) == null;
        await _db
            .into(_db.goals)
            .insertOnConflictUpdate(
              GoalsCompanion.insert(
                id: g.id,
                name: g.name.trim(),
                iconKey: g.iconKey,
                target: g.target,
                targetDate: Value(g.targetDate),
                isSample: const Value(false),
                updatedAt: _now(),
                dirty: const Value(true),
              ),
            );
        if (isNew && initial > 0) {
          await addEntry(id: '${g.id}-initial', goalId: g.id, amount: initial);
        }
      });

  /// Positive puts money aside, negative takes it back. The saved amount can
  /// never go below zero.
  Future<void> addEntry({
    required String id,
    required String goalId,
    required int amount,
  }) => _db.transaction(() async {
    final goal = await _find(goalId);
    if (goal == null) throw StateError('Goal $goalId does not exist');
    if (goal.entries.any((e) => e.id == id)) return;
    if (amountIssue(amount.abs()) case final i?) throw ValidationException(i);
    if (goal.saved + amount < 0) {
      throw const ValidationException(ValidationIssue.withdrawTooLarge);
    }
    await _db
        .into(_db.goalEntries)
        .insert(
          GoalEntriesCompanion.insert(
            id: id,
            goalId: goalId,
            amount: amount,
            at: _now(),
            updatedAt: _now(),
          ),
        );
    await (_db.update(_db.goals)..where((g) => g.id.equals(goalId))).write(
      const GoalsCompanion(isSample: Value(false)),
    );
  });

  Future<void> deleteGoal(String id) => _setDeleted(id, _now());
  Future<void> restoreGoal(String id) => _setDeleted(id, null);

  Future<void> _setDeleted(String id, DateTime? at) async {
    final n = await (_db.update(_db.goals)..where((g) => g.id.equals(id)))
        .write(
          GoalsCompanion(
            deletedAt: Value(at),
            updatedAt: Value(_now()),
            dirty: const Value(true),
          ),
        );
    if (n == 0) throw StateError('Goal $id does not exist');
  }
}
