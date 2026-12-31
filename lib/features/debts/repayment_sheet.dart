import 'package:flutter/services.dart';
import 'package:flutter_riverpod/flutter_riverpod.dart';
import 'package:material_ui/material_ui.dart';
import 'package:uuid/uuid.dart';

import '../../app/providers.dart';
import '../../core/l10n/strings.dart';
import '../../core/theme/app_palette.dart';
import '../../core/theme/app_theme.dart';
import '../../core/widgets/common.dart';
import '../../core/widgets/form_parts.dart';
import '../../domain/debt.dart';
import '../../domain/entities.dart';
import '../../domain/money.dart';
import '../../domain/validation.dart';

Future<void> showRepaymentSheet(BuildContext context, Debt debt) =>
    showModalBottomSheet<void>(
      context: context,
      isScrollControlled: true,
      useSafeArea: true,
      builder: (_) => _RepaymentSheet(debt),
    );

class _RepaymentSheet extends ConsumerStatefulWidget {
  const _RepaymentSheet(this.debt);
  final Debt debt;

  @override
  ConsumerState<_RepaymentSheet> createState() => _RepaymentSheetState();
}

class _RepaymentSheetState extends ConsumerState<_RepaymentSheet> {
  final _id = const Uuid().v4();
  final _amount = TextEditingController();
  late DateTime _on = DateUtils.dateOnly(ref.read(clockProvider)());

  /// Starts where the debt itself was booked, including "no account".
  late Account? _account = widget.debt.account;
  ValidationIssue? _issue;
  bool _failed = false;
  bool _busy = false;

  @override
  void dispose() {
    _amount.dispose();
    super.dispose();
  }

  Future<void> _pickDate() async {
    final d = await showDatePicker(
      context: context,
      initialDate: _on,
      firstDate: widget.debt.startedOn,
      lastDate: ref.read(clockProvider)(),
    );
    if (d != null) setState(() => _on = d);
  }

  Future<void> _save() async {
    final amount = Money.parse(_amount.text) ?? 0;
    final issue = validateRepayment(
      widget.debt,
      amount,
      _on,
      now: ref.read(clockProvider)(),
    );
    setState(() {
      _issue = issue;
      _failed = false;
    });
    if (issue != null) {
      HapticFeedback.heavyImpact();
      return;
    }
    setState(() => _busy = true);
    try {
      await ref
          .read(debtRepositoryProvider)
          .addRepayment(
            id: _id,
            debtId: widget.debt.id,
            amount: amount,
            paidOn: _on,
            accountId: _account?.id,
          );
      if (!mounted) return;
      HapticFeedback.mediumImpact();
      Navigator.pop(context);
    } catch (e) {
      if (!mounted) return;
      setState(() {
        _busy = false;
        _issue = e is ValidationException ? e.issue : null;
        _failed = e is! ValidationException;
      });
    }
  }

  @override
  Widget build(BuildContext context) {
    final s = context.s, f = context.f;
    final debt = widget.debt;
    final accounts = ref.watch(accountsProvider).value ?? const <Account>[];
    return SafeArea(
      child: SingleChildScrollView(
        padding: EdgeInsets.fromLTRB(
          Gap.page,
          0,
          Gap.page,
          Gap.lg + MediaQuery.viewInsetsOf(context).bottom,
        ),
        child: Column(
          crossAxisAlignment: CrossAxisAlignment.start,
          children: [
            Text(s.addRepayment(debt.kind), style: context.texts.titleLarge),
            Text(
              '${debt.person} · ${s.remaining} ${f.money(debt.outstanding)}',
              style: context.texts.bodySmall,
            ),
            const SizedBox(height: Gap.lg),
            Row(
              children: [
                Expanded(
                  child: TextField(
                    key: const Key('repayment'),
                    controller: _amount,
                    autofocus: true,
                    keyboardType: const TextInputType.numberWithOptions(
                      decimal: true,
                    ),
                    inputFormatters: [AmountInputFormatter()],
                    style: context.texts.titleLarge,
                    decoration: amountDecoration(
                      context,
                      fill: context.colors.background,
                    ),
                    onChanged: (_) => setState(() => _issue = null),
                  ),
                ),
                const SizedBox(width: Gap.sm),
                TextButton(
                  onPressed: () => setState(() {
                    _amount.text = Money.toPlain(debt.outstanding);
                    _issue = null;
                  }),
                  child: Text(s.fullAmount),
                ),
              ],
            ),
            FieldLabel(s.repaymentAccount(debt.kind)),
            AccountPills(
              accounts: accounts,
              selected: _account,
              onPick: (a) => setState(() => _account = a),
              noneLabel: s.notInBalance,
              onPickNone: () => setState(() => _account = null),
            ),
            FieldLabel(s.date),
            PickerField(
              icon: Icons.calendar_today_outlined,
              semantic: s.date,
              text: f.date(_on),
              onTap: _pickDate,
            ),
            const SizedBox(height: Gap.xl),
            if (_issue case final i?) IssueText(i),
            if (_failed)
              Padding(
                padding: const EdgeInsets.only(bottom: Gap.sm),
                child: Text(s.saveFailed, style: context.texts.labelMedium),
              ),
            PrimaryButton(label: s.save, busy: _busy, onPressed: _save),
          ],
        ),
      ),
    );
  }
}
