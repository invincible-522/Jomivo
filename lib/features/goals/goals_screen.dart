import 'package:flutter_riverpod/flutter_riverpod.dart';
import 'package:go_router/go_router.dart';
import 'package:material_ui/material_ui.dart';

import '../../app/providers.dart';
import '../../app/router.dart';
import '../../core/l10n/strings.dart';
import '../../core/theme/app_palette.dart';
import '../../core/theme/app_theme.dart';
import '../../core/widgets/category_icons.dart';
import '../../core/widgets/charts.dart';
import '../../core/widgets/common.dart';
import '../../domain/goal.dart';

class GoalsScreen extends ConsumerWidget {
  const GoalsScreen({super.key});

  @override
  Widget build(BuildContext context, WidgetRef ref) {
    final s = context.s;
    final now = ref.watch(clockProvider)();
    return Scaffold(
      appBar: AppBar(title: Text(s.goals)),
      bottomNavigationBar: BottomAction(
        child: PrimaryButton(
          label: s.newGoal,
          onPressed: () => context.push(Routes.newGoal),
        ),
      ),
      body: SafeArea(
        child: ListView(
          padding: const EdgeInsets.fromLTRB(
            Gap.page,
            Gap.sm,
            Gap.page,
            Gap.xl,
          ),
          children: [
            AsyncView(
              value: ref.watch(goalsProvider),
              skeletonHeight: 260,
              onRetry: () => ref.invalidate(goalsProvider),
              builder: (goals) => goals.isEmpty
                  ? EmptyState(
                      icon: Icons.savings_outlined,
                      title: s.noGoals,
                      message: s.noGoalsHint,
                    )
                  : Column(
                      children: [
                        AppCard(
                          child: SizedBox(
                            width: double.infinity,
                            child: Column(
                              crossAxisAlignment: CrossAxisAlignment.start,
                              children: [
                                Text(
                                  s.totalSaved,
                                  style: context.texts.bodySmall,
                                ),
                                AnimatedMoney(
                                  goals.fold(0, (a, g) => a + g.saved),
                                  style: context.texts.displaySmall,
                                ),
                                const SizedBox(height: Gap.xs),
                                Text(
                                  s.goalBalanceHint,
                                  style: context.texts.bodySmall,
                                ),
                              ],
                            ),
                          ),
                        ),
                        const SizedBox(height: Gap.lg),
                        for (final g in goals) _GoalCard(g, now: now),
                      ],
                    ),
            ),
          ],
        ),
      ),
    );
  }
}

class _GoalCard extends StatelessWidget {
  const _GoalCard(this.g, {required this.now});
  final Goal g;
  final DateTime now;

  @override
  Widget build(BuildContext context) {
    final s = context.s, f = context.f, p = context.colors;
    final days = g.daysLeft(now);
    return Padding(
      padding: const EdgeInsets.only(bottom: Gap.md),
      child: AppCard(
        onTap: () => context.push(Routes.goal(g.id)),
        child: Column(
          children: [
            Row(
              children: [
                IconBadge(icon: categoryIcon(g.iconKey), color: p.accent),
                const SizedBox(width: Gap.md),
                Expanded(
                  child: Column(
                    crossAxisAlignment: CrossAxisAlignment.start,
                    children: [
                      Text(
                        g.name,
                        maxLines: 1,
                        overflow: TextOverflow.ellipsis,
                        style: context.texts.titleSmall,
                      ),
                      Text(
                        g.isComplete
                            ? s.goalComplete
                            : days == null
                            ? s.noTargetDate
                            : s.goalDaysLeft(days, f.number(days.abs())),
                        style: context.texts.bodySmall,
                      ),
                    ],
                  ),
                ),
                if (g.isComplete) ...[
                  Icon(Icons.check_circle_rounded, color: p.income, size: 20),
                  const SizedBox(width: 6),
                ],
                Text(f.percent(g.ratio), style: context.texts.titleSmall),
              ],
            ),
            const SizedBox(height: Gap.md),
            ProgressBar(
              ratio: g.ratio,
              color: g.isComplete ? p.income : p.accent,
            ),
            const SizedBox(height: Gap.sm),
            Align(
              alignment: AlignmentDirectional.centerStart,
              child: Text(
                '${f.money(g.saved)} / ${f.money(g.target)}',
                style: context.texts.bodySmall,
              ),
            ),
          ],
        ),
      ),
    );
  }
}
