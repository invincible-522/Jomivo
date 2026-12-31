import 'package:flutter/services.dart';
import 'package:material_ui/material_ui.dart';

import '../l10n/strings.dart';
import '../theme/app_palette.dart';
import '../theme/app_theme.dart';
import 'common.dart';

/// Label and value pairs in one card.
class DetailRows extends StatelessWidget {
  const DetailRows(this.rows, {super.key});
  final List<(String, String)> rows;

  @override
  Widget build(BuildContext context) => AppCard(
    padding: const EdgeInsets.symmetric(horizontal: Gap.lg),
    child: Column(
      children: [
        for (final (i, (label, value)) in rows.indexed) ...[
          if (i > 0) const Divider(),
          Padding(
            padding: const EdgeInsets.symmetric(vertical: 14),
            child: Row(
              crossAxisAlignment: CrossAxisAlignment.start,
              children: [
                Expanded(
                  flex: 2,
                  child: Text(
                    label,
                    style: context.texts.bodyMedium!.copyWith(
                      color: context.colors.textMuted,
                    ),
                  ),
                ),
                Expanded(
                  flex: 3,
                  child: Text(
                    value,
                    textAlign: TextAlign.end,
                    style: context.texts.bodyMedium,
                  ),
                ),
              ],
            ),
          ),
        ],
      ],
    ),
  );
}

/// Confirms, deletes, and offers undo. True once the row is really deleted.
Future<bool> deleteWithUndo(
  BuildContext context, {
  required String title,
  required String body,
  required String done,
  required Future<void> Function() delete,
  required Future<void> Function() restore,
}) async {
  final s = context.s;
  final ok = await confirm(
    context,
    title: title,
    body: body,
    action: s.delete,
    destructive: true,
  );
  if (!ok || !context.mounted) return false;
  // Undo can be tapped after this screen is gone.
  final root = Navigator.of(context, rootNavigator: true).context;
  try {
    await delete();
  } catch (_) {
    if (context.mounted) showMessage(context, s.deleteFailed, error: true);
    return false;
  }
  HapticFeedback.mediumImpact();
  if (root.mounted) {
    showMessage(
      root,
      done,
      action: SnackBarAction(
        label: s.undo,
        onPressed: () async {
          try {
            await restore();
          } catch (_) {
            if (root.mounted) showMessage(root, s.saveFailed, error: true);
          }
        },
      ),
    );
  }
  return true;
}
