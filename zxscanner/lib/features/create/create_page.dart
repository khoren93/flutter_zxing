import 'package:material_ui/material_ui.dart';

import '../../app/shell.dart';

/// Making a code. Built in C4.
class CreatePage extends StatelessWidget {
  const CreatePage({super.key});

  @override
  Widget build(BuildContext context) => Scaffold(
    appBar: AppBar(
      title: const Text('Create'),
      actions: sectionActions(context),
    ),
    body: const Center(child: Text('Create')),
  );
}
