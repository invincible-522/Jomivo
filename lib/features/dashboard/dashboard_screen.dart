import 'package:flutter/services.dart';
import 'package:flutter_riverpod/flutter_riverpod.dart';
import 'package:go_router/go_router.dart';
import 'package:material_ui/material_ui.dart';

import '../../app/app_config.dart';
import '../../app/providers.dart';
import '../../app/router.dart';
import '../../app/settings.dart';
import '../../core/l10n/strings.dart';
import '../../core/theme/app_palette.dart';
import '../../core/theme/app_theme.dart';
import '../../core/widgets/app_logo.dart';
import '../../core/widgets/charts.dart';
import '../../core/widgets/common.dart';
import '../../core/widgets/institution_name.dart';
import '../../domain/budget.dart';
import '../../domain/debt.dart';
import '../../domain/entities.dart';
import '../../domain/goal.dart';
import '../budget/budget_widgets.dart';
import '../transactions/transaction_tile.dart';

class DashboardScreen extends ConsumerWidget {
  const DashboardScreen({super.key});

  @override
  Widget build(BuildContext context, WidgetRef ref) {
    final now = ref.watch(clockProvider)();
    final month = DateTime(now.year, now.month);
    final s = context.s;
    const gap = SizedBox(height: Gap.lg);
    return Scaffold(
      body: SafeArea(
        bottom: false,
        child: ListView(
          padding: const EdgeInsets.fromLTRB(
            Gap.page,
            Gap.md,
            Gap.page,
            Gap.xl,
          ),
          children: [
            _TopBar(month: month),
            const SizedBox(height: Gap.xl),
            _Greeting(now: now),
            gap,
            const _BalanceCard(),
            const SizedBox(height: Gap.md),
            const _MonthTotals(),
            gap,
            AppCard(
              child: Column(
                crossAxisAlignment: CrossAxisAlignment.start,
                children: [
                  SectionTitle(s.cashflow, subtitle: s.lastSixMonths),
                  const SizedBox(height: Gap.sm),
                  const IncomeExpenseLegend(lines: true),
                  const SizedBox(height: Gap.lg),
                  AsyncView(
                    value: ref.watch(monthlyTrendProvider(month)),
                    skeletonHeight: 190,
                    builder: CashflowLineChart.new,
                  ),
                ],
              ),
            ),
            gap,
            const _PlansRow(),
            gap,
            _BudgetCard(month: month),
            const SizedBox(height: Gap.xl),
            const _Recent(),
          ],
        ),
      ),
    );
  }
}

class _TopBar extends ConsumerWidget {
  const _TopBar({required this.month});
  final DateTime month;

  @override
  Widget build(BuildContext context, WidgetRef ref) {
    final p = context.colors, s = context.s;
    final alerts =
        ref.watch(budgetOverviewProvider(month)).value?.alerts ??
        const <BudgetProgress>[];
    final now = ref.watch(clockProvider)();
    final due = [
      for (final d in ref.watch(debtsProvider).value ?? const <Debt>[])
        if (d.needsAttention(now)) d,
    ];
    final name = ref.watch(settingsProvider.select((s) => s.userName));
    return Row(
      children: [
        const AppLogo(size: 42),
        const SizedBox(width: Gap.md),
        Expanded(
          child: Column(
            crossAxisAlignment: CrossAxisAlignment.start,
            children: [
              Text(AppConfig.appName, style: context.texts.titleMedium),
              const InstitutionName(),
            ],
          ),
        ),
        IconButton(
          tooltip: s.notifications,
          onPressed: () => showModalBottomSheet<void>(
            context: context,
            useRootNavigator: true,
            builder: (_) => _AlertsSheet(alerts, due, now),
          ),
          icon: Badge(
            isLabelVisible: alerts.isNotEmpty || due.isNotEmpty,
            smallSize: 8,
            backgroundColor: p.accent,
            child: const Icon(Icons.notifications_none_rounded),
          ),
        ),
        const SizedBox(width: Gap.xs),
        Semantics(
          button: true,
          label: s.profile,
          child: InkWell(
            customBorder: const CircleBorder(),
            onTap: () => context.go(Routes.profile),
            child: CircleAvatar(
              radius: 20,
              backgroundColor: p.surfaceHigh,
              child: ExcludeSemantics(
                child: Text(
                  name.isEmpty ? '' : name.characters.first.toUpperCase(),
                  style: context.texts.titleSmall!.copyWith(color: p.accent),
                ),
              ),
            ),
          ),
        ),
      ],
    );
  }
}

