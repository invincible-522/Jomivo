import 'package:flutter_riverpod/flutter_riverpod.dart';
import 'package:material_ui/material_ui.dart';

import '../../app/providers.dart';
import '../../core/l10n/strings.dart';
import '../../core/widgets/detail_parts.dart';

Future<bool> confirmAndDelete(BuildContext context, WidgetRef ref, String id) {
  final repo = ref.read(repositoryProvider);
  return deleteWithUndo(
    context,
    title: context.s.deleteTitle,
    body: context.s.deleteBody,
    done: context.s.deleted,
    delete: () => repo.deleteTransaction(id),
    restore: () => repo.restoreTransaction(id),
  );
}
