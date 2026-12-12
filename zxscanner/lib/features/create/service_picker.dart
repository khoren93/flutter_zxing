import 'package:flutter_zxing/scanner.dart' show LinkService, ScannerIcon;
import 'package:material_ui/material_ui.dart';

import '../../app/l10n.dart';
import '../../ui/buttons.dart';
import '../../ui/icons.dart';
import '../../ui/tappable.dart';
import '../../ui/theme.dart';
import '../../ui/tokens.dart';
import 'create_widgets.dart';
import 'service_preset.dart';

/// Every app and service a link can open, in two columns, each with its
/// logo; the [current] one marked. The service picked, or `null`.
Future<LinkService?> pickService(
  BuildContext context, {
  required String title,
  required LinkService current,
}) => showModalBottomSheet<LinkService>(
  context: context,
  useRootNavigator: true,
  isScrollControlled: true,
  backgroundColor: Colors.transparent,
  showDragHandle: false,
  builder: (BuildContext context) => CreateSheet(
    title: title,
    action: ZxIconButton(
      icon: ZxIcons.close,
      tooltip: context.l10n.createClose,
      onPressed: () => Navigator.of(context).pop(),
    ),
    children: <Widget>[ServiceGrid(current: current)],
  ),
);

/// The services in two columns; a tap pops the one tapped.
class ServiceGrid extends StatelessWidget {
  const ServiceGrid({required this.current, super.key});

  final LinkService current;

  @override
  Widget build(BuildContext context) => LayoutBuilder(
    builder: (BuildContext context, BoxConstraints box) {
      final double w = (box.maxWidth - space2) / 2;
      return Wrap(
        key: const ValueKey<String>('create-services'),
        spacing: space2,
        runSpacing: space2,
        children: <Widget>[
          for (final LinkService s in LinkService.values)
            SizedBox(
              width: w,
              child: _ServiceTile(
                service: s,
                selected: s == current,
                onTap: () => Navigator.of(context).pop(s),
              ),
            ),
        ],
      );
    },
  );
}

class _ServiceTile extends StatelessWidget {
  const _ServiceTile({
    required this.service,
    required this.selected,
    required this.onTap,
  });

  final LinkService service;
  final bool selected;
  final VoidCallback onTap;

  @override
  Widget build(BuildContext context) {
    final ZxTheme zx = ZxTheme.of(context);
    final ZxColors c = zx.colors;
    return Tappable(
      onTap: onTap,
      semanticLabel: service.displayName,
      selected: selected,
      // The keyboard starts on the service already chosen.
      autofocus: selected,
      excludeChildSemantics: true,
      focusRadius: BorderRadius.circular(radiusMd),
      builder: (BuildContext context, TapState state) => PressFade(
        state: state,
        child: Container(
          constraints: const BoxConstraints(minHeight: 48),
          padding: const EdgeInsets.symmetric(horizontal: space3, vertical: 8),
          decoration: ShapeDecoration(
            color: selected
                ? c.lockSoft
                : state.hovered
                ? Color.alphaBlend(c.ink.withValues(alpha: 0.04), c.raised)
                : c.raised,
            shape: RoundedRectangleBorder(
              borderRadius: BorderRadius.circular(radiusMd),
              side: BorderSide(
                color: selected ? c.lockInk : c.line,
                width: zx.edgeWidth,
              ),
            ),
          ),
          child: Row(
            children: <Widget>[
              ScannerIcon(serviceIcon(service), size: 20, color: c.ink),
              const SizedBox(width: 10),
              Expanded(
                child: Text(
                  service.displayName,
                  maxLines: 2,
                  overflow: TextOverflow.ellipsis,
                  style: zx.text.row.copyWith(fontSize: 14, color: c.ink),
                ),
              ),
              if (selected)
                ScannerIcon(ZxIcons.check, size: 16, color: c.lockInk),
            ],
          ),
        ),
      ),
    );
  }
}
