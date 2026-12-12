import 'dart:async';
import 'dart:math' as math;
import 'dart:ui' show SemanticsRole;

import 'package:flutter/services.dart';
import 'package:flutter_zxing/scanner.dart';
import 'package:material_ui/material_ui.dart';

import 'glass.dart';
import 'icons.dart';
import 'tappable.dart';
import 'theme.dart';
import 'tokens.dart';

/// One choice of a [ZxDropdown].
@immutable
final class ZxDropdownItem<T> {
  const ZxDropdownItem(this.value, this.label, {this.detail, this.icon});

  final T value;
  final String label;

  /// A second, quieter line.
  final String? detail;
  final ScannerIconData? icon;
}

/// The app's one dropdown: a button that opens a list of choices.
///
/// Never the system picker. The list opens in the overlay, so cards,
/// dialogs and scroll areas do not clip it, below the button or above it
/// when there is no room. Keyboard: Return, Space or the arrows open it;
/// the arrows, Home and End move; Return or Space choose; Escape closes;
/// typing jumps to a choice. Screen readers hear a button with its value
/// and whether it is expanded, and a list of choices with the chosen one
/// selected. (Flutter declares a combo box role but does not support it
/// yet, flutter/flutter#159741; its own dropdowns do the same as this one.)
class ZxDropdown<T> extends StatefulWidget {
  const ZxDropdown({
    required this.items,
    required this.value,
    required this.onChanged,
    required this.semanticLabel,
    this.inline = false,
    this.overCamera = false,
    this.placeholder,
    super.key,
  });

  final List<ZxDropdownItem<T>> items;

  /// The chosen value; `null` shows [placeholder].
  final T? value;

  /// Called with the choice; `null` disables the dropdown.
  final ValueChanged<T>? onChanged;

  /// What is chosen, for screen readers: usually the label next to it.
  final String semanticLabel;

  /// Quiet, without a box: the value at the end of a settings row.
  final bool inline;

  /// A glass pill over the camera, with its list dark in both themes.
  final bool overCamera;

  final String? placeholder;

  @override
  State<ZxDropdown<T>> createState() => _ZxDropdownState<T>();
}

class _ZxDropdownState<T> extends State<ZxDropdown<T>> {
  static const double _rowHeight = 44;
  static const double _maxListHeight = 320;
  static const double _gap = 6;
  static const double _margin = 8;

  final OverlayPortalController _portal = OverlayPortalController();
  final LayerLink _link = LayerLink();
  late final FocusNode _focus = FocusNode(
    debugLabel: 'ZxDropdown',
    onKeyEvent: _onKey,
  );
  final ScrollController _scroll = ScrollController();
  late final String _listId = 'zx-dropdown-${identityHashCode(this)}';

  int _active = -1;
  bool _above = false;
  bool _alignRight = false;
  double _width = 0;
  double _maxHeight = _maxListHeight;
  String _typed = '';
  Timer? _typedTimer;

  bool get _open => _portal.isShowing;

  int get _selectedIndex =>
      widget.items.indexWhere((ZxDropdownItem<T> i) => i.value == widget.value);

  @override
  void dispose() {
    _typedTimer?.cancel();
    _focus.dispose();
    _scroll.dispose();
    super.dispose();
  }

  void _show() {
    if (widget.onChanged == null || widget.items.isEmpty) {
      return;
    }
    final RenderBox box = context.findRenderObject()! as RenderBox;
    final Offset topLeft = box.localToGlobal(Offset.zero);
    final MediaQueryData media = MediaQuery.of(context);
    final double want = math.min(
      widget.items.length * (_rowHeight + 2) + 12,
      _maxListHeight,
    );
    final double below =
        media.size.height -
        media.viewInsets.bottom -
        media.padding.bottom -
        (topLeft.dy + box.size.height) -
        _gap -
        _margin;
    final double above = topLeft.dy - media.padding.top - _gap - _margin;
    _above = below < want && above > below;
    _maxHeight = math.max(
      _rowHeight + 12,
      math.min(want, _above ? above : below),
    );
    _width = widget.inline
        ? math.max(box.size.width, 240)
        : widget.overCamera
        ? math.max(box.size.width, 200)
        : box.size.width;
    _alignRight = topLeft.dx + _width > media.size.width - _margin;
    setState(() {
      _active = _selectedIndex < 0 ? 0 : _selectedIndex;
      _portal.show();
    });
    _focus.requestFocus();
    WidgetsBinding.instance.addPostFrameCallback((_) => _reveal());
  }

