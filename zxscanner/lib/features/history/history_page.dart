import 'package:material_ui/material_ui.dart';

import '../../app/shell.dart';

/// Scanned and created codes. Built in C3.
class HistoryPage extends StatelessWidget {
  const HistoryPage({super.key});

  @override
  Widget build(BuildContext context) => Scaffold(
    appBar: AppBar(
      title: const Text('History'),
      actions: sectionActions(context),
    ),
    body: const Center(child: Text('History')),
  );
}