class _AlertsSheet extends StatelessWidget {
  const _AlertsSheet(this.alerts, this.due, this.now);
  final List<BudgetProgress> alerts;
  final List<Debt> due;
  final DateTime now;

  @override
  Widget build(BuildContext context) {
    final s = context.s;
    return SafeArea(
      child: Padding(
        padding: const EdgeInsets.fromLTRB(Gap.page, 0, Gap.page, Gap.xl),
        child: Column(
          mainAxisSize: MainAxisSize.min,
          crossAxisAlignment: CrossAxisAlignment.start,
          children: [
            Text(s.notifications, style: context.texts.titleLarge),
            const SizedBox(height: Gap.sm),
            if (alerts.isEmpty && due.isEmpty)
              EmptyState(
                icon: Icons.notifications_none_rounded,
                title: s.noAlerts,
                message: s.noAlertsHint,
              )
            else ...[
              for (final d in due) _DueTile(d, now),
              for (final b in alerts)
                ListTile(
                  contentPadding: EdgeInsets.zero,
                  leading: IconBadge(
                    icon: b.level.icon,
                    color: b.level.color(context.colors),
                  ),
                  title: Text(
                    s.budgetAlert(
                      b.category == null
                          ? s.monthlyBudget
                          : s.categoryName(b.category!),
                      b.level,
                      context.f.percent(b.ratio),
                    ),
                    style: context.texts.bodyMedium,
                  ),
                  onTap: () {
                    Navigator.pop(context);
                    context.go(Routes.budget);
                  },
                ),
            ],
          ],
        ),
      ),
    );
  }
}

class _DueTile extends StatelessWidget {
  const _DueTile(this.debt, this.now);
  final Debt debt;
  final DateTime now;

  @override
  Widget build(BuildContext context) {
    final s = context.s, f = context.f;
    final days = debt.daysLeft(now)!;
    return ListTile(
      contentPadding: EdgeInsets.zero,
      leading: IconBadge(
        icon: Icons.event_outlined,
        color: days < 0 ? context.colors.expense : context.colors.accent,
      ),
      title: Text(
        s.debtAlert(debt.kind, debt.person, f.money(debt.outstanding)),
        style: context.texts.bodyMedium,
      ),
      subtitle: Text(
        s.dueIn(days, f.number(days.abs())),
        style: context.texts.bodySmall,
      ),
      onTap: () {
        Navigator.pop(context);
        context.push(Routes.debt(debt.id));
      },
    );
  }
}

/// Ways into debts and goals, each with its current standing.
class _PlansRow extends ConsumerWidget {
  const _PlansRow();

