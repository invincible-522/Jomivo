import 'package:go_router/go_router.dart';
import 'package:flutter_riverpod/flutter_riverpod.dart';
import 'package:material_ui/material_ui.dart';

import '../../app/router.dart';
import '../../core/l10n/strings.dart';
import '../../core/theme/app_palette.dart';
import '../../core/theme/app_theme.dart';
import '../../core/widgets/common.dart';
import '../../domain/entities.dart';
import 'transaction_actions.dart';

extension TxTypeLook on TxType {
  Color color(AppPalette p) => switch (this) {
    TxType.income => p.income,
    TxType.expense => p.expense,
    TxType.transfer => p.accent,
  };
  IconData get icon => switch (this) {
    TxType.income => Icons.south_west_rounded,
    TxType.expense => Icons.north_east_rounded,
    TxType.transfer => Icons.swap_horiz_rounded,
  };
}

/// The sign carries the direction too, so it never depends on colour alone.
String signedAmount(BuildContext context, TransactionEntry e) =>
    switch (e.type) {
      TxType.income => context.f.money(e.amount, signed: true),
      TxType.expense => context.f.money(-e.amount),
      TxType.transfer => context.f.money(e.amount),
    };

class TransactionBadge extends StatelessWidget {
  const TransactionBadge(this.entry, {super.key, this.size = 42});
  final TransactionEntry entry;
  final double size;

  @override
  Widget build(BuildContext context) => entry.category == null
      ? IconBadge(
          icon: Icons.swap_horiz_rounded,
          color: context.colors.accent,
          size: size,
        )
      : IconBadge.category(entry.category!, size: size);
}

class TransactionTile extends StatelessWidget {
  const TransactionTile(this.entry, {super.key, this.showDate = false});

  final TransactionEntry entry;
  final bool showDate;

  @override
  Widget build(BuildContext context) {
    final s = context.s, f = context.f;
    final when = showDate
        ? '${f.dayMonth(entry.occurredAt)}, ${f.time(entry.occurredAt)}'
        : f.time(entry.occurredAt);
    final detail = entry.toAccount != null
        ? '${s.accountName(entry.account)} → ${s.accountName(entry.toAccount!)}'
        : entry.description.isNotEmpty
        ? entry.description
        : s.accountName(entry.account);
    return InkWell(
      onTap: () => context.push(Routes.transaction(entry.id)),
      child: Padding(
        padding: const EdgeInsets.symmetric(horizontal: Gap.lg, vertical: 11),
        child: Row(
          children: [
            TransactionBadge(entry),
            const SizedBox(width: Gap.md),
            Expanded(
              child: Column(
                crossAxisAlignment: CrossAxisAlignment.start,
                children: [
                  Text(
                    s.entryTitle(entry),
                    maxLines: 1,
                    overflow: TextOverflow.ellipsis,
                    style: context.texts.titleSmall,
                  ),
                  Text(
                    '$when · $detail',
                    maxLines: 1,
                    overflow: TextOverflow.ellipsis,
                    style: context.texts.bodySmall,
                  ),
                ],
              ),
            ),
            const SizedBox(width: Gap.sm),
            Text(
              signedAmount(context, entry),
              style: context.texts.titleSmall!.copyWith(
                color: entry.type == TxType.transfer
                    ? context.colors.text
                    : entry.type.color(context.colors),
              ),
            ),
          ],
        ),
      ),
    );
  }
}

/// Swipe right to edit, left to delete (after confirmation).
class SwipeableTransactionTile extends ConsumerWidget {
  const SwipeableTransactionTile(this.entry, {super.key});
  final TransactionEntry entry;

  @override
  Widget build(BuildContext context, WidgetRef ref) {
    Widget back(Color c, IconData icon, String label, AlignmentGeometry a) =>
        ColoredBox(
          color: c.withValues(alpha: 0.18),
          child: Align(
            alignment: a,
            child: Padding(
              padding: const EdgeInsets.symmetric(horizontal: Gap.xl),
              child: Column(
                mainAxisSize: MainAxisSize.min,
                children: [
                  Icon(icon, color: c, size: 20),
                  Text(
                    label,
                    style: context.texts.labelSmall!.copyWith(color: c),
                  ),
                ],
              ),
            ),
          ),
        );
    return Dismissible(
      key: ValueKey(entry.id),
      background: back(
        context.colors.accent,
        Icons.edit_outlined,
        context.s.edit,
        AlignmentDirectional.centerStart,
      ),
      secondaryBackground: back(
        context.colors.expense,
        Icons.delete_outline_rounded,
        context.s.delete,
        AlignmentDirectional.centerEnd,
      ),
      confirmDismiss: (direction) async {
        if (direction == DismissDirection.startToEnd) {
          context.push(Routes.editTransaction(entry.id));
        } else {
          await confirmAndDelete(context, ref, entry.id);
        }
        // The database stream removes the row, so a failed delete stays put.
        return false;
      },
      child: TransactionTile(entry),
    );
  }
}
