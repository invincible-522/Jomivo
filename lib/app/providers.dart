import 'package:flutter_riverpod/flutter_riverpod.dart';

import '../data/db/database.dart';
import '../data/repositories/debt_repository.dart';
import '../data/repositories/goal_repository.dart';
import '../data/repositories/ledger_repository.dart';
import '../domain/budget.dart';
import '../domain/entities.dart';
import '../domain/ledger.dart';
import '../domain/period.dart';
import '../domain/report.dart';

typedef Clock = DateTime Function();

/// Replaced in tests and screenshots to fix the date.
final clockProvider = Provider<Clock>((_) => DateTime.now);

final databaseProvider = Provider<AppDatabase>((ref) {
  final db = AppDatabase.open();
  ref.onDispose(db.close);
  return db;
});

final repositoryProvider = Provider(
  (ref) => LedgerRepository(
    ref.watch(databaseProvider),
    now: ref.watch(clockProvider),
  ),
);

final debtRepositoryProvider = Provider(
  (ref) => DebtRepository(
    ref.watch(databaseProvider),
    now: ref.watch(clockProvider),
  ),
);
final goalRepositoryProvider = Provider(
  (ref) => GoalRepository(
    ref.watch(databaseProvider),
    now: ref.watch(clockProvider),
  ),
);

final debtsProvider = StreamProvider(
  (ref) => ref.watch(debtRepositoryProvider).watchDebts(),
);
final goalsProvider = StreamProvider(
  (ref) => ref.watch(goalRepositoryProvider).watchGoals(),
);

final accountsProvider = StreamProvider(
  (ref) => ref.watch(repositoryProvider).watchAccounts(),
);
final categoriesProvider = StreamProvider(
  (ref) => ref.watch(repositoryProvider).watchCategories(),
);
final balancesProvider = StreamProvider(
  (ref) => ref.watch(repositoryProvider).watchBalances(),
);
final budgetLimitsProvider = StreamProvider(
  (ref) => ref.watch(repositoryProvider).watchBudgetLimits(),
);
final hasSampleDataProvider = StreamProvider(
  (ref) => ref.watch(repositoryProvider).watchHasSampleData(),
);

final transactionsProvider = StreamProvider.autoDispose
    .family<List<TransactionEntry>, TransactionFilter>(
      (ref, f) => ref.watch(repositoryProvider).watchTransactions(f),
    );
final transactionProvider = StreamProvider.autoDispose
    .family<TransactionEntry?, String>(
      (ref, id) => ref.watch(repositoryProvider).watchTransaction(id),
    );

AsyncValue<List<TransactionEntry>> _entriesIn(Ref ref, DateRange r) =>
    ref.watch(transactionsProvider(TransactionFilter(range: r)));

/// Income and expense for the current month.
final monthTotalsProvider = Provider.autoDispose<AsyncValue<Totals>>((ref) {
  final month = Period.containing(PeriodKind.month, ref.watch(clockProvider)());
  return _entriesIn(ref, month.range).whenData(Totals.of);
});

/// Monthly totals for the six months ending with the month given.
final monthlyTrendProvider = Provider.autoDispose
    .family<AsyncValue<List<BucketTotals>>, DateTime>((ref, month) {
      final buckets = [
        for (var i = 5; i >= 0; i--)
          Bucket(
            DateRange(
              DateTime(month.year, month.month - i),
              DateTime(month.year, month.month - i + 1),
            ),
            BucketUnit.month,
          ),
      ];
      final range = DateRange(
        buckets.first.range.start,
        buckets.last.range.end,
      );
      return _entriesIn(ref, range).whenData((e) => bucketTotals(buckets, e));
    });

final budgetOverviewProvider = Provider.autoDispose
    .family<AsyncValue<BudgetOverview>, DateTime>((ref, month) {
      final range = Period.containing(PeriodKind.month, month).range;
      final limits = ref.watch(budgetLimitsProvider);
      final categories = ref.watch(categoriesProvider);
      final entries = _entriesIn(ref, range);
      for (final v in [limits, categories, entries]) {
        if (v.hasError) return AsyncError(v.error!, v.stackTrace!);
        if (!v.hasValue) return const AsyncLoading();
      }
      return AsyncData(
        BudgetOverview.build(
          month: monthKey(month),
          limits: limits.requireValue,
          categories: categories.requireValue,
          monthEntries: entries.requireValue,
        ),
      );
    });

final reportPeriodProvider = NotifierProvider<ReportPeriod, Period>(
  ReportPeriod.new,
);

class ReportPeriod extends Notifier<Period> {
  @override
  Period build() =>
      Period.containing(PeriodKind.month, ref.watch(clockProvider)());

  void select(PeriodKind kind) =>
      state = Period.containing(kind, ref.read(clockProvider)());
  void selectCustom(DateTime first, DateTime last) =>
      state = Period.custom(first, last);
  void move(int n) => state = state.shift(n);
}

final reportProvider = Provider.autoDispose<AsyncValue<Report>>((ref) {
  final period = ref.watch(reportPeriodProvider);
  final now = ref.watch(clockProvider)();
  final range = DateRange(period.shift(-1).range.start, period.range.end);
  return _entriesIn(
    ref,
    range,
  ).whenData((e) => Report.build(period: period, entries: e, now: now));
});
