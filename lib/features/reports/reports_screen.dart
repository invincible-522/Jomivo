import 'dart:convert';

import 'package:flutter_riverpod/flutter_riverpod.dart';
import 'package:material_ui/material_ui.dart';
import 'package:share_plus/share_plus.dart';

import '../../app/app_config.dart';
import '../../app/settings.dart';
import '../../app/providers.dart';
import '../../core/l10n/strings.dart';
import '../../core/theme/app_palette.dart';
import '../../core/theme/app_theme.dart';
import '../../core/widgets/charts.dart';
import '../../core/widgets/common.dart';
import '../../core/widgets/institution_name.dart';
import '../../core/widgets/period_stepper.dart';
import '../../domain/csv.dart';
import '../../domain/entities.dart';
import '../../domain/period.dart';
import '../../domain/report.dart';
import '../transactions/transaction_tile.dart';

class ReportsScreen extends ConsumerWidget {
  const ReportsScreen({super.key});

  Future<void> _pickCustom(BuildContext context, WidgetRef ref) async {
    final now = ref.read(clockProvider)();
    final current = ref.read(reportPeriodProvider);
    final last = current.lastDay.isAfter(now) ? now : current.lastDay;
    final r = await showDateRangePicker(
      context: context,
      firstDate: DateTime(2000),
      lastDate: now,
      initialDateRange: DateTimeRange(start: current.start, end: last),
    );
    if (r != null) {
      ref.read(reportPeriodProvider.notifier).selectCustom(r.start, r.end);
    }
  }

  @override
  Widget build(BuildContext context, WidgetRef ref) {
    final s = context.s;
    final period = ref.watch(reportPeriodProvider);
    final notifier = ref.read(reportPeriodProvider.notifier);
    final now = ref.watch(clockProvider)();
    final report = ref.watch(reportProvider);
    return Scaffold(
      appBar: AppBar(
        title: Text(s.reports),
        actions: [
          if (report.value case final r? when r.entries.isNotEmpty)
            _ExportButton(r),
          const SizedBox(width: Gap.sm),
        ],
      ),
      body: ListView(
        padding: const EdgeInsets.fromLTRB(Gap.page, 0, Gap.page, Gap.xl),
        children: [
          const InstitutionName(bottomGap: Gap.lg),
          SegmentedTabs<PeriodKind>(
            values: PeriodKind.values,
            selected: period.kind,
            label: s.periodKind,
            onChanged: (k) => k == PeriodKind.custom
                ? _pickCustom(context, ref)
                : notifier.select(k),
          ),
          const SizedBox(height: Gap.sm),
          PeriodStepper(
            label: context.f.period(period),
            onPrevious: () => notifier.move(-1),
            onNext: period.range.end.isAfter(now)
                ? null
                : () => notifier.move(1),
            onTapLabel: period.kind == PeriodKind.custom
                ? () => _pickCustom(context, ref)
                : null,
          ),
          const SizedBox(height: Gap.sm),
          AsyncView(
            value: report,
            skeletonHeight: 360,
            onRetry: () => ref.invalidate(transactionsProvider),
            builder: (r) => _ReportBody(r, now: now),
          ),
        ],
      ),
    );
  }
}

class _ExportButton extends ConsumerStatefulWidget {
  const _ExportButton(this.report);
  final Report report;

  @override
  ConsumerState<_ExportButton> createState() => _ExportButtonState();
}

class _ExportButtonState extends ConsumerState<_ExportButton> {
  bool _busy = false;

  Future<void> _export() async {
    final s = context.s, f = context.f;
    final r = widget.report;
    String iso(DateTime t) =>
        '${t.year}-${'${t.month}'.padLeft(2, '0')}-${'${t.day}'.padLeft(2, '0')}';
    // iPads anchor the share sheet to this rectangle.
    final box = context.findRenderObject()! as RenderBox;
    final origin = box.localToGlobal(Offset.zero) & box.size;
    setState(() => _busy = true);
    try {
      final csv = transactionsToCsv(
        r.entries,
        header: s.csvHeader,
        typeName: s.type,
        methodName: s.method,
        categoryName: s.categoryName,
        accountName: s.accountName,
      );
      final name = 'jomivo_${iso(r.period.start)}_${iso(r.period.lastDay)}.csv';
      final institution = ref.read(settingsProvider).institution;
      await SharePlus.instance.share(
        ShareParams(
          files: [
            XFile.fromData(utf8.encode(csv), mimeType: 'text/csv', name: name),
          ],
          fileNameOverrides: [name],
          subject:
              '${institution.isEmpty ? AppConfig.appName : institution} – ${f.period(r.period)}',
          sharePositionOrigin: origin,
        ),
      );
    } catch (_) {
      if (mounted) showMessage(context, s.exportFailed, error: true);
    } finally {
      if (mounted) setState(() => _busy = false);
    }
  }

