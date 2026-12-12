import 'dart:async';
import 'dart:math' as math;
import 'dart:ui' show SemanticsRole;

import 'package:flutter/foundation.dart';
import 'package:flutter/services.dart';
import 'package:flutter_riverpod/flutter_riverpod.dart';
import 'package:flutter_zxing/scanner.dart';
import 'package:go_router/go_router.dart';
import 'package:material_ui/material_ui.dart';

import '../features/history/folders_page.dart';
import '../features/import/drop_target.dart';
import '../features/import/import_start.dart';
import '../platform/capabilities.dart';
import '../ui/buttons.dart';
import '../ui/glass.dart';
import '../ui/icons.dart';
import '../ui/large_content.dart';
import '../ui/tappable.dart';
import '../ui/theme.dart';
import '../ui/tokens.dart';
import 'l10n.dart';
import 'layout.dart';
import 'routes.dart';

/// The tab bar's height.
const double tabBarHeight = 68;

/// The tab bar's distance from the bottom edge on screens without a home
/// indicator; pages put their own bars over the tab bar with the same.
const double tabBarMargin = 16;

/// Width of the side bar.
const double sideBarWidth = 240;

/// Width of the rail of icons that takes the side bar's place in a window
/// too narrow for it, such as a phone in landscape.
const double sideRailWidth = 76;

/// Tabs on a phone, a side bar from [wideLayoutMinWidth] and a rail of
/// icons on a phone in landscape (see [isWideLayout]); ⌘1–3 (Ctrl on
/// other systems) open the sections, ⌘, opens Settings and ⇧⌘A reads an
/// area of the screen where the system can.
class AppShell extends ConsumerWidget {
  const AppShell({required this.shell, super.key});

  /// The open section and the stacks of all three.
  final StatefulNavigationShell shell;

  void _open(int index) =>
      shell.goBranch(index, initialLocation: index == shell.currentIndex);

  @override
  Widget build(BuildContext context, WidgetRef ref) {
    final bool apple =
        defaultTargetPlatform == TargetPlatform.macOS ||
        defaultTargetPlatform == TargetPlatform.iOS;
    final Map<ShortcutActivator, VoidCallback> keys =
        <ShortcutActivator, VoidCallback>{
          for (int i = 0; i < AppSection.values.length; i++)
            SingleActivator(
              <LogicalKeyboardKey>[
                LogicalKeyboardKey.digit1,
                LogicalKeyboardKey.digit2,
                LogicalKeyboardKey.digit3,
              ][i],
              meta: apple,
              control: !apple,
            ): () =>
                _open(i),
          SingleActivator(
            LogicalKeyboardKey.comma,
            meta: apple,
            control: !apple,
          ): () =>
              context.push(settingsPath),
          if (ref.watch(capabilitiesProvider).canScanScreenArea)
            SingleActivator(
              LogicalKeyboardKey.keyA,
              shift: true,
              meta: apple,
              control: !apple,
            ): () =>
                unawaited(screenAreaImport(context, ref)),
        };
    final Widget body = isWideLayout(context)
        ? _WideShell(shell: shell, onOpen: _open, apple: apple)
        : _PhoneShell(shell: shell, onOpen: _open);
    return ImportDropTarget(
      child: CallbackShortcuts(
        bindings: keys,
        // Keeps keyboard shortcuts working when nothing else has focus; not
        // a Tab stop, it shows nothing.
        child: Focus(
          autofocus: true,
          skipTraversal: true,
          child: BackdropGroup(child: body),
        ),
      ),
    );
  }
}

class _PhoneShell extends StatelessWidget {
  const _PhoneShell({required this.shell, required this.onOpen});

  final StatefulNavigationShell shell;
  final ValueChanged<int> onOpen;