  @override
  Widget build(BuildContext context, WidgetRef ref) {
    final s = context.s, f = context.f, p = context.colors;
    final hidden = ref.watch(settingsProvider.select((s) => s.balanceHidden));
    final debts = DebtTotals.of(ref.watch(debtsProvider).value ?? const []);
    final goals = ref.watch(goalsProvider).value ?? const <Goal>[];
    String money(int v) => hidden ? '••••' : f.money(v);
    Widget card(
      String title,
      IconData icon,
      String route,
      List<(String, String)> lines,
    ) => Expanded(
      child: AppCard(
        padding: const EdgeInsets.all(14),
        onTap: () => context.push(route),
        child: Column(
          crossAxisAlignment: CrossAxisAlignment.start,
          children: [
            Row(
              children: [
                IconBadge(icon: icon, color: p.accent, size: 30),
                const SizedBox(width: Gap.sm),
                Expanded(
                  child: Text(
                    title,
                    maxLines: 1,
                    overflow: TextOverflow.ellipsis,
                    style: context.texts.titleSmall,
                  ),
                ),
              ],
            ),
            const SizedBox(height: Gap.sm),
            for (final (label, value) in lines)
              Row(
                mainAxisAlignment: MainAxisAlignment.spaceBetween,
                children: [
                  Flexible(
                    flex: 2,
                    child: Text(
                      label,
                      maxLines: 1,
                      overflow: TextOverflow.ellipsis,
                      style: context.texts.bodySmall,
                    ),
                  ),
                  const SizedBox(width: Gap.sm),
                  Flexible(
                    flex: 3,
                    child: FittedBox(
                      fit: BoxFit.scaleDown,
                      alignment: AlignmentDirectional.centerEnd,
                      child: Text(value, style: context.texts.labelMedium),
                    ),
                  ),
                ],
              ),
          ],
        ),
      ),
    );
    return Row(
      children: [
        card(s.debts, Icons.handshake_outlined, Routes.debts, [
          (s.receivable, money(debts.receivable)),
          (s.payable, money(debts.payable)),
        ]),
        const SizedBox(width: Gap.md),
        card(s.goals, Icons.savings_outlined, Routes.goals, [
          (s.savedIn, money(goals.fold(0, (a, g) => a + g.saved))),
          (s.goalKindCount, f.number(goals.length)),
        ]),
      ],
    );
  }
}

class _Greeting extends ConsumerWidget {
  const _Greeting({required this.now});
  final DateTime now;

  @override
  Widget build(BuildContext context, WidgetRef ref) {
    final name = ref.watch(settingsProvider.select((s) => s.userName));
    return Column(
      crossAxisAlignment: CrossAxisAlignment.start,
      children: [
        Text(
          '${context.s.greeting(now.hour)}, $name',
          maxLines: 1,
          overflow: TextOverflow.ellipsis,
          style: context.texts.titleLarge,
        ),
        Text(context.f.fullDate(now), style: context.texts.bodySmall),
      ],
    );
  }
}

class _BalanceCard extends ConsumerWidget {
  const _BalanceCard();

  @override
  Widget build(BuildContext context, WidgetRef ref) {
    final p = context.colors, s = context.s;
    final hidden = ref.watch(settingsProvider.select((s) => s.balanceHidden));
    final net = ref.watch(monthTotalsProvider).value?.net;
    return AsyncView(
      value: ref.watch(balancesProvider),
      skeletonHeight: 148,
      onRetry: () => ref.invalidate(balancesProvider),
      builder: (balances) => Container(
        padding: const EdgeInsets.fromLTRB(Gap.page, Gap.md, Gap.sm, Gap.page),
        decoration: BoxDecoration(
          color: p.surface,
          borderRadius: BorderRadius.circular(Corner.lg),
          border: Border.all(color: p.accent.withValues(alpha: 0.45)),
        ),
        child: Column(
          crossAxisAlignment: CrossAxisAlignment.start,
          children: [
            Row(
              children: [
                Expanded(
                  child: Text(
                    s.totalBalance,
                    style: context.texts.bodyMedium!.copyWith(
                      color: p.textMuted,
                    ),
                  ),
                ),
                IconButton(
                  tooltip: hidden ? s.showBalance : s.hideBalance,
                  onPressed: () {
                    HapticFeedback.selectionClick();
                    ref
                        .read(settingsProvider.notifier)
                        .update((s) => s.copyWith(balanceHidden: !hidden));
                  },
                  icon: Icon(
                    hidden
                        ? Icons.visibility_off_outlined
                        : Icons.visibility_outlined,
                    color: p.accent,
                    size: 22,
                  ),
                ),
              ],
            ),
            Padding(
              padding: const EdgeInsets.only(right: Gap.md),
              child: hidden
                  ? Text('৳ ••••••', style: context.texts.displaySmall)
                  : AnimatedMoney(
                      balances.total,
                      style: context.texts.displaySmall!.copyWith(
                        color: balances.total < 0 ? p.expense : null,
                      ),
                    ),
            ),
            const SizedBox(height: Gap.sm),
            if (net != null)
              Row(
                children: [
                  Icon(
                    net == 0
                        ? Icons.trending_flat_rounded
                        : net < 0
                        ? Icons.trending_down_rounded
                        : Icons.trending_up_rounded,
                    size: 18,
                    color: net < 0 ? p.expense : p.income,
                  ),
                  const SizedBox(width: 6),
                  Flexible(
                    child: Text(
                      '${hidden ? '••••' : context.f.money(net, signed: true)} ${s.thisMonth}',
                      style: context.texts.labelMedium,
                    ),
                  ),
                ],
              ),
          ],
        ),
      ),
    );
  }
}

