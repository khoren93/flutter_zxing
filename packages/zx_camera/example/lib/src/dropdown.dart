// The example's one dropdown: a button that opens a list over everything, so
// no card, dialog or scroll view clips it. Keyboard: Enter, Space or the down
// arrow open it, the arrows move, Enter chooses, Escape closes. Screen readers
// hear a button with its value that expands, then choices of which one is
// selected: Flutter's combo box and list roles are not usable yet (3.50
// asserts on them).
import 'dart:math' as math;

import 'package:flutter/services.dart';
import 'package:material_ui/material_ui.dart';

/// One choice of a [Dropdown].
class DropdownItem<T> {
  /// Creates a choice.
  const DropdownItem(this.value, this.label, {this.detail});

  /// What is chosen.
  final T value;

  /// Its name.
  final String label;

  /// A line under the name.
  final String? detail;
}

/// Picks one value from a list.
class Dropdown<T> extends StatefulWidget {
  /// Creates the dropdown.
  const Dropdown({
    super.key,
    required this.label,
    required this.items,
    required this.value,
    required this.onChanged,
  });

  /// What is picked: shown above and read by screen readers.
  final String label;

  /// The choices.
  final List<DropdownItem<T>> items;

  /// The chosen value, or null.
  final T? value;

  /// Called with a new choice; null disables the dropdown.
  final ValueChanged<T>? onChanged;

  @override
  State<Dropdown<T>> createState() => _DropdownState<T>();
}

class _DropdownState<T> extends State<Dropdown<T>> {
  final OverlayPortalController _portal = OverlayPortalController();
  final LayerLink _link = LayerLink();
  final FocusNode _button = FocusNode(debugLabel: 'dropdown');
  int _active = 0;
  Size _size = Size.zero;

  bool get _enabled => widget.onChanged != null && widget.items.isNotEmpty;

  DropdownItem<T>? get _chosen {
    for (final item in widget.items) {
      if (item.value == widget.value) return item;
    }
    return null;
  }

  @override
  void dispose() {
    _button.dispose();
    super.dispose();
  }

  void _open() {
    if (!_enabled || _portal.isShowing) return;
    final box = context.findRenderObject() as RenderBox?;
    _size = box?.size ?? Size.zero;
    _active = math.max(
      0,
      widget.items.indexWhere((i) => i.value == widget.value),
    );
    setState(_portal.show);
    // The keys move in the list however it was opened.
    _button.requestFocus();
  }

  void _close() {
    if (!_portal.isShowing) return;
    setState(_portal.hide);
    _button.requestFocus();
  }

  void _choose(int index) {
    _close();
    final value = widget.items[index].value;
    if (value != widget.value) widget.onChanged?.call(value);
  }

  KeyEventResult _key(FocusNode node, KeyEvent event) {
    if (event is! KeyDownEvent && event is! KeyRepeatEvent) {
      return KeyEventResult.ignored;
    }
    final key = event.logicalKey;
    if (!_portal.isShowing) {
      if (key == LogicalKeyboardKey.arrowDown ||
          key == LogicalKeyboardKey.enter ||
          key == LogicalKeyboardKey.space) {
        _open();
        return KeyEventResult.handled;
      }
      return KeyEventResult.ignored;
    }
    final last = widget.items.length - 1;
    if (key == LogicalKeyboardKey.arrowDown) {
      setState(() => _active = math.min(last, _active + 1));
    } else if (key == LogicalKeyboardKey.arrowUp) {
      setState(() => _active = math.max(0, _active - 1));
    } else if (key == LogicalKeyboardKey.home) {
      setState(() => _active = 0);
    } else if (key == LogicalKeyboardKey.end) {
      setState(() => _active = last);
    } else if (key == LogicalKeyboardKey.enter ||
        key == LogicalKeyboardKey.space) {
      _choose(_active);
    } else if (key == LogicalKeyboardKey.escape ||
        key == LogicalKeyboardKey.tab) {
      _close();
    } else {
      return KeyEventResult.ignored;
    }
    return KeyEventResult.handled;
  }

  @override
  Widget build(BuildContext context) {
    final scheme = Theme.of(context).colorScheme;
    final chosen = _chosen;
    final open = _portal.isShowing;
    return Column(
      crossAxisAlignment: CrossAxisAlignment.stretch,
      mainAxisSize: MainAxisSize.min,
      children: [
        ExcludeSemantics(
          child: Padding(
            padding: const EdgeInsets.only(bottom: 6, left: 2),
            child: Text(
              widget.label,
              style: TextStyle(fontSize: 12, color: scheme.onSurfaceVariant),
            ),
          ),
        ),
        OverlayPortal(
          controller: _portal,
          overlayChildBuilder: _list,
          child: CompositedTransformTarget(
            link: _link,
            child: Semantics(
              label: widget.label,
              value: chosen?.label ?? '',
              expanded: open,
              enabled: _enabled,
              button: true,
              onTap: _enabled ? (open ? _close : _open) : null,
              excludeSemantics: true,
              child: Focus(
                focusNode: _button,
                onKeyEvent: _key,
                child: Builder(
                  builder: (context) {
                    final focused = Focus.of(context).hasFocus;
                    return Material(
                      color: scheme.surfaceContainerHigh,
                      shape: RoundedRectangleBorder(
                        borderRadius: BorderRadius.circular(14),
                        side: BorderSide(
                          color: open || focused
                              ? scheme.primary
                              : scheme.outlineVariant,
                        ),
                      ),
                      child: InkWell(
                        borderRadius: BorderRadius.circular(14),
                        canRequestFocus: false,
                        onTap: _enabled ? (open ? _close : _open) : null,
                        child: ConstrainedBox(
                          constraints: const BoxConstraints(minHeight: 52),
                          child: Padding(
                            padding: const EdgeInsets.symmetric(
                              horizontal: 14,
                              vertical: 8,
                            ),
                            child: Row(
                              children: [
                                Expanded(
                                  child: _texts(context, chosen, scheme, 15),
                                ),
                                AnimatedRotation(
                                  turns: open ? 0.5 : 0,
                                  duration: const Duration(milliseconds: 150),
                                  child: Icon(
                                    Icons.expand_more,
                                    size: 20,
                                    color: scheme.onSurfaceVariant,
                                  ),
                                ),
                              ],
                            ),
                          ),
                        ),
                      ),
                    );
                  },
                ),
              ),
            ),
          ),
        ),
      ],
    );
  }

