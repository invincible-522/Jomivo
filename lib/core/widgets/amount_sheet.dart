import 'package:material_ui/material_ui.dart';

import '../../domain/money.dart';
import '../../domain/validation.dart';
import '../l10n/strings.dart';
import '../theme/app_palette.dart';
import '../theme/app_theme.dart';
import 'common.dart';

/// Asks for one amount. [onSave] does the write; the sheet closes only when it
/// succeeds.
Future<void> showAmountSheet(
  BuildContext context, {
  required String title,
  String? hint,
  required int initial,
  required Future<void> Function(int minor) onSave,
  String? removeLabel,
  bool allowZero = false,
}) => showModalBottomSheet<void>(
  context: context,
  isScrollControlled: true,
  useRootNavigator: true,
  builder: (_) => _AmountSheet(
    title: title,
    hint: hint,
    initial: initial,
    onSave: onSave,
    removeLabel: removeLabel,
    allowZero: allowZero,
  ),
);

class _AmountSheet extends StatefulWidget {
  const _AmountSheet({
    required this.title,
    required this.hint,
    required this.initial,
    required this.onSave,
    required this.removeLabel,
    required this.allowZero,
  });

  final String title;
  final String? hint;
  final int initial;
  final Future<void> Function(int) onSave;
  final String? removeLabel;
  final bool allowZero;

  @override
  State<_AmountSheet> createState() => _AmountSheetState();
}

class _AmountSheetState extends State<_AmountSheet> {
  late final _c = TextEditingController(
    text: widget.initial == 0 ? '' : Money.toPlain(widget.initial),
  );
  bool _busy = false;
  String? _error;

  @override
  void dispose() {
    _c.dispose();
    super.dispose();
  }

  Future<void> _submit() async {
    final v = _c.text.isEmpty && widget.allowZero ? 0 : Money.parse(_c.text);
    if (v == null || (v == 0 && !widget.allowZero)) {
      setState(() => _error = context.s.invalidAmount);
      return;
    }
    await _run(v);
  }

  Future<void> _run(int v) async {
    setState(() {
      _busy = true;
      _error = null;
    });
    try {
      await widget.onSave(v);
      if (mounted) Navigator.pop(context);
    } catch (e) {
      if (mounted) {
        setState(() {
          _busy = false;
          _error = e is ValidationException
              ? context.s.issue(e.issue)
              : context.s.saveFailed;
        });
      }
    }
  }

  @override
  Widget build(BuildContext context) => SafeArea(
    child: Padding(
      padding: EdgeInsets.fromLTRB(
        Gap.page,
        0,
        Gap.page,
        Gap.lg + MediaQuery.viewInsetsOf(context).bottom,
      ),
      child: Column(
        mainAxisSize: MainAxisSize.min,
        crossAxisAlignment: CrossAxisAlignment.start,
        children: [
          Text(widget.title, style: context.texts.titleLarge),
          if (widget.hint case final h?)
            Text(h, style: context.texts.bodySmall),
          const SizedBox(height: Gap.lg),
          TextField(
            controller: _c,
            autofocus: true,
            keyboardType: const TextInputType.numberWithOptions(decimal: true),
            inputFormatters: [AmountInputFormatter()],
            style: context.texts.headlineSmall,
            decoration: amountDecoration(
              context,
              error: _error,
              fill: context.colors.background,
            ),
            onSubmitted: (_) => _submit(),
          ),
          const SizedBox(height: Gap.lg),
          PrimaryButton(label: context.s.save, busy: _busy, onPressed: _submit),
          if (widget.removeLabel case final label?)
            Center(
              child: TextButton(
                onPressed: _busy ? null : () => _run(0),
                child: Text(
                  label,
                  style: TextStyle(color: context.colors.expense),
                ),
              ),
            ),
        ],
      ),
    ),
  );
}
