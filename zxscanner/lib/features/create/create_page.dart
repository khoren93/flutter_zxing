import 'package:material_ui/material_ui.dart';

import '../../app/shell.dart';
import '../../ui/page.dart';
import '../../ui/theme.dart';

/// Making a code. Built in C4.
class CreatePage extends StatelessWidget {
  const CreatePage({super.key});

  @override
  Widget build(BuildContext context) => ZxPage(
    title: 'Create',
    actions: sectionActions(context),
    child: Center(
      child: Text(
        'Create',
        style: ZxTheme.of(context).text.body
            .copyWith(color: ZxTheme.of(context).colors.inkMuted),
      ),
    ),
  );
}