  @override
  Widget build(BuildContext context) {
    final MediaQueryData media = MediaQuery.of(context);
    final ZxColors c = ZxTheme.of(context).colors;
    // Glass only over the camera itself: a page pushed over it (Import) and
    // a Scan page without a camera are light, and so is the bar there.
    final bool overCamera =
        AppSection.values[shell.currentIndex] == AppSection.scan &&
        ProviderScope.containerOf(context)
            .read(capabilitiesProvider)
            .startsOnCamera &&
        GoRouter.of(context).state.uri.path == AppSection.scan.path;
    // The form of a new code takes the whole height: no tab bar under it.
    // The tree stays the same, so the sections keep their state.
    final bool bar = !hidesTabBar(GoRouter.of(context).state.uri);
    final double bottom = media.padding.bottom > 0
        ? media.padding.bottom
        : tabBarMargin;
    final double underBar = bar
        ? bottom + tabBarHeight + space3
        : media.viewPadding.bottom;
    return Scaffold(
      // The pages move out of the keyboard's way themselves: the tab bar
      // stays under the keyboard, and the keyboard's inset reaches the
      // pages once instead of being taken off here and again there.
      resizeToAvoidBottomInset: false,
      body: Stack(
        children: <Widget>[
          // Pages lay their content out above the floating tab bar; the
          // scanner places its controls by the view padding. The keyboard
          // covers the bar, so its room is taken off the padding the way
          // the system takes the keyboard off the safe area.
          MediaQuery(
            data: media.copyWith(
              padding: media.padding.copyWith(
                bottom: math.max(0, underBar - media.viewInsets.bottom),
              ),
              viewPadding: media.viewPadding.copyWith(bottom: underBar),
            ),
            child: shell,
          ),
          if (bar && !overCamera)
            Positioned(
              left: 0,
              right: 0,
              bottom: 0,
              height: bottom + tabBarHeight + 36,
              child: IgnorePointer(
                child: DecoratedBox(
                  decoration: BoxDecoration(
                    gradient: LinearGradient(
                      begin: Alignment.topCenter,
                      end: Alignment.bottomCenter,
                      colors: <Color>[
                        c.surface.withValues(alpha: 0),
                        c.surface,
                      ],
                      stops: const <double>[0, 0.7],
                    ),
                  ),
                ),
              ),
            ),
          if (bar)
            Positioned(
              left: tabBarMargin,
              right: tabBarMargin,
              bottom: bottom,
              height: tabBarHeight,
              child: _TabBar(
                current: shell.currentIndex,
                onOpen: onOpen,
                overCamera: overCamera,
              ),
            ),
        ],
      ),
    );
  }
}

/// The phone's tab bar: dark glass over the camera, raised on pages.
class _TabBar extends StatelessWidget {
  const _TabBar({
    required this.current,
    required this.onOpen,
    required this.overCamera,
  });

  final int current;
  final ValueChanged<int> onOpen;
  final bool overCamera;

  @override
  Widget build(BuildContext context) {
    final ZxTheme zx = ZxTheme.of(context);
    final ZxColors c = zx.colors;
    final Widget tabs = Padding(
      padding: const EdgeInsets.all(6),
      child: Row(
        children: <Widget>[
          for (final AppSection section in AppSection.values)
            Expanded(
              child: Padding(
                padding: const EdgeInsets.symmetric(horizontal: 2),
                child: _Tab(
                  section: section,
                  current: section.index == current,
                  overCamera: overCamera,
                  onTap: () => onOpen(section.index),
                ),
              ),
            ),
        ],
      ),
    );
    final Widget bar = overCamera
        ? ZxGlass(child: tabs)
        : DecoratedBox(
            decoration: ShapeDecoration(
              color: c.raised,
              shape: StadiumBorder(
                side: BorderSide(color: c.line, width: zx.edgeWidth),
              ),
              shadows: <BoxShadow>[
                BoxShadow(
                  color: c.shadow,
                  blurRadius: 30,
                  offset: const Offset(0, 10),
                ),
              ],
            ),
            child: tabs,
          );
    return Semantics(
      container: true,
      explicitChildNodes: true,
      role: SemanticsRole.tabBar,
      child: bar,
    );
  }
}

class _Tab extends StatelessWidget {
  const _Tab({
    required this.section,
    required this.current,
    required this.overCamera,
    required this.onTap,
  });

  final AppSection section;
  final bool current;
  final bool overCamera;
  final VoidCallback onTap;

