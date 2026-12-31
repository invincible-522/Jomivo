import 'package:material_ui/material_ui.dart';

import '../../core/l10n/strings.dart';
import '../../core/theme/app_palette.dart';
import '../../core/theme/app_theme.dart';
import '../../core/widgets/charts.dart';
import '../../domain/budget.dart';

extension BudgetLevelLook on BudgetLevel {
  Color color(AppPalette p) => switch (this) {
    BudgetLevel.healthy => p.income,
    BudgetLevel.warning => p.accent,
    BudgetLevel.exceeded => p.expense,
  };
  IconData get icon => switch (this) {
    BudgetLevel.healthy => Icons.check_circle_outline_rounded,
    BudgetLevel.warning => Icons.error_outline_rounded,
    BudgetLevel.exceeded => Icons.warning_amber_rounded,
  };
}

/// Overall budget: spent, limit, status and what is left.
class BudgetSummary extends StatelessWidget {
  const BudgetSummary(this.b, {super.key});
  final BudgetProgress b;

  @override
  Widget build(BuildContext context) {
    final s = context.s, f = context.f;
    final color = b.level.color(context.colors);
    return Column(
      crossAxisAlignment: CrossAxisAlignment.start,
      children: [
        Wrap(
          crossAxisAlignment: WrapCrossAlignment.end,
          spacing: 6,
          children: [
            Text(f.money(b.spent), style: context.texts.headlineSmall),
            Padding(
              padding: const EdgeInsets.only(bottom: 4),
              child: Text(
                s.ofLimit(f.money(b.limit)),
                style: context.texts.bodySmall,
              ),
            ),
          ],
        ),
        const SizedBox(height: Gap.md),
        ProgressBar(ratio: b.ratio, color: color, height: 10),
        const SizedBox(height: Gap.md),
        // Two lines when they do not fit on one.
        SizedBox(
          width: double.infinity,
          child: Wrap(
            alignment: WrapAlignment.spaceBetween,
            spacing: Gap.md,
            runSpacing: Gap.xs,
            children: [
              Text.rich(
                TextSpan(
                  children: [
                    WidgetSpan(
                      alignment: PlaceholderAlignment.middle,
                      child: Padding(
                        padding: const EdgeInsetsDirectional.only(end: 6),
                        child: Icon(b.level.icon, size: 16, color: color),
                      ),
                    ),
                    TextSpan(
                      text: '${s.budgetLevel(b.level)} · ${f.percent(b.ratio)}',
                    ),
                  ],
                ),
                style: context.texts.labelMedium,
              ),
              Text(
                '${b.remaining < 0 ? s.overBy : s.remaining} ${f.money(b.remaining.abs())}',
                style: context.texts.labelMedium,
              ),
            ],
          ),
        ),
      ],
    );
  }
}
