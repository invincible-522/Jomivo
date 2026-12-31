import 'entities.dart';
import 'ledger.dart';
import 'period.dart';

class CategoryShare {
  const CategoryShare(this.category, this.amount, this.share, this.count);
  final Category category;
  final int amount;
  final double share;
  final int count;
}

class BucketTotals {
  const BucketTotals(this.bucket, this.totals);
  final Bucket bucket;
  final Totals totals;
}

class Report {
  const Report({
    required this.period,
    required this.entries,
    required this.totals,
    required this.previous,
    required this.buckets,
    required this.expenseByCategory,
    required this.incomeByCategory,
  });

  /// [entries] must cover both [period] and its comparison range.
  factory Report.build({
    required Period period,
    required List<TransactionEntry> entries,
    required DateTime now,
  }) {
    final compare = period.comparisonRange(now);
    final current = [
      for (final e in entries)
        if (period.range.contains(e.occurredAt)) e,
    ];
    return Report(
      period: period,
      entries: current,
      totals: Totals.of(current),
      previous: Totals.of(entries.where((e) => compare.contains(e.occurredAt))),
      buckets: bucketTotals(period.buckets(), current),
      expenseByCategory: categoryShares(current, TxType.expense),
      incomeByCategory: categoryShares(current, TxType.income),
    );
  }

  final Period period;
  final List<TransactionEntry> entries;
  final Totals totals;
  final Totals previous;
  final List<BucketTotals> buckets;
  final List<CategoryShare> expenseByCategory;
  final List<CategoryShare> incomeByCategory;
}

List<BucketTotals> bucketTotals(
  List<Bucket> buckets,
  List<TransactionEntry> entries,
) => [
  for (final b in buckets)
    BucketTotals(
      b,
      Totals.of(entries.where((e) => b.range.contains(e.occurredAt))),
    ),
];

/// Largest first; ties keep a stable order by category id.
List<CategoryShare> categoryShares(
  Iterable<TransactionEntry> entries,
  TxType type,
) {
  final sums = <String, (Category, int, int)>{};
  var total = 0;
  for (final e in entries) {
    final c = e.category;
    if (e.type != type || c == null) continue;
    final (_, sum, n) = sums[c.id] ?? (c, 0, 0);
    sums[c.id] = (c, sum + e.amount, n + 1);
    total += e.amount;
  }
  return [
    for (final (c, sum, n) in sums.values)
      CategoryShare(c, sum, sum / total, n),
  ]..sort((a, b) {
    final byAmount = b.amount.compareTo(a.amount);
    return byAmount != 0 ? byAmount : a.category.id.compareTo(b.category.id);
  });
}

/// Relative change, or null when there is nothing to compare against.
double? relativeChange(int current, int previous) =>
    previous == 0 ? null : (current - previous) / previous.abs();
