import 'package:go_router/go_router.dart';
import 'package:material_ui/material_ui.dart';

import 'layout.dart';
import 'routes.dart';

/// Tabs on a phone, a side bar from [wideLayoutMinWidth]. The look comes in
/// C0-03.
class AppShell extends StatelessWidget {
  const AppShell({required this.shell, super.key});

  /// The open section and the stacks of all three.
  final StatefulNavigationShell shell;

  void _open(int index) =>
      shell.goBranch(index, initialLocation: index == shell.currentIndex);

  @override
  Widget build(BuildContext context) {
    if (!isWideLayout(context)) {
      return Scaffold(
        body: shell,
        bottomNavigationBar: NavigationBar(
          selectedIndex: shell.currentIndex,
          onDestinationSelected: _open,
          destinations: <Widget>[
            for (final AppSection section in AppSection.values)
              NavigationDestination(
                icon: Icon(_icon(section)),
                label: _label(section),
              ),
          ],
        ),
      );
    }
    return Scaffold(
      body: Row(
        children: <Widget>[
          NavigationRail(
            selectedIndex: shell.currentIndex,
            onDestinationSelected: _open,
            labelType: NavigationRailLabelType.all,
            destinations: <NavigationRailDestination>[
              for (final AppSection section in AppSection.values)
                NavigationRailDestination(
                  icon: Icon(_icon(section)),
                  label: Text(_label(section)),
                ),
            ],
            trailingAtBottom: true,
            trailing: const Padding(
              padding: EdgeInsets.only(bottom: 16),
              child: SettingsButton(),
            ),
          ),
          const VerticalDivider(width: 1),
          Expanded(child: shell),
        ],
      ),
    );
  }
}

/// Opens Settings: top right of every section on a phone, bottom of the side
/// bar on a tablet and a desktop.
class SettingsButton extends StatelessWidget {
  const SettingsButton({super.key});

  @override
  Widget build(BuildContext context) => IconButton(
    tooltip: 'Settings',
    icon: const Icon(Icons.settings_outlined),
    onPressed: () => context.push(settingsPath),
  );
}

/// The [SettingsButton] for a section's top bar: only where there is no side
/// bar.
List<Widget> sectionActions(BuildContext context) =>
    isWideLayout(context) ? const <Widget>[] : const <Widget>[SettingsButton()];

IconData _icon(AppSection section) => switch (section) {
  AppSection.scan => Icons.qr_code_scanner,
  AppSection.history => Icons.history,
  AppSection.create => Icons.add_box_outlined,
};

String _label(AppSection section) => switch (section) {
  AppSection.scan => 'Scan',
  AppSection.history => 'History',
  AppSection.create => 'Create',
};
