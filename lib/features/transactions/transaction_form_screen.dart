import 'package:flutter/services.dart';
import 'package:flutter_riverpod/flutter_riverpod.dart';
import 'package:go_router/go_router.dart';
import 'package:material_ui/material_ui.dart';
import 'package:uuid/uuid.dart';

import '../../app/providers.dart';
import '../../core/l10n/strings.dart';
import '../../core/theme/app_palette.dart';
import '../../core/theme/app_theme.dart';
import '../../core/widgets/category_icons.dart';
import '../../core/widgets/common.dart';
import '../../core/widgets/form_parts.dart';
import '../../domain/budget.dart';
import '../../domain/entities.dart';
import '../../domain/money.dart';
import '../../domain/period.dart';
import '../../domain/validation.dart';
import 'transaction_tile.dart';

/// Creates a transaction, or edits [editId].
class TransactionFormScreen extends ConsumerWidget {
  const TransactionFormScreen({super.key, this.editId});
  final String? editId;

  @override
  Widget build(BuildContext context, WidgetRef ref) {
    final s = context.s;
    final accounts = ref.watch(accountsProvider);
    final categories = ref.watch(categoriesProvider);
    final existing = editId == null
        ? const AsyncData<TransactionEntry?>(null)
        : ref.watch(transactionProvider(editId!));
    final failed =
        accounts.hasError || categories.hasError || existing.hasError;
    final ready = accounts.hasValue && categories.hasValue && existing.hasValue;
    return Scaffold(
      appBar: AppBar(
        title: Text(editId == null ? s.addTransaction : s.editTransaction),
      ),
      body: failed
          ? EmptyState(icon: Icons.error_outline_rounded, title: s.loadFailed)
          : !ready
          ? const Padding(
              padding: EdgeInsets.all(Gap.page),
              child: Skeleton(height: 280),
            )
          : editId != null && existing.requireValue == null
          ? EmptyState(icon: Icons.receipt_long_outlined, title: s.notFound)
          : _Form(
              accounts: accounts.requireValue,
              categories: categories.requireValue,
              existing: existing.requireValue,
            ),
    );
  }
}

class _Form extends ConsumerStatefulWidget {
  const _Form({
    required this.accounts,
    required this.categories,
    this.existing,
  });
  final List<Account> accounts;
  final List<Category> categories;
  final TransactionEntry? existing;

  @override
  ConsumerState<_Form> createState() => _FormState();
}

class _FormState extends ConsumerState<_Form> {
  /// Fixed for the life of the form; see LedgerRepository.saveTransaction.
  late final String _id = widget.existing?.id ?? const Uuid().v4();
  late final _amount = TextEditingController(
    text: widget.existing == null ? '' : Money.toPlain(widget.existing!.amount),
  );
  late final _description = TextEditingController(
    text: widget.existing?.description,
  );
  late final _notes = TextEditingController(text: widget.existing?.notes);
  late TxType _type = widget.existing?.type ?? TxType.expense;
  late String? _categoryId = widget.existing?.category?.id;
  late Account _account =
      _find(widget.existing?.account.id) ?? widget.accounts.first;
  late Account? _to = _find(widget.existing?.toAccount?.id);
  late PaymentMethod _method =
      widget.existing?.method ?? _account.type.defaultMethod;
  late DateTime _at = widget.existing?.occurredAt ?? ref.read(clockProvider)();
  ValidationIssue? _issue;
  bool _busy = false;

  Account? _find(String? id) =>
      widget.accounts.where((a) => a.id == id).firstOrNull;

  @override
  void dispose() {
    _amount.dispose();
    _description.dispose();
    _notes.dispose();
    super.dispose();
  }

  void _setType(TxType t) => setState(() {
    if (t != _type) _categoryId = null;
    _type = t;
    _issue = null;
    if (t == TxType.transfer && (_to == null || _to!.id == _account.id)) {
      _to = widget.accounts.where((a) => a.id != _account.id).firstOrNull;
    }
  });

  Future<void> _pickDate() async {
    final now = ref.read(clockProvider)();
    final d = await showDatePicker(
      context: context,
      initialDate: _at,
      firstDate: DateTime(2000),
      lastDate: now,
    );
    if (d == null) return;
    setState(() {
      _at = DateTime(d.year, d.month, d.day, _at.hour, _at.minute);
      _issue = null;
    });
  }

  Future<void> _pickTime() async {
    final t = await showTimePicker(
      context: context,
      initialTime: TimeOfDay.fromDateTime(_at),
    );
    if (t == null) return;
    setState(() {
      _at = DateTime(_at.year, _at.month, _at.day, t.hour, t.minute);
      _issue = null;
    });
  }

