// The one dropdown of the diagnostics: a value picked from a list. Not the
// platform's dropdown: a compact outlined button whose list opens in the
// overlay, above cards and scroll areas, in the app's light or dark theme.
// material.dart is deprecated since Flutter 3.47 in favour of package:material_ui,
// which needs Flutter 3.47; the example still supports Flutter 3.41.
// ignore: deprecated_member_use
import 'package:flutter/material.dart';

/// Picks one of [values]. Keyboard: Tab to it, Enter or Space opens the
/// list, the arrows move, Enter picks, Escape closes. Screen readers hear a
/// button with [semanticLabel], the value and whether the list is open,
/// and a menu of choices with the current one selected.
class DiagDropdown<T> extends StatefulWidget {
  /// Creates the dropdown.
  const DiagDropdown({
    super.key,
    required this.value,
    required this.values,
    required this.label,
    required this.onChanged,
    this.semanticLabel,
  });

  /// The value shown.
  final T value;

  /// The values to pick from, in their order.
  final List<T> values;

  /// The text of a value.
  final String Function(T value) label;

  /// Called with the value picked; `null` disables the dropdown.
  final ValueChanged<T>? onChanged;

  /// What is picked, for screen readers, such as "Camera plugin".
  final String? semanticLabel;

  @override
  State<DiagDropdown<T>> createState() => _DiagDropdownState<T>();
}

class _DiagDropdownState<T> extends State<DiagDropdown<T>> {
  final MenuController _menu = MenuController();
  final FocusNode _button = FocusNode(debugLabel: 'DiagDropdown');

  @override
  void dispose() {
    _button.dispose();
    super.dispose();
  }

  void _pick(T value) {
    widget.onChanged?.call(value);
    _button.requestFocus();
  }

  @override
  Widget build(BuildContext context) {
    final ColorScheme colors = Theme.of(context).colorScheme;
    final bool enabled = widget.onChanged != null;
    return MenuAnchor(
      controller: _menu,
      childFocusNode: _button,
      style: MenuStyle(
        backgroundColor: WidgetStatePropertyAll<Color>(
          colors.surfaceContainerHigh,
        ),
        shape: WidgetStatePropertyAll<OutlinedBorder>(
          RoundedRectangleBorder(borderRadius: BorderRadius.circular(12)),
        ),
        // The list stays inside the screen and scrolls when it is long.
        maximumSize: const WidgetStatePropertyAll<Size>(Size(320, 420)),
      ),
      menuChildren: <Widget>[
        for (final T v in widget.values)
          Semantics(
            selected: v == widget.value,
            child: MenuItemButton(
              onPressed: () => _pick(v),
              leadingIcon: v == widget.value
                  ? Icon(Icons.check, size: 18, color: colors.primary)
                  : const SizedBox(width: 18),
              child: Text(widget.label(v)),
            ),
          ),
      ],
      builder: (BuildContext context, MenuController menu, Widget? _) =>
          MergeSemantics(
            child: Semantics(
              // A button with its value that expands: what screen readers say
              // of a combo box. Flutter's comboBox role is not supported yet.
              button: true,
              label: widget.semanticLabel,
              value: widget.label(widget.value),
              expanded: menu.isOpen,
              enabled: enabled,
              child: OutlinedButton(
                focusNode: _button,
                onPressed: enabled
                    ? () => menu.isOpen ? menu.close() : menu.open()
                    : null,
                style: OutlinedButton.styleFrom(
                  visualDensity: VisualDensity.compact,
                  minimumSize: const Size(48, 40),
                  padding: const EdgeInsets.only(left: 12, right: 6),
                  shape: RoundedRectangleBorder(
                    borderRadius: BorderRadius.circular(10),
                  ),
                ),
                child: ExcludeSemantics(
                  child: Row(
                    mainAxisSize: MainAxisSize.min,
                    children: <Widget>[
                      Flexible(
                        child: Text(
                          widget.label(widget.value),
                          overflow: TextOverflow.ellipsis,
                        ),
                      ),
                      Icon(
                        menu.isOpen ? Icons.expand_less : Icons.expand_more,
                        size: 20,
                      ),
                    ],
                  ),
                ),
              ),
            ),
          ),
    );
  }
}
