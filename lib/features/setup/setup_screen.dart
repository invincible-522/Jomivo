import 'package:flutter_riverpod/flutter_riverpod.dart';
import 'package:go_router/go_router.dart';
import 'package:material_ui/material_ui.dart';

import '../../app/providers.dart';
import '../../app/router.dart';
import '../../app/settings.dart';
import '../../core/l10n/strings.dart';
import '../../core/theme/app_palette.dart';
import '../../core/theme/app_theme.dart';
import '../../core/widgets/app_logo.dart';
import '../../core/widgets/common.dart';
import '../../core/widgets/google_sign_in_button.dart';
import '../../domain/money.dart';
import '../../domain/period.dart';
import '../../domain/validation.dart';

class SetupScreen extends ConsumerStatefulWidget {
  const SetupScreen({super.key});

  @override
  ConsumerState<SetupScreen> createState() => _SetupScreenState();
}

class _SetupScreenState extends ConsumerState<SetupScreen> {
  final _form = GlobalKey<FormState>();
  final _name = TextEditingController();
  final _institution = TextEditingController();
  final _cash = TextEditingController();
  final _budget = TextEditingController();
  bool _busy = false;

  @override
  void dispose() {
    _name.dispose();
    _institution.dispose();
    _cash.dispose();
    _budget.dispose();
    super.dispose();
  }

  Future<void> _finish({required bool sample}) async {
    if (!_form.currentState!.validate()) return;
    setState(() => _busy = true);
    final repo = ref.read(repositoryProvider);
    final month = monthKey(ref.read(clockProvider)());
    final cash = Money.parse(_cash.text) ?? 0;
    final budget = Money.parse(_budget.text) ?? 0;
    try {
      await repo.setOpeningBalance('cash', cash);
      if (budget > 0) await repo.setBudget(month, null, budget);
      if (sample) await repo.loadSampleData();
      await ref
          .read(settingsProvider.notifier)
          .update(
            (s) => s.copyWith(
              setupDone: true,
              userName: _name.text.trim(),
              institution: _institution.text.trim(),
            ),
          );
      if (mounted) context.go(Routes.home);
    } catch (_) {
      if (!mounted) return;
      setState(() => _busy = false);
      showMessage(context, context.s.saveFailed, error: true);
    }
  }

  @override
  Widget build(BuildContext context) {
    final s = context.s;
    final bengali = ref.watch(settingsProvider.select((s) => s.bengali));
    final email = ref.watch(settingsProvider.select((s) => s.accountEmail));
    String? amount(String? v) =>
        v == null || v.isEmpty || Money.parse(v) != null
        ? null
        : s.invalidAmount;
    Widget label(String t) => Padding(
      padding: const EdgeInsets.only(top: Gap.xl, bottom: Gap.sm),
      child: Text(t, style: context.texts.titleSmall),
    );
    return Scaffold(
      body: SafeArea(
        child: Form(
          key: _form,
          // Not a ListView: it drops fields that scroll away, and dropped
          // fields are not validated.
          child: SingleChildScrollView(
            padding: const EdgeInsets.all(Gap.page),
            child: Column(
              crossAxisAlignment: CrossAxisAlignment.start,
              children: [
                const SizedBox(height: Gap.lg),
                const Align(
                  alignment: AlignmentDirectional.centerStart,
                  child: AppLogo(size: 52),
                ),
                const SizedBox(height: Gap.lg),
                Text(s.setupTitle, style: context.texts.headlineSmall),
                Text(s.setupHint, style: context.texts.bodySmall),
                label(s.language),
                SegmentedTabs<bool>(
                  values: const [true, false],
                  selected: bengali,
                  label: (v) => v ? 'বাংলা' : 'English',
                  onChanged: (v) => ref
                      .read(settingsProvider.notifier)
                      .update((s) => s.copyWith(bengali: v)),
                ),
                const SizedBox(height: Gap.xl),
                if (email.isEmpty) ...[
                  GoogleSignInButton(
                    onSignedIn: (a) {
                      if (_name.text.trim().isEmpty) {
                        _name.text = a.name.characters.take(40).toString();
                      }
                    },
                  ),
                  const SizedBox(height: Gap.sm),
                  Text(s.signInOptional, style: context.texts.bodySmall),
                ] else
                  Text(s.signedInAs(email), style: context.texts.titleSmall),
                label(s.yourName),
                TextFormField(
                  controller: _name,
                  maxLength: 40,
                  textCapitalization: TextCapitalization.words,
                  textInputAction: TextInputAction.next,
                  decoration: const InputDecoration(counterText: ''),
                  validator: (v) =>
                      v == null || v.trim().isEmpty ? s.nameRequired : null,
                ),
                label(s.institutionOptional),
                TextFormField(
                  controller: _institution,
                  maxLength: maxNameLength,
                  textInputAction: TextInputAction.next,
                  decoration: const InputDecoration(counterText: ''),
                ),
                label(s.cashNow),
                TextFormField(
                  controller: _cash,
                  keyboardType: const TextInputType.numberWithOptions(
                    decimal: true,
                  ),
                  textInputAction: TextInputAction.next,
                  inputFormatters: [AmountInputFormatter()],
                  decoration: amountDecoration(context),
                  validator: amount,
                ),
                label(s.monthlyBudgetOptional),
                TextFormField(
                  controller: _budget,
                  keyboardType: const TextInputType.numberWithOptions(
                    decimal: true,
                  ),
                  inputFormatters: [AmountInputFormatter()],
                  decoration: amountDecoration(context),
                  validator: amount,
                ),
                const SizedBox(height: Gap.xxl),
                PrimaryButton(
                  label: s.begin,
                  busy: _busy,
                  onPressed: () => _finish(sample: false),
                ),
                const SizedBox(height: Gap.sm),
                Center(
                  child: TextButton(
                    onPressed: _busy ? null : () => _finish(sample: true),
                    child: Text(s.trySample),
                  ),
                ),
              ],
            ),
          ),
        ),
      ),
    );
  }
}