  Future<void> _save() async {
    final s = context.s, f = context.f;
    final now = ref.read(clockProvider)();
    final draft = TransactionDraft(
      id: _id,
      type: _type,
      amount: Money.parse(_amount.text) ?? 0,
      categoryId: _type == TxType.transfer ? null : _categoryId,
      accountId: _account.id,
      toAccountId: _type == TxType.transfer ? _to?.id : null,
      method: _method,
      occurredAt: _at,
      description: _description.text,
      notes: _notes.text,
    );
    final issue = validateDraft(draft, now: now);
    setState(() => _issue = issue);
    if (issue != null) {
      HapticFeedback.heavyImpact();
      return;
    }
    setState(() => _busy = true);
    final repo = ref.read(repositoryProvider);
    try {
      if (widget.existing == null && await repo.hasLikelyDuplicate(draft)) {
        if (!mounted) return;
        final go = await confirm(
          context,
          title: s.duplicateTitle,
          body: s.duplicateBody,
          action: s.saveAnyway,
        );
        if (!go) {
          if (mounted) setState(() => _busy = false);
          return;
        }
      }
      await repo.saveTransaction(draft);
      final alert = await _budgetAlert(draft);
      if (!mounted) return;
      HapticFeedback.mediumImpact();
      final messageContext = Navigator.of(context, rootNavigator: true).context;
      context.pop();
      if (!messageContext.mounted) return;
      if (alert == null) {
        showMessage(messageContext, s.saved);
      } else {
        showMessage(
          messageContext,
          s.budgetAlert(
            alert.category == null
                ? s.monthlyBudget
                : s.categoryName(alert.category!),
            alert.level,
            f.percent(alert.ratio),
          ),
          error: true,
        );
      }
    } catch (_) {
      if (!mounted) return;
      setState(() => _busy = false);
      showMessage(context, s.saveFailed, error: true);
    }
  }

  /// The most pressing budget this expense counts towards, if one is near or
  /// past its limit. Failing to compute it must not fail the save.
  Future<BudgetProgress?> _budgetAlert(TransactionDraft d) async {
    if (d.type != TxType.expense) return null;
    try {
      final repo = ref.read(repositoryProvider);
      final month = Period.containing(PeriodKind.month, d.occurredAt).range;
      final overview = BudgetOverview.build(
        month: monthKey(d.occurredAt),
        limits: await repo.getBudgetLimits(),
        categories: widget.categories,
        monthEntries: await repo.getTransactions(
          TransactionFilter(range: month),
        ),
      );
      final hits =
          overview.alerts
              .where(
                (b) => b.category == null || b.category!.id == d.categoryId,
              )
              .toList()
            ..sort((a, b) => b.ratio.compareTo(a.ratio));
      return hits.firstOrNull;
    } catch (_) {
      return null;
    }
  }

