import 'package:flutter_riverpod/flutter_riverpod.dart';
import 'package:go_router/go_router.dart';
import 'package:material_ui/material_ui.dart';

import '../../app/providers.dart';
import '../../app/router.dart';
import '../../core/l10n/strings.dart';
import '../../core/theme/app_palette.dart';
import '../../core/theme/app_theme.dart';
import '../../core/widgets/charts.dart';
import '../../core/widgets/common.dart';
import '../../core/widgets/detail_parts.dart';
import '../../domain/debt.dart';
import 'debt_widgets.dart';
import 'repayment_sheet.dart';

class DebtDetailsScreen extends ConsumerWidget {
  const DebtDetailsScreen({super.key, required this.id});
  final String id;

  Future<void> _delete(BuildContext context, WidgetRef ref) async {
    final repo = ref.read(debtRepositoryProvider);
    final gone = await deleteWithUndo(
      context,
      title: context.s.deleteDebtTitle,
      body: context.s.deleteDebtBody,
      done: context.s.debtDeleted,
      delete: () => repo.deleteDebt(id),
      restore: () => repo.restoreDebt(id),
    );
    if (gone && context.mounted) context.pop();
  }

  @override
  Widget build(BuildContext context, WidgetRef ref) {
    final s = context.s;
    final debts = ref.watch(debtsProvider);
    final debt = debts.value?.where((d) => d.id == id).firstOrNull;
    return Scaffold(
      appBar: AppBar(
        title: debt == null ? null : Text(s.debtKind(debt.kind)),
        actions: [
          if (debt != null) ...[
            IconButton(
              tooltip: s.edit,
              onPressed: () => context.push(Routes.editDebt(id)),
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
      bottomNavigationBar: debt == null || debt.status == DebtStatus.paid
          ? null
          : BottomAction(
              child: PrimaryButton(
                label: s.addRepayment(debt.kind),
                onPressed: () => showRepaymentSheet(context, debt),
              ),
            ),
      body: AsyncView(
        value: debts,
        onRetry: () => ref.invalidate(debtsProvider),
        builder: (_) => debt == null
            ? EmptyState(icon: Icons.handshake_outlined, title: s.recordMissing)
            : _Details(debt),
      ),
    );
  }
}

class _Details extends ConsumerWidget {
  const _Details(this.d);
  final Debt d;

  Future<void> _deleteRepayment(
    BuildContext context,
    WidgetRef ref,
    Repayment r,
  ) async {
    final s = context.s;
    final ok = await confirm(
      context,
      title: s.deleteRepaymentTitle,
      body: s.deleteBody,
      action: s.delete,
      destructive: true,
    );
    if (!ok) return;
    try {
      await ref.read(debtRepositoryProvider).deleteRepayment(r.id);
    } catch (_) {
      if (context.mounted) showMessage(context, s.deleteFailed, error: true);
    }
  }

  @override
  Widget build(BuildContext context, WidgetRef ref) {
    final s = context.s, f = context.f, p = context.colors;
    final now = ref.watch(clockProvider)();
    final paid = d.status == DebtStatus.paid;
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
                      Text(d.person, style: context.texts.titleLarge),
                      DebtStatusText(d, now: now),
                      const SizedBox(height: Gap.lg),
                      Text(s.remaining, style: context.texts.bodySmall),
                      AnimatedMoney(
                        d.outstanding,
                        style: context.texts.displaySmall!.copyWith(
                          color: paid ? null : d.kind.color(p),
                        ),
                      ),
                      const SizedBox(height: Gap.md),
                      ProgressBar(ratio: d.ratio, color: p.income),
                      const SizedBox(height: Gap.sm),
                      Text(
                        '${s.repaid} ${f.money(d.repaid)} / ${f.money(d.amount)}',
                        style: context.texts.bodySmall,
                      ),
                    ],
                  ),
                ),
                const SizedBox(height: Gap.lg),
                DetailRows([
                  (s.startDate(d.kind), f.date(d.startedOn)),
                  (s.dueDate, d.dueOn == null ? s.noDueDate : f.date(d.dueOn!)),
                  (
                    s.debtAccount(d.kind),
                    d.account == null
                        ? s.notInBalance
                        : s.accountName(d.account!),
                  ),
                  if (d.notes.isNotEmpty) (s.notesLabel, d.notes),
                ]),
                const SizedBox(height: Gap.xl),
                SectionTitle(s.repayments),
                const SizedBox(height: Gap.md),
                if (d.repayments.isEmpty)
                  Text(s.noRepayments, style: context.texts.bodySmall)
                else
                  AppCard(
                    padding: EdgeInsets.zero,
                    child: Column(
                      children: [
                        for (final (i, r) in d.repayments.indexed) ...[
                          if (i > 0) const Divider(),
                          ListTile(
                            title: Text(
                              f.money(r.amount),
                              style: context.texts.titleSmall,
                            ),
                            subtitle: Text(
                              '${f.date(r.paidOn)} · ${r.account == null ? s.notInBalance : s.accountName(r.account!)}',
                              style: context.texts.bodySmall,
                            ),
                            trailing: IconButton(
                              tooltip: s.delete,
                              icon: Icon(
                                Icons.delete_outline_rounded,
                                size: 20,
                                color: p.textMuted,
                              ),
                              onPressed: () =>
                                  _deleteRepayment(context, ref, r),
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