  @override
  Widget build(BuildContext context) {
    final ZxTheme zx = ZxTheme.of(context);
    // Over the camera the bar is dark glass in both themes; the current tab
    // takes the accent in either case (board ZxsNavPhone).
    final ZxColors c = overCamera ? glassColors(zx) : zx.colors;
    final Color ink = current
        ? c.lockInk
        : (overCamera ? const Color(0x9EFFFFFF) : c.inkMuted);
    final Color? fill = current ? c.lockSoft : null;
    // Tab labels grow to 135 % only; a long press shows one large.
    return CappedText(
      label: sectionLabel(context, section),
      icon: sectionIcon(section),
      child: Tappable(
        onTap: onTap,
        role: SemanticsRole.tab,
        selected: current,
        semanticLabel: sectionLabel(context, section),
        excludeChildSemantics: true,
        builder: (BuildContext context, TapState state) => AnimatedContainer(
          duration: motion(context, motionFast),
          curve: easeStandard,
          decoration: ShapeDecoration(
            color: fill,
            shape: StadiumBorder(
              side: current && zx.highContrast
                  ? BorderSide(color: c.lockInk, width: 2)
                  : BorderSide.none,
            ),
          ),
          child: Column(
            mainAxisAlignment: MainAxisAlignment.center,
            children: <Widget>[
              ScannerIcon(sectionIcon(section), color: ink),
              const SizedBox(height: 2),
              Text(
                sectionLabel(context, section),
                maxLines: 1,
                overflow: TextOverflow.ellipsis,
                style: zx.text.tab.copyWith(color: ink),
              ),
            ],
          ),
        ),
      ),
    );
  }
}

class _WideShell extends StatelessWidget {
  const _WideShell({
    required this.shell,
    required this.onOpen,
    required this.apple,
  });

  final StatefulNavigationShell shell;
  final ValueChanged<int> onOpen;
  final bool apple;

  @override
  Widget build(BuildContext context) {
    final ZxTheme zx = ZxTheme.of(context);
    final ZxColors c = zx.colors;
    // Icons only where the names do not fit: a phone in landscape, a
    // narrow window.
    final bool compact = isCompactSideBar(context);
    // Shortcuts are shown where there is usually a keyboard.
    final bool keyboard =
        kIsWeb ||
        defaultTargetPlatform == TargetPlatform.macOS ||
        defaultTargetPlatform == TargetPlatform.windows ||
        defaultTargetPlatform == TargetPlatform.linux;
    final String mod = apple ? '⌘' : 'Ctrl+';
    // The bar takes the left inset: the notch or the Dynamic Island of a
    // phone in landscape sits beside its icons, not over a page.
    final EdgeInsets safe = MediaQuery.viewPaddingOf(context);
    final List<Widget> sections = <Widget>[
      for (final AppSection section in AppSection.values)
        Padding(
          padding: const EdgeInsets.only(bottom: 4),
          child: _SideItem(
            icon: sectionIcon(section),
            label: sectionLabel(context, section),
            current: section.index == shell.currentIndex,
            compact: compact,
            shortcut: keyboard ? '$mod${section.index + 1}' : null,
            onTap: () => onOpen(section.index),
          ),
        ),
    ];
    final Widget settings = _SideItem(
      icon: ZxIcons.settings,
      label: context.l10n.settings,
      current: false,
      compact: compact,
      shortcut: keyboard ? '$mod,' : null,
      onTap: () => context.push(settingsPath),
    );
    return Scaffold(
      // The pages move out of the keyboard's way themselves, as in the
      // phone shell: taken off here too, a phone in landscape loses its page
      // to the keyboard twice over.
      resizeToAvoidBottomInset: false,
      body: Row(
        crossAxisAlignment: CrossAxisAlignment.stretch,
        children: <Widget>[
          Container(
            key: ValueKey<String>(compact ? 'side-rail' : 'side-bar'),
            width: (compact ? sideRailWidth : sideBarWidth) + safe.left,
            padding: EdgeInsets.fromLTRB(
              12 + safe.left,
              compact
                  ? math.max(12, safe.top + 8)
                  : math.max(28, safe.top + 12),
              12,
              compact
                  ? math.max(12, safe.bottom + 8)
                  : math.max(20, safe.bottom + 8),
            ),
            decoration: BoxDecoration(
              border: Border(
                right: BorderSide(color: c.line, width: zx.edgeWidth),
              ),
            ),
            child: Semantics(
              container: true,
              explicitChildNodes: true,
              role: SemanticsRole.navigation,
              child: compact
                  // The rail keeps its sections in the middle, under the
                  // thumb, and Settings at the bottom.
                  ? Column(
                      crossAxisAlignment: CrossAxisAlignment.stretch,
                      children: <Widget>[
                        const Spacer(),
                        ...sections,
                        const Spacer(),
                        settings,
                      ],
                    )
                  : Column(
                      crossAxisAlignment: CrossAxisAlignment.stretch,
                      children: <Widget>[
                        Padding(
                          padding: const EdgeInsets.symmetric(horizontal: 10),
                          child: Text(
                            'ZXScanner',
                            maxLines: 1,
                            overflow: TextOverflow.ellipsis,
                            style: zx.text.heading.copyWith(color: c.ink),
                          ),
                        ),
                        const SizedBox(height: 20),
                        ...sections,
                        // History's folders, under the sections; with the
                        // rail they are behind History's Folders chip.
                        Expanded(
                          child:
                              AppSection.values[shell.currentIndex] ==
                                  AppSection.history
                              ? const Align(
                                  alignment: Alignment.topCenter,
                                  child: HistorySideFolders(),
                                )
                              : const SizedBox.shrink(),
                        ),
                        settings,
                      ],
                    ),
            ),
          ),
          Expanded(
            child: MediaQuery.removePadding(
              context: context,
              removeLeft: true,
              child: shell,
            ),
          ),
        ],
      ),
    );
  }
}