  void _hide() {
    if (_open) {
      setState(_portal.hide);
    }
  }

  void _toggle() => _open ? _hide() : _show();

  void _choose(int index) {
    final ZxDropdownItem<T> item = widget.items[index];
    _hide();
    if (item.value != widget.value) {
      widget.onChanged?.call(item.value);
    }
  }

  void _move(int index) {
    setState(() => _active = index.clamp(0, widget.items.length - 1));
    _reveal();
  }

  /// Scrolls the active row into view.
  void _reveal() {
    if (!_scroll.hasClients || _active < 0) {
      return;
    }
    final double top = _active * (_rowHeight + 2);
    final double viewport = _scroll.position.viewportDimension;
    if (top < _scroll.offset) {
      _scroll.jumpTo(top);
    } else if (top + _rowHeight > _scroll.offset + viewport - 12) {
      _scroll.jumpTo(
        math.min(
          top + _rowHeight + 12 - viewport,
          _scroll.position.maxScrollExtent,
        ),
      );
    }
  }

  void _typeAhead(String character) {
    _typedTimer?.cancel();
    _typedTimer = Timer(const Duration(milliseconds: 800), () => _typed = '');
    _typed += character.toLowerCase();
    final int n = widget.items.length;
    final int start = _typed.length == 1 ? _active + 1 : math.max(_active, 0);
    for (int k = 0; k < n; k++) {
      final int i = (start + k) % n;
      if (widget.items[i].label.toLowerCase().startsWith(_typed)) {
        if (!_open) {
          _choose(i);
        } else {
          _move(i);
        }
        return;
      }
    }
  }

  KeyEventResult _onKey(FocusNode node, KeyEvent event) {
    if (event is KeyUpEvent || widget.onChanged == null) {
      return KeyEventResult.ignored;
    }
    final LogicalKeyboardKey key = event.logicalKey;
    if (!_open) {
      if (key == LogicalKeyboardKey.arrowDown ||
          key == LogicalKeyboardKey.arrowUp) {
        _show();
        return KeyEventResult.handled;
      }
    } else {
      if (key == LogicalKeyboardKey.arrowDown) {
        _move(_active + 1);
      } else if (key == LogicalKeyboardKey.arrowUp) {
        _move(_active - 1);
      } else if (key == LogicalKeyboardKey.home ||
          key == LogicalKeyboardKey.pageUp) {
        _move(0);
      } else if (key == LogicalKeyboardKey.end ||
          key == LogicalKeyboardKey.pageDown) {
        _move(widget.items.length - 1);
      } else if (key == LogicalKeyboardKey.enter ||
          key == LogicalKeyboardKey.numpadEnter ||
          key == LogicalKeyboardKey.space) {
        _choose(_active);
      } else if (key == LogicalKeyboardKey.escape) {
        _hide();
      } else if (key == LogicalKeyboardKey.tab) {
        _hide();
        return KeyEventResult.ignored;
      } else {
        final String? ch = event.character;
        if (ch != null && ch.trim().isNotEmpty) {
          _typeAhead(ch);
        }
      }
      return KeyEventResult.handled;
    }
    final String? ch = event.character;
    if (ch != null &&
        ch.trim().isNotEmpty &&
        !HardwareKeyboard.instance.isMetaPressed &&
        !HardwareKeyboard.instance.isControlPressed) {
      _typeAhead(ch);
      return KeyEventResult.handled;
    }
    return KeyEventResult.ignored;
  }

