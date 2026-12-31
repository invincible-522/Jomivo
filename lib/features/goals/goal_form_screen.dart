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
import '../../domain/goal.dart';
import '../../domain/money.dart';
import '../../domain/validation.dart';

class GoalFormScreen extends ConsumerWidget {
  const GoalFormScreen({super.key, this.editId});
  final String? editId;

  @override
  Widget build(BuildContext context, WidgetRef ref) {
    final s = context.s;
    final goals = ref.watch(goalsProvider);
    final existing = goals.value?.where((g) => g.id == editId).firstOrNull;
    return Scaffold(
      appBar: AppBar(title: Text(editId == null ? s.newGoal : s.editGoal)),
      body: editId == null
          ? const _Form(null)
          : goals.hasError
          ? EmptyState(icon: Icons.error_outline_rounded, title: s.loadFailed)
          : !goals.hasValue
          ? const Padding(
              padding: EdgeInsets.all(Gap.page),
              child: Skeleton(height: 280),
            )
          : existing == null
          ? EmptyState(icon: Icons.savings_outlined, title: s.recordMissing)
          : _Form(existing),
    );
  }
}

class _Form extends ConsumerStatefulWidget {
  const _Form(this.existing);
  final Goal? existing;

  @override
  ConsumerState<_Form> createState() => _FormState();
}

class _FormState extends ConsumerState<_Form> {
  static const _icons = [
    'personal', 'travel', 'laptop', 'car', 'emergency', 'education', //
  ];

  late final String _id = widget.existing?.id ?? const Uuid().v4();
  late final _name = TextEditingController(text: widget.existing?.name);
  late final _target = TextEditingController(
    text: widget.existing == null ? '' : Money.toPlain(widget.existing!.target),
  );
  final _saved = TextEditingController();
  late String _icon = widget.existing?.iconKey ?? _icons.first;
  late DateTime? _date = widget.existing?.targetDate;
  ValidationIssue? _issue;
  bool _busy = false;

  @override
  void dispose() {
    _name.dispose();
    _target.dispose();
    _saved.dispose();
    super.dispose();
  }

  Future<void> _pickDate() async {
    final now = DateUtils.dateOnly(ref.read(clockProvider)());
    final d = await showDatePicker(
      context: context,
      initialDate: _date == null || _date!.isBefore(now) ? now : _date!,
      firstDate: now,
      lastDate: DateTime(now.year + 50),
    );
    if (d != null) setState(() => _date = d);
  }

  Future<void> _save() async {
    final s = context.s;
    final draft = GoalDraft(
      id: _id,
      name: _name.text,
      iconKey: _icon,
      target: Money.parse(_target.text) ?? 0,
      targetDate: _date,
    );
    final issue = validateGoal(draft, now: ref.read(clockProvider)());
    setState(() => _issue = issue);
    if (issue != null) {
      HapticFeedback.heavyImpact();
      return;
    }
    setState(() => _busy = true);
    try {
      await ref
          .read(goalRepositoryProvider)
          .saveGoal(draft, initial: Money.parse(_saved.text) ?? 0);
      if (!mounted) return;
      HapticFeedback.mediumImpact();
      final root = Navigator.of(context, rootNavigator: true).context;
      context.pop();
      if (root.mounted) showMessage(root, s.savedShort);
    } catch (_) {
      if (!mounted) return;
      setState(() => _busy = false);
      showMessage(context, s.saveFailed, error: true);
    }
  }

  @override
  Widget build(BuildContext context) {
    final s = context.s, f = context.f;
    void changed(String _) => setState(() => _issue = null);
    Widget amount(String key, TextEditingController c) => TextField(
      key: Key(key),
      controller: c,
      keyboardType: const TextInputType.numberWithOptions(decimal: true),
      inputFormatters: [AmountInputFormatter()],
      style: context.texts.titleMedium,
      decoration: amountDecoration(context),
      onChanged: changed,
    );
    return FormBody(
      issue: _issue,
      buttonLabel: s.save,
      busy: _busy,
      onSubmit: _save,
      children: [
        FieldLabel(s.goalName, error: _issue == ValidationIssue.nameRequired),
        TextField(
          key: const Key('goalName'),
          controller: _name,
          maxLength: maxNameLength,
          textInputAction: TextInputAction.next,
          decoration: InputDecoration(
            hintText: s.goalNameHint,
            counterText: '',
          ),
          onChanged: changed,
        ),
        FieldLabel(s.goalKind),
        Wrap(
          spacing: Gap.sm,
          runSpacing: Gap.sm,
          children: [
            for (final k in _icons)
              ChoicePill(
                label: s.goalIcon(k),
                icon: categoryIcon(k),
                color: context.colors.accent,
                selected: k == _icon,
                onTap: () => setState(() => _icon = k),
              ),
          ],
        ),
        FieldLabel(
          s.targetAmount,
          error:
              _issue == ValidationIssue.amountRequired ||
              _issue == ValidationIssue.amountTooLarge,
        ),
        amount('target', _target),
        if (widget.existing == null) ...[
          FieldLabel(s.alreadySaved),
          amount('saved', _saved),
        ],
        FieldLabel(s.targetDate),
        Row(
          children: [
            Expanded(
              child: PickerField(
                icon: Icons.event_outlined,
                semantic: s.targetDate,
                text: _date == null ? s.noTargetDate : f.date(_date!),
                onTap: _pickDate,
              ),
            ),
            if (_date != null)
              IconButton(
                tooltip: s.clear,
                onPressed: () => setState(() => _date = null),
                icon: const Icon(Icons.close_rounded, size: 20),
              ),
          ],
        ),
      ],
    );
  }
}