class _MonthTotals extends ConsumerWidget {
  const _MonthTotals();

  @override
  Widget build(BuildContext context, WidgetRef ref) {
    final hidden = ref.watch(settingsProvider.select((s) => s.balanceHidden));
    Widget card(TxType type, String label, int amount) {
      final color = type.color(context.colors);
      return Expanded(
        child: AppCard(
          padding: const EdgeInsets.all(14),
          child: Column(
            crossAxisAlignment: CrossAxisAlignment.start,
            children: [
              Row(
                children: [
                  IconBadge(icon: type.icon, color: color, size: 30),
                  const SizedBox(width: Gap.sm),
                  Expanded(
                    child: Text(
                      label,
                      maxLines: 1,
                      overflow: TextOverflow.ellipsis,
                      style: context.texts.bodySmall,
                    ),
                  ),
                ],
              ),
              const SizedBox(height: Gap.sm),
              hidden
                  ? Text('৳ ••••', style: context.texts.titleLarge)
                  : AnimatedMoney(amount, style: context.texts.titleLarge),
              Text(context.s.thisMonth, style: context.texts.labelSmall),
            ],
          ),
        ),
      );
    }

    return AsyncView(
      value: ref.watch(monthTotalsProvider),
      skeletonHeight: 112,
      builder: (t) => Row(
        children: [
          card(TxType.income, context.s.totalIncome, t.income),
          const SizedBox(width: Gap.md),
          card(TxType.expense, context.s.totalExpense, t.expense),
        ],
      ),
    );
  }
}

class _BudgetCard extends ConsumerWidget {
  const _BudgetCard({required this.month});
  final DateTime month;

  @override
  Widget build(BuildContext context, WidgetRef ref) {
    final s = context.s;
    return AsyncView(
      value: ref.watch(budgetOverviewProvider(month)),
      skeletonHeight: 150,
      builder: (o) => AppCard(
        onTap: () => context.go(Routes.budget),
        child: Column(
          crossAxisAlignment: CrossAxisAlignment.start,
          children: [
            SectionTitle(
              s.monthlyBudget,
              subtitle: o.overall == null ? s.noBudget : null,
              trailing: Icon(
                Icons.chevron_right_rounded,
                color: context.colors.textMuted,
              ),
            ),
            if (o.overall case final b?) ...[
              const SizedBox(height: Gap.sm),
              BudgetSummary(b),
            ],
          ],
        ),
      ),
    );
  }
}

class _Recent extends ConsumerWidget {
  const _Recent();
  static const _filter = TransactionFilter(limit: 5);

  @override
  Widget build(BuildContext context, WidgetRef ref) {
    final s = context.s;
    return Column(
      children: [
        SectionTitle(
          s.recent,
          trailing: TextButton(
            onPressed: () => context.push(Routes.transactions),
            child: Text(s.seeAll),
          ),
        ),
        const SizedBox(height: Gap.sm),
        AsyncView(
          value: ref.watch(transactionsProvider(_filter)),
          skeletonHeight: 260,
          onRetry: () => ref.invalidate(transactionsProvider(_filter)),
          builder: (items) => AppCard(
            padding: EdgeInsets.zero,
            child: items.isEmpty
                ? EmptyState(
                    icon: Icons.receipt_long_outlined,
                    title: s.noTransactions,
                    message: s.noTransactionsHint,
                  )
                : Column(
                    children: [
                      for (final (i, e) in items.indexed) ...[
                        if (i > 0) const Divider(indent: 70),
                        TransactionTile(e, showDate: true),
                      ],
                    ],
                  ),
          ),
        ),
      ],
    );
  }
}
