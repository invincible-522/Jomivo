import 'entities.dart';

/// A stored limit. [categoryId] null is the overall monthly budget.
/// An [amount] of zero records that the limit was removed from that month on.
class BudgetLimit {
  const BudgetLimit(this.month, this.categoryId, this.amount);
  final int month;
  final String? categoryId;
  final int amount;
}

enum BudgetLevel { healthy, warning, exceeded }

class BudgetProgress {
  const BudgetProgress({
    required this.limit,
    required this.spent,
    this.category,
  });

  static const warningAt = 0.8;

  final int limit;
  final int spent;
  final Category? category;

  int get remaining => limit - spent;
  double get ratio => limit == 0 ? 0 : spent / limit;

  BudgetLevel get level => spent > limit
      ? BudgetLevel.exceeded
      : ratio >= warningAt
      ? BudgetLevel.warning
      : BudgetLevel.healthy;
}

class BudgetOverview {
  const BudgetOverview({
    required this.overall,
    required this.categories,
    required this.totalSpent,
  });

  factory BudgetOverview.build({
    required int month,
    required Iterable<BudgetLimit> limits,
    required Iterable<Category> categories,
    required Iterable<TransactionEntry> monthEntries,
  }) {
    final spent = <String, int>{};
    var total = 0;
    for (final e in monthEntries) {
      if (e.type != TxType.expense) continue;
      total += e.amount;
      spent.update(
        e.category!.id,
        (v) => v + e.amount,
        ifAbsent: () => e.amount,
      );
    }
    final effective = effectiveLimits(limits, month);
    final overall = effective[null];
    return BudgetOverview(
      totalSpent: total,
      overall: overall == null
          ? null
          : BudgetProgress(limit: overall, spent: total),
      categories: [
        for (final c in categories)
          if (effective[c.id] case final limit?)
            BudgetProgress(limit: limit, spent: spent[c.id] ?? 0, category: c),
      ]..sort((a, b) => b.ratio.compareTo(a.ratio)),
    );
  }

  final BudgetProgress? overall;
  final List<BudgetProgress> categories;
  final int totalSpent;

  /// Everything at or past its warning threshold.
  List<BudgetProgress> get alerts => [
    ?overall,
    ...categories,
  ].where((b) => b.level != BudgetLevel.healthy).toList();
}

/// A limit stays in force until a later month changes it, so each category
/// takes its most recent row at or before [month].
Map<String?, int> effectiveLimits(Iterable<BudgetLimit> limits, int month) {
  final latest = <String?, BudgetLimit>{};
  for (final l in limits) {
    if (l.month > month) continue;
    final seen = latest[l.categoryId];
    if (seen == null || l.month > seen.month) latest[l.categoryId] = l;
  }
  return {
    for (final l in latest.values)
      if (l.amount > 0) l.categoryId: l.amount,
  };
}