  @override
  Widget build(BuildContext context) {
    final ZxTheme zx = ZxTheme.of(context);
    final ZxColors c = zx.colors;
    final int selected = _selectedIndex;
    final ZxDropdownItem<T>? current = selected < 0
        ? null
        : widget.items[selected];
    final String shown = current?.label ?? widget.placeholder ?? '';

    final Widget button = Tappable(
      onTap: widget.onChanged == null ? null : _toggle,
      focusNode: _focus,
      semanticLabel: widget.semanticLabel,
      semanticValue: shown,
      expanded: _open,
      controlsNodes: _open ? <String>{_listId} : null,
      excludeChildSemantics: true,
      focusRadius: BorderRadius.circular(widget.overCamera ? 999 : radiusMd),
      builder: (BuildContext context, TapState state) {
        if (widget.overCamera) {
          return PressFade(
            state: state,
            child: ZxGlass(
              child: SizedBox(
                height: 44,
                child: Padding(
                  padding: const EdgeInsets.only(left: 18, right: 12),
                  child: Row(
                    mainAxisSize: MainAxisSize.min,
                    children: <Widget>[
                      Flexible(
                        child: Text(
                          shown,
                          maxLines: 1,
                          overflow: TextOverflow.ellipsis,
                          style: zx.text.row.copyWith(
                            color: const Color(0xFFFFFFFF),
                          ),
                        ),
                      ),
                      const SizedBox(width: 4),
                      const ScannerIcon(
                        ZxIcons.chevDown,
                        size: 18,
                        color: Color(0xB3FFFFFF),
                      ),
                    ],
                  ),
                ),
              ),
            ),
          );
        }
        final Color ink = widget.inline && !_open ? c.inkMuted : c.ink;
        final BorderSide side = _open
            ? BorderSide(
                color: zx.highContrast ? c.lockInk : zx.accent.fill,
                width: 2,
              )
            : widget.inline
            ? BorderSide.none
            : BorderSide(color: c.line, width: zx.edgeWidth);
        return PressFade(
          state: TapState(enabled: state.enabled),
          child: AnimatedContainer(
            duration: motion(context, motionFast),
            height: widget.inline ? 36 : 48,
            padding: widget.inline
                ? const EdgeInsets.only(left: 10, right: 6)
                : const EdgeInsets.only(left: 14, right: 12),
            decoration: ShapeDecoration(
              color: widget.inline
                  ? (_open || state.hovered
                        ? c.surface
                        : c.surface.withValues(alpha: 0))
                  : c.raised,
              shape: RoundedRectangleBorder(
                borderRadius: BorderRadius.circular(radiusMd),
                side: side,
              ),
            ),
            child: Row(
              mainAxisSize: widget.inline ? MainAxisSize.min : MainAxisSize.max,
              children: <Widget>[
                if (!widget.inline && current?.icon != null) ...<Widget>[
                  ScannerIcon(current!.icon!, size: 20, color: c.ink),
                  const SizedBox(width: 10),
                ],
                Flexible(
                  fit: widget.inline ? FlexFit.loose : FlexFit.tight,
                  child: Text(
                    shown,
                    maxLines: 1,
                    overflow: TextOverflow.ellipsis,
                    style:
                        (widget.inline
                                ? zx.text.row.copyWith(
                                    fontWeight: FontWeight.w500,
                                  )
                                : zx.text.row)
                            .copyWith(
                              color: current == null ? c.inkMuted : ink,
                            ),
                  ),
                ),
                const SizedBox(width: 4),
                ScannerIcon(ZxIcons.chevDown, size: 20, color: c.inkMuted),
              ],
            ),
          ),
        );
      },
    );

    return TapRegion(
      groupId: _listId,
      child: CompositedTransformTarget(
        link: _link,
        child: OverlayPortal(
          controller: _portal,
          overlayChildBuilder: widget.overCamera ? _darkList : _list,
          child: button,
        ),
      ),
    );
  }

  /// The list of a dropdown over the camera: dark in both themes.
  Widget _darkList(BuildContext context) => Theme(
    data: buildTheme(
      brightness: Brightness.dark,
      highContrast: ZxTheme.of(context).highContrast,
      accent: ZxTheme.of(context).accent,
      latin: usesLatinScript(Localizations.localeOf(context)),
    ),
    child: Builder(builder: _list),
  );

