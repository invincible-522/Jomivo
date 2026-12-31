import 'package:flutter_riverpod/flutter_riverpod.dart';
import 'package:go_router/go_router.dart';
import 'package:material_ui/material_ui.dart';

import '../../app/providers.dart';
import '../../app/router.dart';
import '../../core/l10n/strings.dart';
import '../../core/theme/app_palette.dart';
import '../../core/theme/app_theme.dart';
import '../../core/widgets/common.dart';
import '../../core/widgets/detail_parts.dart';
import '../../domain/entities.dart';
import 'transaction_actions.dart';
import 'transaction_tile.dart';

class TransactionDetailsScreen extends ConsumerWidget {
  const TransactionDetailsScreen({super.key, required this.id});
  final String id;

  @override
  Widget build(BuildContext context, WidgetRef ref) => Scaffold(
    appBar: AppBar(title: Text(context.s.details)),
    body: AsyncView(
      value: ref.watch(transactionProvider(id)),
      onRetry: () => ref.invalidate(transactionProvider(id)),
      builder: (e) => e == null
          ? EmptyState(
              icon: Icons.receipt_long_outlined,
              title: context.s.notFound,
            )
          : _Details(e),
    ),
  );
}

class _Details extends ConsumerWidget {
  const _Details(this.e);
  final TransactionEntry e;

  @override
  Widget build(BuildContext context, WidgetRef ref) {
    final s = context.s, f = context.f;
    final rows = [
      (s.typeLabel, s.type(e.type)),
      if (e.category != null) (s.category, s.categoryName(e.category!)),
      (s.dateTime, '${f.fullDate(e.occurredAt)}\n${f.time(e.occurredAt)}'),
      (
        e.toAccount == null ? s.account : s.fromAccount,
        s.accountName(e.account),
      ),
      if (e.toAccount != null) (s.toAccount, s.accountName(e.toAccount!)),
      (s.paymentMethod, s.method(e.method)),
      if (e.description.isNotEmpty) (s.description, e.description),
      if (e.notes.isNotEmpty) (s.notesLabel, e.notes),
    ];
    return SafeArea(
      child: ListView(
        padding: const EdgeInsets.all(Gap.page),
        children: [
          Center(child: TransactionBadge(e, size: 64)),
          const SizedBox(height: Gap.md),
          Text(
            s.entryTitle(e),
            textAlign: TextAlign.center,
            style: context.texts.titleMedium,
          ),
          FittedBox(
            fit: BoxFit.scaleDown,
            child: Text(
              signedAmount(context, e),
              style: context.texts.displaySmall!.copyWith(
                color: e.type.color(context.colors),
              ),
            ),
          ),
          const SizedBox(height: Gap.xl),
          DetailRows(rows),
          const SizedBox(height: Gap.xl),
          Row(
            children: [
              Expanded(
                child: OutlinedButton.icon(
                  style: OutlinedButton.styleFrom(
                    foregroundColor: context.colors.expense,
                  ),
                  icon: const Icon(Icons.delete_outline_rounded, size: 20),
                  label: Text(s.delete),
                  onPressed: () async {
                    if (await confirmAndDelete(context, ref, e.id) &&
                        context.mounted) {
                      context.pop();
                    }
                  },
                ),
              ),
              const SizedBox(width: Gap.md),
              Expanded(
                child: FilledButton.icon(
                  icon: const Icon(Icons.edit_outlined, size: 20),
                  label: Text(s.edit),
                  onPressed: () => context.push(Routes.editTransaction(e.id)),
                ),
              ),
            ],
          ),
        ],
      ),
    );
  }
}
