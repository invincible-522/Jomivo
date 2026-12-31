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
import '../../domain/debt.dart';
import 'debt_widgets.dart';

class DebtsScreen extends ConsumerStatefulWidget {
  const DebtsScreen({super.key});

  @override
  ConsumerState<DebtsScreen> createState() => _DebtsScreenState();
}

class _DebtsScreenState extends ConsumerState<DebtsScreen> {
  DebtKind _kind = DebtKind.lent;

  @override
  Widget build(BuildContext context) {
    final s = context.s, f = context.f;
    final now = ref.watch(clockProvider)();
    return Scaffold(
      appBar: AppBar(title: Text(s.debts)),
      bottomNavigationBar: BottomAction(
        child: PrimaryButton(
          label: s.addDebt(_kind),
          onPressed: () => context.push(Routes.newDebt(_kind)),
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
            SegmentedTabs<DebtKind>(
              values: DebtKind.values,
              selected: _kind,
              label: s.debtKind,
              onChanged: (k) => setState(() => _kind = k),
            ),
            const SizedBox(height: Gap.lg),
            AsyncView(
              value: ref.watch(debtsProvider),
              skeletonHeight: 260,
              onRetry: () => ref.invalidate(debtsProvider),
              builder: (all) {
                final items = [
                  for (final d in all)
                    if (d.kind == _kind) d,
                ];
                final open = items
                    .where((d) => d.status != DebtStatus.paid)
                    .toList();
                final settled = items
                    .where((d) => d.status == DebtStatus.paid)
                    .toList();
                if (items.isEmpty) {
                  return EmptyState(
                    icon: Icons.handshake_outlined,
                    title: s.noDebts,
                    message: s.noDebtsHint(_kind),
                  );
                }
                return Column(
                  crossAxisAlignment: CrossAxisAlignment.start,
                  children: [
                    AppCard(
                      child: Row(
                        children: [
                          IconBadge(
                            icon: _kind.icon,
                            color: _kind.color(context.colors),
                          ),
                          const SizedBox(width: Gap.lg),
                          Expanded(
                            child: Column(
                              crossAxisAlignment: CrossAxisAlignment.start,
                              children: [
                                Text(
                                  s.debtTotal(_kind),
                                  style: context.texts.bodySmall,
                                ),
                                AnimatedMoney(
                                  DebtTotals.of(items).of(_kind),
                                  style: context.texts.headlineSmall,
                                ),
                              ],
                            ),
                          ),
                        ],
                      ),
                    ),
                    const SizedBox(height: Gap.lg),
                    for (final d in open) _DebtCard(d, now: now),
                    if (settled.isNotEmpty) ...[
                      const SizedBox(height: Gap.sm),
                      SectionTitle(
                        '${s.settled} (${f.number(settled.length)})',
                      ),
                      const SizedBox(height: Gap.md),
                      for (final d in settled) _DebtCard(d, now: now),
                    ],
                  ],
                );
              },
            ),
          ],
        ),
      ),
    );
  }
}

class _DebtCard extends StatelessWidget {
  const _DebtCard(this.d, {required this.now});
  final Debt d;
  final DateTime now;

  @override
  Widget build(BuildContext context) {
    final s = context.s, f = context.f, p = context.colors;
    final paid = d.status == DebtStatus.paid;
    return Padding(
      padding: const EdgeInsets.only(bottom: Gap.md),
      child: AppCard(
        onTap: () => context.push(Routes.debt(d.id)),
        child: Column(
          children: [
            Row(
              children: [
                CircleAvatar(
                  radius: 20,
                  backgroundColor: p.surfaceHigh,
                  child: ExcludeSemantics(
                    child: paid
                        ? Icon(Icons.check_rounded, color: p.income, size: 20)
                        : Text(
                            d.person.characters.first,
                            style: context.texts.titleSmall!.copyWith(
                              color: p.accent,
                            ),
                          ),
                  ),
                ),
                const SizedBox(width: Gap.md),
                Expanded(
                  child: Column(
                    crossAxisAlignment: CrossAxisAlignment.start,
                    children: [
                      Text(
                        d.person,
                        maxLines: 1,
                        overflow: TextOverflow.ellipsis,
                        style: context.texts.titleSmall,
                      ),
                      DebtStatusText(d, now: now),
                    ],
                  ),
                ),
                const SizedBox(width: Gap.sm),
                ConstrainedBox(
                  constraints: BoxConstraints(
                    maxWidth: MediaQuery.sizeOf(context).width * 0.36,
                  ),
                  child: FittedBox(
                    fit: BoxFit.scaleDown,
                    alignment: AlignmentDirectional.centerEnd,
                    child: Column(
                      crossAxisAlignment: CrossAxisAlignment.end,
                      children: [
                        Text(
                          f.money(paid ? d.amount : d.outstanding),
                          style: context.texts.titleSmall,
                        ),
                        if (d.status == DebtStatus.partial)
                          Text(
                            s.ofTarget(f.money(d.amount)),
                            style: context.texts.bodySmall,
                          ),
                      ],
                    ),
                  ),
                ),
              ],
            ),
            if (d.status == DebtStatus.partial) ...[
              const SizedBox(height: Gap.md),
              ProgressBar(ratio: d.ratio, color: p.income, height: 6),
            ],
          ],
        ),
      ),
    );
  }
}
