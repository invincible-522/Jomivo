import 'package:material_ui/material_ui.dart';

import '../../core/l10n/strings.dart';
import '../../core/theme/app_palette.dart';
import '../../domain/debt.dart';

extension DebtKindLook on DebtKind {
  /// Money still to come in is green, money still to go out is red.
  Color color(AppPalette p) => this == DebtKind.lent ? p.income : p.expense;
  IconData get icon => this == DebtKind.lent
      ? Icons.call_received_rounded
      : Icons.call_made_rounded;
}

/// "Partly repaid · 3 days left", turning red once overdue.
class DebtStatusText extends StatelessWidget {
  const DebtStatusText(this.debt, {super.key, required this.now});
  final Debt debt;
  final DateTime now;

  @override
  Widget build(BuildContext context) {
    final s = context.s;
    final days = debt.status == DebtStatus.paid ? null : debt.daysLeft(now);
    return Text.rich(
      TextSpan(
        text: s.debtStatus(debt.status),
        children: [
          if (days != null)
            TextSpan(
              text: ' · ${s.dueIn(days, context.f.number(days.abs()))}',
              style: TextStyle(
                color: days < 0
                    ? context.colors.expense
                    : debt.needsAttention(now)
                    ? context.colors.accent
                    : null,
              ),
            ),
        ],
      ),
      style: context.texts.bodySmall,
    );
  }
}
