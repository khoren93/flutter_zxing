import 'package:flutter/foundation.dart';
import 'package:go_router/go_router.dart';
import 'package:material_ui/material_ui.dart';

import '../../app/routes.dart';
import '../../ui/icons.dart';
import '../../ui/surfaces.dart';

/// Settings. Built in C3.
class SettingsPage extends StatelessWidget {
  const SettingsPage({super.key});

  @override
  Widget build(BuildContext context) => Scaffold(
    appBar: AppBar(title: const Text('Settings')),
    body: ListView(
      padding: const EdgeInsets.all(20),
      children: <Widget>[
        if (kDebugMode) ...<Widget>[
          const ZxSectionLabel('Debug'),
          ZxGroup(
            children: <Widget>[
              ZxRow(
                leading: const ZxIconTile(ZxIcons.stack),
                title: 'Components',
                detail: 'Every component, to check against the canvas',
                chevron: true,
                onTap: () => context.push(componentsPath),
              ),
            ],
          ),
        ],
      ],
    ),
  );
}