  Widget _texts(
    BuildContext context,
    DropdownItem<T>? item,
    ColorScheme scheme,
    double size,
  ) => Column(
    crossAxisAlignment: CrossAxisAlignment.start,
    mainAxisSize: MainAxisSize.min,
    children: [
      Text(
        item?.label ?? '—',
        maxLines: 1,
        overflow: TextOverflow.ellipsis,
        style: TextStyle(
          fontSize: size,
          fontWeight: FontWeight.w500,
          color: scheme.onSurface,
        ),
      ),
      if (item?.detail case final detail?)
        Text(
          detail,
          maxLines: 1,
          overflow: TextOverflow.ellipsis,
          style: TextStyle(fontSize: 11, color: scheme.onSurfaceVariant),
        ),
    ],
  );

  Widget _list(BuildContext context) {
    final scheme = Theme.of(context).colorScheme;
    final media = MediaQuery.of(context);
    final box = this.context.findRenderObject() as RenderBox?;
    final top = box?.localToGlobal(Offset.zero).dy ?? 0;
    final below =
        media.size.height - media.padding.bottom - top - _size.height - 12;
    final above = top - media.padding.top - 12;
    const wanted = 320.0;
    final down = below >= math.min(wanted, 200) || below >= above;
    final room = math.max(120.0, math.min(wanted, down ? below : above));
    return Stack(
      children: [
        // A tap outside closes the list.
        Positioned.fill(
          child: GestureDetector(
            behavior: HitTestBehavior.opaque,
            onTap: _close,
            child: const SizedBox.expand(),
          ),
        ),
        CompositedTransformFollower(
          link: _link,
          showWhenUnlinked: false,
          targetAnchor: down ? Alignment.bottomLeft : Alignment.topLeft,
          followerAnchor: down ? Alignment.topLeft : Alignment.bottomLeft,
          offset: Offset(0, down ? 6 : -6),
          child: Align(
            alignment: Alignment.topLeft,
            child: SizedBox(
              width: _size.width,
              child: ConstrainedBox(
                constraints: BoxConstraints(maxHeight: room),
                child: Semantics(
                  label: '${widget.label}: choices',
                  explicitChildNodes: true,
                  child: Material(
                    color: scheme.surfaceContainerHighest,
                    elevation: 12,
                    shadowColor: Colors.black,
                    shape: RoundedRectangleBorder(
                      borderRadius: BorderRadius.circular(14),
                      side: BorderSide(color: scheme.outlineVariant),
                    ),
                    clipBehavior: Clip.antiAlias,
                    child: ListView.builder(
                      padding: const EdgeInsets.all(6),
                      shrinkWrap: true,
                      itemCount: widget.items.length,
                      itemBuilder: (context, index) =>
                          _option(context, index, scheme),
                    ),
                  ),
                ),
              ),
            ),
          ),
        ),
      ],
    );
  }

  Widget _option(BuildContext context, int index, ColorScheme scheme) {
    final item = widget.items[index];
    final selected = item.value == widget.value;
    final active = index == _active;
    return Semantics(
      selected: selected,
      inMutuallyExclusiveGroup: true,
      button: true,
      label: [item.label, ?item.detail].join(', '),
      onTap: () => _choose(index),
      excludeSemantics: true,
      child: Material(
        color: selected
            ? scheme.primary.withValues(alpha: 0.14)
            : active
            ? scheme.onSurface.withValues(alpha: 0.06)
            : Colors.transparent,
        borderRadius: BorderRadius.circular(10),
        child: InkWell(
          borderRadius: BorderRadius.circular(10),
          canRequestFocus: false,
          onTap: () => _choose(index),
          onHover: (on) {
            if (on) setState(() => _active = index);
          },
          child: Padding(
            padding: const EdgeInsets.symmetric(horizontal: 12, vertical: 10),
            child: Row(
              children: [
                Expanded(child: _texts(context, item, scheme, 14)),
                if (selected)
                  Icon(Icons.check, size: 18, color: scheme.primary),
              ],
            ),
          ),
        ),
      ),
    );
  }
}