  Widget _list(BuildContext context) {
    final ZxTheme zx = ZxTheme.of(context);
    final ZxColors c = zx.colors;
    final Alignment target = _above
        ? (_alignRight ? Alignment.topRight : Alignment.topLeft)
        : (_alignRight ? Alignment.bottomRight : Alignment.bottomLeft);
    final Alignment follower = _above
        ? (_alignRight ? Alignment.bottomRight : Alignment.bottomLeft)
        : (_alignRight ? Alignment.topRight : Alignment.topLeft);
    return Align(
      alignment: Alignment.topLeft,
      child: CompositedTransformFollower(
        link: _link,
        showWhenUnlinked: false,
        targetAnchor: target,
        followerAnchor: follower,
        offset: Offset(0, _above ? -_gap : _gap),
        child: TapRegion(
          groupId: _listId,
          onTapOutside: (_) => _hide(),
          child: Container(
            width: _width,
            constraints: BoxConstraints(maxHeight: _maxHeight),
            decoration: BoxDecoration(
              color: c.raised,
              borderRadius: BorderRadius.circular(18),
              border: Border.all(color: c.line, width: zx.edgeWidth),
              boxShadow: <BoxShadow>[
                BoxShadow(
                  color: c.shadow,
                  blurRadius: 40,
                  offset: const Offset(0, 18),
                ),
              ],
            ),
            child: ClipRRect(
              borderRadius: BorderRadius.circular(18),
              child: SingleChildScrollView(
                controller: _scroll,
                padding: const EdgeInsets.all(6),
                // The list role sits right above the choices, inside the
                // scroll view, as screen readers expect.
                child: Semantics(
                  container: true,
                  explicitChildNodes: true,
                  role: SemanticsRole.list,
                  identifier: _listId,
                  child: Column(
                    crossAxisAlignment: CrossAxisAlignment.stretch,
                    children: <Widget>[
                      for (int i = 0; i < widget.items.length; i++) ...<Widget>[
                        if (i > 0) const SizedBox(height: 2),
                        _option(context, i),
                      ],
                    ],
                  ),
                ),
              ),
            ),
          ),
        ),
      ),
    );
  }

  Widget _option(BuildContext context, int i) {
    final ZxTheme zx = ZxTheme.of(context);
    final ZxColors c = zx.colors;
    final ZxDropdownItem<T> item = widget.items[i];
    final bool chosen = item.value == widget.value;
    final bool active = i == _active;
    final Color ink = chosen ? c.lockInk : c.ink;
    return Semantics(
      role: SemanticsRole.listItem,
      selected: chosen,
      button: true,
      label: item.detail == null ? item.label : '${item.label}, ${item.detail}',
      excludeSemantics: true,
      onTap: () => _choose(i),
      child: MouseRegion(
        cursor: SystemMouseCursors.click,
        onEnter: (_) => setState(() => _active = i),
        child: GestureDetector(
          behavior: HitTestBehavior.opaque,
          onTap: () => _choose(i),
          child: Container(
            constraints: const BoxConstraints(minHeight: _rowHeight),
            padding: const EdgeInsets.symmetric(horizontal: space3),
            decoration: BoxDecoration(
              color: chosen
                  ? c.lockSoft
                  : (active ? c.ink.withValues(alpha: 0.05) : null),
              borderRadius: BorderRadius.circular(12),
              border:
                  active &&
                      _focus.highlightMode == FocusHighlightMode.traditional
                  ? Border.all(color: c.focus, width: 2)
                  : null,
            ),
            child: Row(
              children: <Widget>[
                if (item.icon != null) ...<Widget>[
                  ScannerIcon(item.icon!, size: 20, color: ink),
                  const SizedBox(width: 10),
                ],
                Expanded(
                  child: Text(
                    item.label,
                    style: zx.text.row.copyWith(fontSize: 14, color: ink),
                  ),
                ),
                if (item.detail != null)
                  // A long detail gives way to the label.
                  Flexible(
                    child: Text(
                      item.detail!,
                      maxLines: 1,
                      overflow: TextOverflow.ellipsis,
                      style: zx.text.rowDetail.copyWith(
                        fontSize: 12,
                        color: c.inkMuted,
                      ),
                    ),
                  ),
                if (chosen) ...<Widget>[
                  const SizedBox(width: space2),
                  ScannerIcon(ZxIcons.check, size: 18, color: c.lockInk),
                ],
              ],
            ),
          ),
        ),
      ),
    );
  }
}
