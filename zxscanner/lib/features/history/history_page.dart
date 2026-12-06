import 'package:material_ui/material_ui.dart';

import '../../app/l10n.dart';
import '../../app/shell.dart';
import '../../ui/page.dart';
import '../../ui/theme.dart';

/// Scanned and created codes. Built in C3.
class HistoryPage extends StatelessWidget {
  const HistoryPage({super.key});

  @override
  Widget build(BuildContext context) => ZxPage(
    title: context.l10n.sectionHistory,
    actions: sectionActions(context),
    child: Center(
      child: Text(
        context.l10n.sectionHistory,
        style: ZxTheme.of(context).text.body
            .copyWith(color: ZxTheme.of(context).colors.inkMuted),
      ),
    ),
  );
}
