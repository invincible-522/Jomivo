import 'package:flutter_riverpod/flutter_riverpod.dart';
import 'package:material_ui/material_ui.dart';

import '../../app/providers.dart';
import '../../core/l10n/strings.dart';
import '../../core/theme/app_palette.dart';
import '../../core/theme/app_theme.dart';
import '../../core/widgets/amount_sheet.dart';
import '../../core/widgets/charts.dart';
import '../../core/widgets/common.dart';
import '../../core/widgets/period_stepper.dart';
import '../../domain/budget.dart';
import '../../domain/entities.dart';
import '../../domain/period.dart';
import 'budget_widgets.dart';

class BudgetScreen extends ConsumerStatefulWidget {
  const BudgetScreen({super.key});

  @override
  ConsumerState<BudgetScreen> createState() => _BudgetScreenState();
}

class _BudgetScreenState extends ConsumerState<BudgetScreen> {
  late Period _period = Period.containing(
    PeriodKind.month,
    ref.read(clockProvider)(),
  );

  Future<void> _edit(Category? category, int current) => showAmountSheet(
    context,
    title: category == null
        ? context.s.monthlyBudget
        : context.s.categoryName(category),
    hint: context.s.budgetFrom(context.f.monthYear(_period.start)),
    initial: current,
    removeLabel: current > 0 ? context.s.removeBudget : null,
    onSave: (v) => ref
        .read(repositoryProvider)
        .setBudget(monthKey(_period.start), category?.id, v),
  );

  Future<void> _addCategory(List<Category> choices) async {
    final c = await showModalBottomSheet<Category>(
      context: context,
      useRootNavigator: true,
      isScrollControlled: true,
      useSafeArea: true,
      builder: (context) => ListView(
        shrinkWrap: true,
        padding: const EdgeInsets.only(bottom: Gap.xl),
        children: [
          for (final c in choices)
            ListTile(
              leading: IconBadge.category(c, size: 38),
              title: Text(
                context.s.categoryName(c),
                style: context.texts.titleSmall,
              ),
              onTap: () => Navigator.pop(context, c),
            ),
        ],
      ),
    );
    if (c != null && mounted) await _edit(c, 0);
  }

  @override
  Widget build(BuildContext context) {
    final s = context.s, f = context.f;
    final value = ref.watch(budgetOverviewProvider(_period.start));
    final categories =
        ref.watch(categoriesProvider).value ?? const <Category>[];
    return Scaffold(
      appBar: AppBar(title: Text(s.budget)),
      body: ListView(
        padding: const EdgeInsets.fromLTRB(Gap.page, Gap.sm, Gap.page, Gap.xl),
        children: [
          PeriodStepper(
            label: f.period(_period),
            onPrevious: () => setState(() => _period = _period.shift(-1)),
            onNext: _period.isCurrent(ref.watch(clockProvider)())
                ? null
                : () => setState(() => _period = _period.shift(1)),
          ),
          const SizedBox(height: Gap.lg),
          AsyncView(
            value: value,
            skeletonHeight: 170,
            onRetry: () => ref.invalidate(budgetLimitsProvider),
            builder: (o) {
              final free = [
                for (final c in categories)
                  if (c.type == TxType.expense &&
                      !o.categories.any((b) => b.category!.id == c.id))
                    c,
              ];
              return Column(
                crossAxisAlignment: CrossAxisAlignment.start,
                children: [
                  if (o.overall case final b?)
                    AppCard(
                      onTap: () => _edit(null, b.limit),
                      child: Column(
                        crossAxisAlignment: CrossAxisAlignment.start,
                        children: [
                          SectionTitle(
                            s.monthlyBudget,
                            trailing: Icon(
                              Icons.edit_outlined,
                              size: 18,
                              color: context.colors.textMuted,
                              semanticLabel: s.edit,
                            ),
                          ),
                          const SizedBox(height: Gap.sm),
                          BudgetSummary(b),
                        ],
                      ),
                    )
                  else
                    AppCard(
                      child: EmptyState(
                        icon: Icons.donut_large_rounded,
                        title: s.noBudget,
                        message: s.noBudgetHint,
                        action: FilledButton(
                          onPressed: () => _edit(null, 0),
                          child: Text(s.setBudget),
                        ),
                      ),
                    ),
                  const SizedBox(height: Gap.xl),
                  SectionTitle(s.categoryBudgets),
                  const SizedBox(height: Gap.md),
                  for (final b in o.categories)
                    Padding(
                      padding: const EdgeInsets.only(bottom: Gap.md),
                      child: _CategoryBudget(
                        b,
                        onTap: () => _edit(b.category, b.limit),
                      ),
                    ),
                  if (free.isNotEmpty)
                    SizedBox(
                      width: double.infinity,
                      child: OutlinedButton.icon(
                        onPressed: () => _addCategory(free),
                        icon: const Icon(Icons.add_rounded, size: 20),
                        label: Text(s.addCategoryBudget),
                      ),
                    ),
                ],
              );
            },
          ),
        ],
      ),
    );
  }
}

class _CategoryBudget extends StatelessWidget {
  const _CategoryBudget(this.b, {required this.onTap});
  final BudgetProgress b;
  final VoidCallback onTap;

  @override
  Widget build(BuildContext context) {
    final s = context.s, f = context.f;
    final color = b.level.color(context.colors);
    return AppCard(
      onTap: onTap,
      child: Column(
        children: [
          Row(
            children: [
              IconBadge.category(b.category!, size: 38),
              const SizedBox(width: Gap.md),
              Expanded(
                child: Column(
                  crossAxisAlignment: CrossAxisAlignment.start,
                  children: [
                    Text(
                      s.categoryName(b.category!),
                      style: context.texts.titleSmall,
                    ),
                    Text(
                      '${f.money(b.spent)} / ${f.money(b.limit)}',
                      style: context.texts.bodySmall,
                    ),
                  ],
                ),
              ),
              Icon(
                b.level.icon,
                size: 16,
                color: color,
                semanticLabel: s.budgetLevel(b.level),
              ),
              const SizedBox(width: 6),
              Text(f.percent(b.ratio), style: context.texts.titleSmall),
            ],
          ),
          const SizedBox(height: Gap.md),
          ProgressBar(ratio: b.ratio, color: color),
        ],
      ),
    );
  }
}