  @override
  Widget build(BuildContext context) {
    final s = context.s, f = context.f, p = context.colors;
    final color = _type.color(p);
    final transfer = _type == TxType.transfer;
    final amountBad =
        _issue == ValidationIssue.amountRequired ||
        _issue == ValidationIssue.amountTooLarge;
    Widget label(String t, {bool error = false}) => FieldLabel(t, error: error);
    Widget accountPills(Account? selected, ValueChanged<Account> onPick) =>
        AccountPills(
          accounts: widget.accounts,
          selected: selected,
          color: color,
          onPick: onPick,
        );

    return FormBody(
      issue: _issue,
      buttonLabel: s.saveType(_type),
      busy: _busy,
      color: color,
      onSubmit: _save,
      children: [
        SegmentedTabs<TxType>(
          values: const [TxType.expense, TxType.income, TxType.transfer],
          selected: _type,
          label: s.type,
          colorOf: (t) => t.color(p),
          onChanged: _setType,
        ),
        const SizedBox(height: Gap.lg),
        AnimatedContainer(
          duration: const Duration(milliseconds: 220),
          padding: const EdgeInsets.symmetric(
            horizontal: Gap.lg,
            vertical: Gap.lg,
          ),
          decoration: BoxDecoration(
            color: p.surface,
            borderRadius: BorderRadius.circular(Corner.lg),
            border: Border.all(
              color: amountBad ? p.expense : color.withValues(alpha: 0.5),
            ),
          ),
          child: Column(
            children: [
              Text(s.amount, style: context.texts.bodySmall),
              TextField(
                key: const Key('amount'),
                controller: _amount,
                autofocus: widget.existing == null,
                textAlign: TextAlign.center,
                keyboardType: const TextInputType.numberWithOptions(
                  decimal: true,
                ),
                inputFormatters: [AmountInputFormatter()],
                cursorColor: color,
                style: context.texts.displaySmall!.copyWith(color: color),
                decoration: InputDecoration(
                  filled: false,
                  border: InputBorder.none,
                  enabledBorder: InputBorder.none,
                  focusedBorder: InputBorder.none,
                  contentPadding: EdgeInsets.zero,
                  hintText: f.digits('৳0'),
                  hintStyle: context.texts.displaySmall!.copyWith(
                    color: p.textMuted,
                  ),
                ),
                onChanged: (_) => setState(() => _issue = null),
              ),
              // Echo with grouping, so long amounts are easy to check.
              if (Money.parse(_amount.text) case final v? when v >= 100000)
                Text(f.money(v), style: context.texts.bodySmall),
            ],
          ),
        ),
        if (!transfer) ...[
          label(s.category, error: _issue == ValidationIssue.categoryRequired),
          _CategoryGrid(
            categories: [
              for (final c in widget.categories)
                if (c.type == _type) c,
            ],
            selectedId: _categoryId,
            onSelect: (id) => setState(() {
              _categoryId = id;
              _issue = null;
            }),
          ),
        ],
        label(transfer ? s.fromAccount : s.account),
        accountPills(
          _account,
          (a) => setState(() {
            _account = a;
            _method = a.type.defaultMethod;
            _issue = null;
          }),
        ),
        if (transfer) ...[
          label(
            s.toAccount,
            error:
                _issue == ValidationIssue.sameAccount ||
                _issue == ValidationIssue.destinationRequired,
          ),
          accountPills(
            _to,
            (a) => setState(() {
              _to = a;
              _issue = null;
            }),
          ),
        ],
        label(s.paymentMethod),
        Wrap(
          spacing: Gap.sm,
          runSpacing: Gap.sm,
          children: [
            for (final m in PaymentMethod.values)
              ChoicePill(
                label: s.method(m),
                selected: m == _method,
                color: color,
                onTap: () => setState(() => _method = m),
              ),
          ],
        ),
        label(s.dateTime, error: _issue == ValidationIssue.futureDate),
        Row(
          children: [
            Expanded(
              flex: 3,
              child: PickerField(
                icon: Icons.calendar_today_outlined,
                semantic: s.date,
                text: f.date(_at),
                onTap: _pickDate,
              ),
            ),
            const SizedBox(width: Gap.sm),
            Expanded(
              flex: 2,
              child: PickerField(
                icon: Icons.schedule_rounded,
                semantic: s.time,
                text: f.time(_at),
                onTap: _pickTime,
              ),
            ),
          ],
        ),
        label(s.description),
        TextField(
          key: const Key('description'),
          controller: _description,
          maxLength: maxDescriptionLength,
          textInputAction: TextInputAction.next,
          decoration: InputDecoration(
            hintText: s.descriptionHint,
            counterText: '',
          ),
        ),
        label(s.notes),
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

class _CategoryGrid extends StatelessWidget {
  const _CategoryGrid({
    required this.categories,
    required this.selectedId,
    required this.onSelect,
  });

  final List<Category> categories;
  final String? selectedId;
  final ValueChanged<String> onSelect;

  @override
  Widget build(BuildContext context) => LayoutBuilder(
    builder: (context, box) {
      final columns = (box.maxWidth / 84).floor().clamp(3, 8);
      final w = (box.maxWidth - Gap.sm * (columns - 1)) / columns;
      return Wrap(
        spacing: Gap.sm,
        runSpacing: Gap.sm,
        children: [
          for (final c in categories)
            SizedBox(
              width: w.floorToDouble(),
              child: _CategoryCell(
                category: c,
                selected: c.id == selectedId,
                onTap: () {
                  HapticFeedback.selectionClick();
                  onSelect(c.id);
                },
              ),
            ),
        ],
      );
    },
  );
}

class _CategoryCell extends StatelessWidget {
  const _CategoryCell({
    required this.category,
    required this.selected,
    required this.onTap,
  });
  final Category category;
  final bool selected;
  final VoidCallback onTap;

  @override
  Widget build(BuildContext context) {
    final color = Color(category.colorValue);
    return Semantics(
      button: true,
      selected: selected,
      child: InkWell(
        borderRadius: BorderRadius.circular(Corner.sm),
        onTap: onTap,
        child: AnimatedContainer(
          duration: const Duration(milliseconds: 160),
          height: 84,
          padding: const EdgeInsets.symmetric(horizontal: 4, vertical: Gap.sm),
          decoration: BoxDecoration(
            color: selected
                ? color.withValues(alpha: 0.16)
                : context.colors.surface,
            borderRadius: BorderRadius.circular(Corner.sm),
            border: Border.all(
              color: selected ? color : Colors.transparent,
              width: 1.5,
            ),
          ),
          child: Column(
            children: [
              Icon(categoryIcon(category.iconKey), color: color, size: 24),
              Expanded(
                child: Center(
                  child: Text(
                    context.s.categoryName(category),
                    textAlign: TextAlign.center,
                    maxLines: 2,
                    overflow: TextOverflow.ellipsis,
                    textScaler: MediaQuery.textScalerOf(context)
                        .clamp(maxScaleFactor: 1.1),
                    style: context.texts.labelSmall!.copyWith(
                      height: 1.2,
                      color: selected ? context.colors.text : null,
                    ),
                  ),
                ),
              ),
            ],
          ),
        ),
      ),
    );
  }
}
