import 'package:flutter_riverpod/flutter_riverpod.dart';
import 'package:go_router/go_router.dart';
import 'package:material_ui/material_ui.dart';
import 'package:uuid/uuid.dart';

import '../../app/providers.dart';
import '../../app/router.dart';
import '../../core/l10n/strings.dart';
import '../../core/theme/app_palette.dart';
import '../../core/theme/app_theme.dart';
import '../../core/widgets/amount_sheet.dart';
import '../../core/widgets/category_icons.dart';
import '../../core/widgets/charts.dart';
import '../../core/widgets/common.dart';
import '../../core/widgets/detail_parts.dart';
import '../../domain/goal.dart';

class GoalDetailsScreen extends ConsumerWidget {
  const GoalDetailsScreen({super.key, required this.id});
  final String id;

  Future<void> _delete(BuildContext context, WidgetRef ref) async {
    final repo = ref.read(goalRepositoryProvider);
    final gone = await deleteWithUndo(
      context,
      title: context.s.deleteGoalTitle,
      body: context.s.deleteGoalBody,
      done: context.s.goalDeleted,
      delete: () => repo.deleteGoal(id),
      restore: () => repo.restoreGoal(id),
    );
    if (gone && context.mounted) context.pop();
  }

  @override
  Widget build(BuildContext context, WidgetRef ref) {
    final s = context.s;
    final goals = ref.watch(goalsProvider);
    final goal = goals.value?.where((g) => g.id == id).firstOrNull;
    return Scaffold(
      appBar: AppBar(
        title: Text(s.goals),
        actions: [
          if (goal != null) ...[
            IconButton(
              tooltip: s.edit,
              onPressed: () => context.push(Routes.editGoal(id)),
              icon: const Icon(Icons.edit_outlined),
            ),
            IconButton(
              tooltip: s.delete,
              onPressed: () => _delete(context, ref),
              icon: const Icon(Icons.delete_outline_rounded),
            ),
          ],
          const SizedBox(width: Gap.sm),
        ],
      ),
      bottomNavigationBar: goal == null ? null : _Actions(goal),
      body: AsyncView(
        value: goals,
        onRetry: () => ref.invalidate(goalsProvider),
        builder: (_) => goal == null
            ? EmptyState(icon: Icons.savings_outlined, title: s.recordMissing)
            : _Details(goal),
      ),
    );
  }
}

class _Details extends ConsumerWidget {
  const _Details(this.g);
  final Goal g;

  @override
  Widget build(BuildContext context, WidgetRef ref) {
    final s = context.s, f = context.f, p = context.colors;
    final now = ref.watch(clockProvider)();
    final days = g.daysLeft(now);
    final monthly = g.monthlyNeeded(now);
    return SafeArea(
      child: Column(
        children: [
          Expanded(
            child: ListView(
              padding: const EdgeInsets.all(Gap.page),
              children: [
                AppCard(
                  child: Column(
                    crossAxisAlignment: CrossAxisAlignment.start,
                    children: [
                      Row(
                        children: [
                          IconBadge(
                            icon: categoryIcon(g.iconKey),
                            color: p.accent,
                            size: 48,
                          ),
                          const SizedBox(width: Gap.md),
                          Expanded(
                            child: Text(
                              g.name,
                              style: context.texts.titleLarge,
                            ),
                          ),
                          Text(
                            f.percent(g.ratio),
                            style: context.texts.titleLarge!.copyWith(
                              color: g.isComplete ? p.income : p.accent,
                            ),
                          ),
                        ],
                      ),
                      const SizedBox(height: Gap.lg),
                      AnimatedMoney(g.saved, style: context.texts.displaySmall),
                      Text(
                        s.ofTarget(f.money(g.target)),
                        style: context.texts.bodySmall,
                      ),
                      const SizedBox(height: Gap.md),
                      ProgressBar(
                        ratio: g.ratio,
                        color: g.isComplete ? p.income : p.accent,
                        height: 10,
                      ),
                      if (g.isComplete || monthly != null) ...[
                        const SizedBox(height: Gap.md),
                        Row(
                          children: [
                            Icon(
                              g.isComplete
                                  ? Icons.check_circle_rounded
                                  : Icons.trending_up_rounded,
                              size: 18,
                              color: g.isComplete ? p.income : p.accent,
                            ),
                            const SizedBox(width: 6),
                            Expanded(
                              child: Text(
                                g.isComplete
                                    ? s.goalComplete
                                    : s.monthlyNeeded(f.money(monthly!)),
                                style: context.texts.labelMedium,
                              ),
                            ),
                          ],
                        ),
                      ],
                    ],
                  ),
                ),
                const SizedBox(height: Gap.lg),
                DetailRows([
                  (s.remaining, f.money(g.remaining)),
                  (
                    s.targetDate,
                    days == null
                        ? s.noTargetDate
                        : g.isComplete
                        ? f.date(g.targetDate!)
                        : '${f.date(g.targetDate!)}\n${s.goalDaysLeft(days, f.number(days.abs()))}',
                  ),
                ]),
                const SizedBox(height: Gap.xl),
                SectionTitle(s.savingsHistory),
                const SizedBox(height: Gap.md),
                if (g.entries.isEmpty)
                  Text(s.noSavingsYet, style: context.texts.bodySmall)
                else
                  AppCard(
                    padding: EdgeInsets.zero,
                    child: Column(
                      children: [
                        for (final (i, e) in g.entries.indexed) ...[
                          if (i > 0) const Divider(),
                          ListTile(
                            title: Text(
                              e.amount > 0 ? s.savedIn : s.takenOut,
                              style: context.texts.titleSmall,
                            ),
                            subtitle: Text(
                              '${f.date(e.at)}, ${f.time(e.at)}',
                              style: context.texts.bodySmall,
                            ),
                            trailing: Text(
                              f.money(e.amount, signed: true),
                              style: context.texts.titleSmall!.copyWith(
                                color: e.amount > 0 ? p.income : p.expense,
                              ),
                            ),
                          ),
                        ],
                      ],
                    ),
                  ),
              ],
            ),
          ),
        ],
      ),
    );
  }
}

class _Actions extends ConsumerWidget {
  const _Actions(this.g);
  final Goal g;

  Future<void> _move(
    BuildContext context,
    WidgetRef ref, {
    required bool add,
  }) async {
    final s = context.s, f = context.f;
    // Fixed before the sheet opens, so one sheet can only ever add one entry.
    final entryId = const Uuid().v4();
    var reached = false;
    await showAmountSheet(
      context,
      title: add ? s.addMoney : s.withdraw,
      hint:
          '${g.name} · ${add ? s.remaining : s.totalSaved} ${f.money(add ? g.remaining : g.saved)}',
      initial: 0,
      onSave: (v) async {
        await ref
            .read(goalRepositoryProvider)
            .addEntry(id: entryId, goalId: g.id, amount: add ? v : -v);
        reached = add && !g.isComplete && g.saved + v >= g.target;
      },
    );
    if (reached && context.mounted) showMessage(context, s.goalReached(g.name));
  }

  @override
  Widget build(BuildContext context, WidgetRef ref) {
    final s = context.s;
    return BottomAction(
      child: Row(
        children: [
          if (g.saved > 0) ...[
            Expanded(
              child: OutlinedButton(
                onPressed: () => _move(context, ref, add: false),
                child: Text(s.withdraw),
              ),
            ),
            const SizedBox(width: Gap.md),
          ],
          Expanded(
            flex: 2,
            child: PrimaryButton(
              label: s.addMoney,
              onPressed: () => _move(context, ref, add: true),
            ),
          ),
        ],
      ),
    );
  }
}
