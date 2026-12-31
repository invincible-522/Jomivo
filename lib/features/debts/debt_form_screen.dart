import 'package:flutter/services.dart';
import 'package:flutter_riverpod/flutter_riverpod.dart';
import 'package:go_router/go_router.dart';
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

/// Records a new debt of [kind], or edits [editId].
class DebtFormScreen extends ConsumerWidget {
  const DebtFormScreen({super.key, this.kind = DebtKind.lent, this.editId});
  final DebtKind kind;
  final String? editId;

  @override
  Widget build(BuildContext context, WidgetRef ref) {
    final s = context.s;
    final accounts = ref.watch(accountsProvider);
    final debts = ref.watch(debtsProvider);
    final existing = debts.value?.where((d) => d.id == editId).firstOrNull;
    return Scaffold(
      appBar: AppBar(
        title: Text(editId == null ? s.addDebt(kind) : s.editDebt),
      ),
      body: accounts.hasError || debts.hasError
          ? EmptyState(icon: Icons.error_outline_rounded, title: s.loadFailed)
          : !accounts.hasValue || !debts.hasValue
          ? const Padding(
              padding: EdgeInsets.all(Gap.page),
              child: Skeleton(height: 280),
            )
          : editId != null && existing == null
          ? EmptyState(icon: Icons.handshake_outlined, title: s.recordMissing)
          : _Form(
              kind: existing?.kind ?? kind,
              accounts: accounts.requireValue,
              existing: existing,
            ),
    );
  }
}

class _Form extends ConsumerStatefulWidget {
  const _Form({required this.kind, required this.accounts, this.existing});
  final DebtKind kind;
  final List<Account> accounts;
  final Debt? existing;

  @override
  ConsumerState<_Form> createState() => _FormState();
}

class _FormState extends ConsumerState<_Form> {
  late final String _id = widget.existing?.id ?? const Uuid().v4();
  late final _person = TextEditingController(text: widget.existing?.person);
  late final _amount = TextEditingController(
    text: widget.existing == null ? '' : Money.toPlain(widget.existing!.amount),
  );
  late final _notes = TextEditingController(text: widget.existing?.notes);
  late DateTime _start =
      widget.existing?.startedOn ??
      DateUtils.dateOnly(ref.read(clockProvider)());
  late DateTime? _due = widget.existing?.dueOn;
  late Account? _account = widget.existing == null
      ? widget.accounts.first
      : widget.existing!.account;
  ValidationIssue? _issue;
  bool _busy = false;

  @override
  void dispose() {
    _person.dispose();
    _amount.dispose();
    _notes.dispose();
    super.dispose();
  }

  Future<void> _pickStart() async {
    final d = await showDatePicker(
      context: context,
      initialDate: _start,
      firstDate: DateTime(2000),
      lastDate: ref.read(clockProvider)(),
    );
    if (d != null) {
      setState(() {
        _start = d;
        _issue = null;
      });
    }
  }

  Future<void> _pickDue() async {
    final d = await showDatePicker(
      context: context,
      initialDate: _due == null || _due!.isBefore(_start) ? _start : _due!,
      firstDate: _start,
      lastDate: DateTime(_start.year + 30),
    );
    if (d != null) {
      setState(() {
        _due = d;
        _issue = null;
      });
    }
  }

  Future<void> _save() async {
    final s = context.s;
    final draft = DebtDraft(
      id: _id,
      kind: widget.kind,
      person: _person.text,
      amount: Money.parse(_amount.text) ?? 0,
      startedOn: _start,
      dueOn: _due,
      accountId: _account?.id,
      notes: _notes.text,
    );
    final issue = validateDebt(
      draft,
      now: ref.read(clockProvider)(),
      alreadyRepaid: widget.existing?.repaid ?? 0,
    );
    setState(() => _issue = issue);
    if (issue != null) {
      HapticFeedback.heavyImpact();
      return;
    }
    setState(() => _busy = true);
    try {
      await ref.read(debtRepositoryProvider).saveDebt(draft);
      if (!mounted) return;
      HapticFeedback.mediumImpact();
      final root = Navigator.of(context, rootNavigator: true).context;
      context.pop();
      if (root.mounted) showMessage(root, s.savedShort);
    } on ValidationException catch (e) {
      if (mounted) {
        setState(() {
          _busy = false;
          _issue = e.issue;
        });
      }
    } catch (_) {
      if (!mounted) return;
      setState(() => _busy = false);
      showMessage(context, s.saveFailed, error: true);
    }
  }

  @override
  Widget build(BuildContext context) {
    final s = context.s, f = context.f;
    final kind = widget.kind;
    void changed(String _) => setState(() => _issue = null);
    return FormBody(
      issue: _issue,
      buttonLabel: s.save,
      busy: _busy,
      onSubmit: _save,
      children: [
        FieldLabel(
          s.person(kind),
          error: _issue == ValidationIssue.nameRequired,
        ),
        TextField(
          key: const Key('person'),
          controller: _person,
          maxLength: maxNameLength,
          textCapitalization: TextCapitalization.words,
          textInputAction: TextInputAction.next,
          decoration: const InputDecoration(counterText: ''),
          onChanged: changed,
        ),
        FieldLabel(
          s.amount,
          error: const {
            ValidationIssue.amountRequired,
            ValidationIssue.amountTooLarge,
            ValidationIssue.amountBelowRepaid,
          }.contains(_issue),
        ),
        TextField(
          key: const Key('amount'),
          controller: _amount,
          keyboardType: const TextInputType.numberWithOptions(decimal: true),
          inputFormatters: [AmountInputFormatter()],
          style: context.texts.titleLarge,
          decoration: amountDecoration(context),
          onChanged: changed,
        ),
        FieldLabel(s.debtAccount(kind)),
        AccountPills(
          accounts: widget.accounts,
          selected: _account,
          onPick: (a) => setState(() => _account = a),
          noneLabel: s.notInBalance,
          onPickNone: () => setState(() => _account = null),
        ),
        const SizedBox(height: Gap.sm),
        Text(s.debtBalanceHint, style: context.texts.bodySmall),
        FieldLabel(s.startDate(kind)),
        PickerField(
          icon: Icons.calendar_today_outlined,
          semantic: s.startDate(kind),
          text: f.date(_start),
          onTap: _pickStart,
        ),
        FieldLabel(s.dueDate, error: _issue == ValidationIssue.dueBeforeStart),
        Row(
          children: [
            Expanded(
              child: PickerField(
                icon: Icons.event_outlined,
                semantic: s.dueDate,
                text: _due == null ? s.noDueDate : f.date(_due!),
                onTap: _pickDue,
              ),
            ),
            if (_due != null)
              IconButton(
                tooltip: s.clear,
                onPressed: () => setState(() => _due = null),
                icon: const Icon(Icons.close_rounded, size: 20),
              ),
          ],
        ),
        FieldLabel(s.notes),
        TextField(
          controller: _notes,
          maxLength: maxNotesLength,
          minLines: 2,
          maxLines: 5,
          decoration: const InputDecoration(counterText: ''),
        ),
      ],
    );
  }
}