class _SideItem extends StatelessWidget {
  const _SideItem({
    required this.icon,
    required this.label,
    required this.current,
    required this.onTap,
    this.compact = false,
    this.shortcut,
  });

  final ScannerIconData icon;
  final String label;
  final bool current;

  /// The icon alone, its name in a tooltip: the rail.
  final bool compact;
  final String? shortcut;
  final VoidCallback onTap;

  @override
  Widget build(BuildContext context) {
    final ZxTheme zx = ZxTheme.of(context);
    final ZxColors c = zx.colors;
    final Color ink = current ? c.lockInk : c.ink;
    return Tappable(
      onTap: onTap,
      selected: current,
      semanticLabel: label,
      tooltip: compact
          ? (shortcut == null ? label : '$label  $shortcut')
          : null,
      excludeChildSemantics: true,
      focusRadius: BorderRadius.circular(radiusMd),
      builder: (BuildContext context, TapState state) => AnimatedContainer(
        duration: motion(context, motionFast),
        height: compact ? 48 : 44,
        padding: EdgeInsets.symmetric(horizontal: compact ? 0 : 12),
        alignment: compact ? Alignment.center : null,
        decoration: ShapeDecoration(
          color: current
              ? c.lockSoft
              : (state.hovered ? c.ink.withValues(alpha: 0.04) : null),
          shape: RoundedRectangleBorder(
            borderRadius: BorderRadius.circular(radiusMd),
            side: current && zx.highContrast
                ? BorderSide(color: c.lockInk, width: 2)
                : BorderSide.none,
          ),
        ),
        child: compact
            ? ScannerIcon(icon, color: ink)
            : Row(
                children: <Widget>[
                  ScannerIcon(icon, color: ink),
                  const SizedBox(width: 12),
                  Expanded(
                    child: Text(
                      label,
                      maxLines: 1,
                      overflow: TextOverflow.ellipsis,
                      style: zx.text.row.copyWith(color: ink),
                    ),
                  ),
                  if (shortcut != null)
                    Text(
                      shortcut!,
                      style: zx.text.mono.copyWith(color: c.inkMuted),
                    ),
                ],
              ),
      ),
    );
  }
}

/// Opens Settings: top right of every section on a phone, top left over
/// the camera; on a tablet and a desktop it is at the bottom of the side
/// bar.
class SettingsButton extends StatelessWidget {
  const SettingsButton({this.overCamera = false, super.key});

  /// The scanner's own glass button, in a scanner's foreground.
  final bool overCamera;

  @override
  Widget build(BuildContext context) {
    void open() => context.push(settingsPath);
    if (overCamera) {
      return ScannerButton(
        icon: ZxIcons.settings,
        label: context.l10n.settings,
        onPressed: open,
      );
    }
    return ZxIconButton(
      icon: ZxIcons.settings,
      tooltip: context.l10n.settings,
      onPressed: open,
    );
  }
}

/// The [SettingsButton] for a section's top bar: only where there is no side
/// bar.
List<Widget> sectionActions(BuildContext context) =>
    isWideLayout(context) ? const <Widget>[] : const <Widget>[SettingsButton()];

/// The icon of [section] in the tab bar and the side bar.
ScannerIconData sectionIcon(AppSection section) => switch (section) {
  AppSection.scan => ZxIcons.scan,
  AppSection.history => ZxIcons.history,
  AppSection.create => ZxIcons.create,
};

/// The name of [section] in the app's language.
String sectionLabel(BuildContext context, AppSection section) =>
    switch (section) {
      AppSection.scan => context.l10n.sectionScan,
      AppSection.history => context.l10n.sectionHistory,
      AppSection.create => context.l10n.sectionCreate,
    };