  @override
  Widget build(BuildContext context) => IconButton(
    tooltip: context.s.exportCsv,
    onPressed: _busy ? null : _export,
    icon: const Icon(Icons.ios_share_rounded),
  );
}

class _ReportBody extends ConsumerWidget {
  const _ReportBody(this.r, {required this.now});
  final Report r;
  final DateTime now;

  @override
  Widget build(BuildContext context, WidgetRef ref) {
    final s = context.s;
    if (r.entries.isEmpty) {
      return AppCard(
        child: EmptyState(
          icon: Icons.insert_chart_outlined_rounded,
          title: s.noReportData,
        ),
      );
    }
    final last = r.period.lastDay.isAfter(now) ? now : r.period.lastDay;
    const gap = SizedBox(height: Gap.lg);
    return Column(
      children: [
        _Savings(r),
        gap,
        AppCard(
          child: Column(
            crossAxisAlignment: CrossAxisAlignment.start,
            children: [
              SectionTitle(s.incomeVsExpense),
              const SizedBox(height: Gap.sm),
              const IncomeExpenseLegend(),
              const SizedBox(height: Gap.lg),
              TotalsBarChart(r.buckets),
            ],
          ),
        ),
        if (r.expenseByCategory.isNotEmpty) ...[
          gap,
          _Categories(
            s.spendingByCategory,
            r.expenseByCategory,
            context.colors.expense,
          ),
        ],
        if (r.incomeByCategory.isNotEmpty) ...[
          gap,
          _Categories(
            s.incomeByCategory,
            r.incomeByCategory,
            context.colors.income,
          ),
        ],
        gap,
        _Comparison(r, partial: r.period.isCurrent(now)),
        gap,
        AppCard(
          child: Column(
            crossAxisAlignment: CrossAxisAlignment.start,
            children: [
              SectionTitle(
                s.spendingTrend,
                subtitle:
                    '${context.f.monthYear(DateTime(last.year, last.month - 5))} – ${context.f.monthYear(last)}',
              ),
              const SizedBox(height: Gap.lg),
              AsyncView(
                value: ref.watch(
                  monthlyTrendProvider(DateTime(last.year, last.month)),
                ),
                skeletonHeight: 180,
                builder: (d) => TotalsBarChart(
                  d,
                  height: 180,
                  expenseOnly: true,
                  highlightLast: true,
                ),
              ),
            ],
          ),
        ),
      ],
    );
  }
}

class _Savings extends StatelessWidget {
  const _Savings(this.r);
  final Report r;

  @override
  Widget build(BuildContext context) {
    final s = context.s, f = context.f, p = context.colors;
    final t = r.totals;
    final rate = t.savingsRate;
    Widget total(TxType type, int amount) => Expanded(
      child: Row(
        children: [
          IconBadge(icon: type.icon, color: type.color(p), size: 34),
          const SizedBox(width: Gap.sm),
          Expanded(
            child: Column(
              crossAxisAlignment: CrossAxisAlignment.start,
              children: [
                Text(s.type(type), style: context.texts.bodySmall),
                FittedBox(
                  fit: BoxFit.scaleDown,
                  child: Text(
                    f.money(amount),
                    style: context.texts.titleMedium,
                  ),
                ),
              ],
            ),
          ),
        ],
      ),
    );
    return AppCard(
      child: Column(
        crossAxisAlignment: CrossAxisAlignment.start,
        children: [
          Text(s.netSavings, style: context.texts.bodySmall),
          AnimatedMoney(
            t.net,
            style: context.texts.displaySmall!.copyWith(
              color: t.net < 0 ? p.expense : null,
            ),
          ),
          Text(
            rate == null
                ? s.noIncomeYet
                : t.net < 0
                ? s.overspent(f.money(-t.net))
                : s.savingsRate(f.percent(rate)),
            style: context.texts.bodySmall,
          ),
          if (rate != null && t.net >= 0) ...[
            const SizedBox(height: Gap.md),
            ProgressBar(ratio: rate, color: p.accent),
          ],
          const SizedBox(height: Gap.lg),
          Row(
            children: [
              total(TxType.income, t.income),
              const SizedBox(width: Gap.md),
              total(TxType.expense, t.expense),
            ],
          ),
        ],
      ),
    );
  }
}

