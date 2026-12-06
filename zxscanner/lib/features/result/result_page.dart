import 'package:material_ui/material_ui.dart';

import '../../app/l10n.dart';

/// One code with its actions, whether it was just scanned, opened from
/// History or found in a file. Built in C2.
class ResultPage extends StatelessWidget {
  const ResultPage({required this.id, super.key});

  /// The code's id in the database.
  final String id;

  @override
  Widget build(BuildContext context) => Scaffold(
    appBar: AppBar(title: Text(context.l10n.resultTitle)),
    body: Center(child: Text(id)),
  );
}
