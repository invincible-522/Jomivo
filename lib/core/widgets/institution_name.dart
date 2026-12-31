import 'package:flutter_riverpod/flutter_riverpod.dart';
import 'package:material_ui/material_ui.dart';

import '../../app/settings.dart';
import '../theme/app_palette.dart';

/// The institution or business the user entered. Takes no space without one.
class InstitutionName extends ConsumerWidget {
  const InstitutionName({super.key, this.bottomGap = 0});
  final double bottomGap;

  @override
  Widget build(BuildContext context, WidgetRef ref) {
    final name = ref.watch(settingsProvider.select((s) => s.institution));
    if (name.isEmpty) return const SizedBox.shrink();
    return Padding(
      padding: EdgeInsets.only(bottom: bottomGap),
      child: Text(
        name,
        maxLines: 2,
        overflow: TextOverflow.ellipsis,
        style: context.texts.bodySmall,
      ),
    );
  }
}