/// One hue for every bar: length shows the amount, the icon and name say which.
class _Categories extends StatelessWidget {
  const _Categories(this.title, this.items, this.color);
  final String title;
  final List<CategoryShare> items;
  final Color color;

  @override
  Widget build(BuildContext context) {
    final f = context.f;
    return AppCard(
      child: Column(
        crossAxisAlignment: CrossAxisAlignment.start,
        children: [
          SectionTitle(title),
          for (final c in items)
            Padding(
              padding: const EdgeInsets.only(top: Gap.lg),
              child: Row(
                children: [
                  IconBadge.category(c.category, size: 36),
                  const SizedBox(width: Gap.md),
                  Expanded(
                    child: Column(
                      children: [
                        Row(
                          children: [
                            Expanded(
                              child: Text(
                                context.s.categoryName(c.category),
                                maxLines: 1,
                                overflow: TextOverflow.ellipsis,
                                style: context.texts.bodyMedium,
                              ),
                            ),
                            Text(
                              f.money(c.amount),
                              style: context.texts.titleSmall,
                            ),
                            SizedBox(
                              width: 44,
                              child: Text(
                                f.percent(c.share),
                                textAlign: TextAlign.end,
                                style: context.texts.bodySmall,
                              ),
                            ),
                          ],
                        ),
                        const SizedBox(height: 6),
                        ProgressBar(ratio: c.share, color: color, height: 6),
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

class _Comparison extends StatelessWidget {
  const _Comparison(this.r, {required this.partial});
  final Report r;
  final bool partial;

  @override
  Widget build(BuildContext context) {
    final s = context.s, f = context.f, p = context.colors;
    Widget row(String label, int now, int before, {required bool upIsGood}) {
      final change = relativeChange(now, before);
      final flat = change == null || (change * 100).round() == 0;
      final good = (change ?? 0) > 0 == upIsGood;
      return Padding(
        padding: const EdgeInsets.only(top: Gap.lg),
        child: Row(
          children: [
            Expanded(
              child: Column(
                crossAxisAlignment: CrossAxisAlignment.start,
                children: [
                  Text(label, style: context.texts.titleSmall),
                  Text(
                    '${s.before} ${f.money(before)}  →  ${s.now} ${f.money(now)}',
                    style: context.texts.bodySmall,
                  ),
                ],
              ),
            ),
            const SizedBox(width: Gap.sm),
            if (change == null)
              Text(
                '—',
                semanticsLabel: s.noComparison,
                style: context.texts.bodySmall,
              )
            else ...[
              if (!flat)
                Icon(
                  change > 0
                      ? Icons.arrow_upward_rounded
                      : Icons.arrow_downward_rounded,
                  size: 16,
                  color: good ? p.income : p.expense,
                ),
              const SizedBox(width: 2),
              Text(
                f.percent(change, signed: true),
                style: context.texts.titleSmall,
              ),
            ],
          ],
        ),
      );
    }

    return AppCard(
      child: Column(
        crossAxisAlignment: CrossAxisAlignment.start,
        children: [
          SectionTitle(
            s.comparison,
            subtitle: s.comparisonHint(r.period.kind, partial),
          ),
          row(
            s.type(TxType.income),
            r.totals.income,
            r.previous.income,
            upIsGood: true,
          ),
          row(
            s.type(TxType.expense),
            r.totals.expense,
            r.previous.expense,
            upIsGood: false,
          ),
          row(s.savings, r.totals.net, r.previous.net, upIsGood: true),
        ],
      ),
    );
  }
}
