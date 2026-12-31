import 'package:material_ui/material_ui.dart';

import '../l10n/strings.dart';
import '../theme/app_palette.dart';

class PeriodStepper extends StatelessWidget {
  const PeriodStepper({
    super.key,
    required this.label,
    required this.onPrevious,
    required this.onNext,
    this.onTapLabel,
  });

  final String label;
  final VoidCallback? onPrevious;

  /// Null when the current period is showing; there is nothing after it.
  final VoidCallback? onNext;
  final VoidCallback? onTapLabel;

  @override
  Widget build(BuildContext context) => Row(
    children: [
      IconButton(
        tooltip: context.s.previousPeriod,
        onPressed: onPrevious,
        icon: const Icon(Icons.chevron_left_rounded),
      ),
      Expanded(
        child: InkWell(
          onTap: onTapLabel,
          child: Padding(
            padding: const EdgeInsets.symmetric(vertical: 10),
            child: Row(
              mainAxisAlignment: MainAxisAlignment.center,
              children: [
                Flexible(
                  child: Text(
                    label,
                    textAlign: TextAlign.center,
                    style: context.texts.titleMedium,
                  ),
                ),
                if (onTapLabel != null) ...[
                  const SizedBox(width: 6),
                  Icon(
                    Icons.edit_calendar_outlined,
                    size: 18,
                    color: context.colors.accent,
                  ),
                ],
              ],
            ),
          ),
        ),
      ),
      IconButton(
        tooltip: context.s.nextPeriod,
        onPressed: onNext,
        icon: const Icon(Icons.chevron_right_rounded),
      ),
    ],
  );
}
