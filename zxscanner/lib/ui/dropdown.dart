import 'dart:async';
import 'dart:math' as math;
import 'dart:ui' show SemanticsRole;

import 'package:flutter/services.dart';
import 'package:flutter_zxing/scanner.dart';
import 'package:material_ui/material_ui.dart';

import 'fields.dart';
import 'glass.dart';
import 'icons.dart';
import 'tappable.dart';
import 'theme.dart';
import 'tokens.dart';

/// One choice of a [ZxDropdown].
@immutable
final class ZxDropdownItem<T> {
  const ZxDropdownItem(
    this.value,
    this.label, {
    this.detail,
    this.icon,
    this.enabled = true,
    this.short,
    this.keywords,
    this.leading,
  });

  final T value;
  final String label;

  /// What the button shows when this is chosen, when not [label]: a
  /// country's flag and calling code where the list has its name.
  final String? short;

  /// More words a search of the list finds this choice by.
  final String? keywords;

  /// A second, quieter line.
  final String? detail;
  final ScannerIconData? icon;

  /// A picture before the label in the list, in place of [icon]: a sample
  /// of a code format.
  final Widget? leading;

  /// `false` shows the choice greyed out, and it cannot be chosen: the
  /// arrows, Home, End and typing pass over it.
  final bool enabled;
}

/// The search field at the top of a long list of a [ZxDropdown].
@immutable
final class ZxDropdownSearch {
  const ZxDropdownSearch({
    required this.hint,
    required this.clearLabel,
    required this.noMatches,
  });

  /// The empty field's text, and its name for screen readers.
  final String hint;

  /// The clear button's name.
  final String clearLabel;

  /// Shown when no choice matches.
  final String noMatches;
}

/// The app's one dropdown: a button that opens a list of choices.
///
/// Never the system picker. The list opens in the overlay, so cards,
/// dialogs and scroll areas do not clip it, below the button or above it
/// when there is no room. Keyboard: Return, Space or the arrows open it;
/// the arrows, Home and End move; Return or Space choose; Escape closes;
/// typing jumps to a choice. A long list has a search field on top
/// ([search]): it takes the keyboard when the list opens, typing on the
/// closed button starts it, and the arrows, Return and Escape still work
/// the list from it. Screen readers hear a button with its value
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
    this.menuWidth,
    this.search,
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

  /// The least width of the open list, when its choices carry long details;
  /// never wider than the screen.
  final double? menuWidth;

  /// A search field over the list, for a long one: countries.
  final ZxDropdownSearch? search;

  @override
  State<ZxDropdown<T>> createState() => _ZxDropdownState<T>();
}

class _ZxDropdownState<T> extends State<ZxDropdown<T>> {
  static const double _rowHeight = 44;
  static const double _maxListHeight = 320;
  static const double _gap = 6;
  static const double _margin = 8;
  static const double _searchHeight = 48 + 6;

  final OverlayPortalController _portal = OverlayPortalController();
  final LayerLink _link = LayerLink();
  late final FocusNode _focus = FocusNode(
    debugLabel: 'ZxDropdown',
    onKeyEvent: _onKey,
  );
  final ScrollController _scroll = ScrollController();
  final TextEditingController _query = TextEditingController();
  late final FocusNode _searchFocus = FocusNode(
    debugLabel: 'ZxDropdown search',
    onKeyEvent: _onSearchKey,
  );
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
    _searchFocus.dispose();
    _query.dispose();
    _scroll.dispose();
    super.dispose();
  }

  bool get _searchable => widget.search != null;

  /// Whether choice [i] matches the search; every choice without one.
  bool _shows(int i) {
    final String q = _query.text.trim().toLowerCase();
    if (q.isEmpty) {
      return true;
    }
    final ZxDropdownItem<T> item = widget.items[i];
    return <String?>[
      item.label,
      item.detail,
      item.short,
      item.keywords,
    ].any((String? s) => s != null && s.toLowerCase().contains(q));
  }

  /// The choices the search leaves, by their index.
  List<int> get _visible => <int>[
    for (int i = 0; i < widget.items.length; i++)
      if (_shows(i)) i,
  ];

  /// Places the list below the button, or above it when there is more
  /// room there: on opening, and again for a searchable list when the
  /// keyboard comes or goes.
  void _place(MediaQueryData media) {
    final RenderObject? object = context.findRenderObject();
    if (object is! RenderBox || !object.attached || !object.hasSize) {
      return;
    }
    final RenderBox box = object;
    final Offset topLeft = box.localToGlobal(Offset.zero);
    final int rows = _searchable
        ? math.max(_visible.length, 1)
        : widget.items.length;
    final double want = math.min(
      rows * (_rowHeight + 2) + 12 + (_searchable ? _searchHeight : 0),
      _maxListHeight + (_searchable ? _searchHeight : 0),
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
      _rowHeight + 12 + (_searchable ? _searchHeight : 0),
      math.min(want, _above ? above : below),
    );
    _width = widget.inline
        ? math.max(box.size.width, 240)
        : widget.overCamera
        ? math.max(box.size.width, 200)
        : box.size.width;
    final double? menuWidth = widget.menuWidth;
    if (menuWidth != null) {
      _width = math.min(
        math.max(_width, menuWidth),
        media.size.width - 2 * _margin,
      );
    }
    _alignRight = topLeft.dx + _width > media.size.width - _margin;
  }

  void _show({String query = ''}) {
    if (widget.onChanged == null || widget.items.isEmpty) {
      return;
    }
    _query.value = TextEditingValue(
      text: query,
      selection: TextSelection.collapsed(offset: query.length),
    );
    _place(MediaQuery.of(context));
    setState(() {
      _active = _selectedIndex < 0 || query.isNotEmpty
          ? _step(-1, 1)
          : _selectedIndex;
      _portal.show();
    });
    if (_searchable) {
      _searchFocus.requestFocus();
    } else {
      _focus.requestFocus();
    }
    WidgetsBinding.instance.addPostFrameCallback((_) => _reveal());
  }

  void _hide() {
    if (_open) {
      final bool searching = _searchFocus.hasFocus;
      setState(_portal.hide);
      // The keyboard goes back to the button the list came from.
      if (searching) {
        _focus.requestFocus();
      }
    }
  }

  void _searched(String _) {
    setState(() {
      final int selected = _selectedIndex;
      _active = selected >= 0 && _query.text.trim().isEmpty
          ? selected
          : _step(-1, 1);
    });
    if (_scroll.hasClients) {
      _scroll.jumpTo(0);
    }
    WidgetsBinding.instance.addPostFrameCallback((_) => _reveal());
  }

  void _toggle() => _open ? _hide() : _show();

  void _choose(int index) {
    if (index < 0) {
      return;
    }
    final ZxDropdownItem<T> item = widget.items[index];
    if (!item.enabled || !_shows(index)) {
      return;
    }
    _hide();
    if (item.value != widget.value) {
      widget.onChanged?.call(item.value);
    }
  }

  void _move(int index) {
    setState(() => _active = index.clamp(0, widget.items.length - 1));
    _reveal();
  }

  /// The first choice that can be chosen after [from] in [direction] (1 or
  /// -1), or [from] when there is none.
  int _step(int from, int direction) {
    for (
      int i = from + direction;
      i >= 0 && i < widget.items.length;
      i += direction
    ) {
      if (widget.items[i].enabled && _shows(i)) {
        return i;
      }
    }
    return from;
  }

  /// Scrolls the active row into view.
  void _reveal() {
    if (!_scroll.hasClients || _active < 0) {
      return;
    }
    final int row = _searchable ? _visible.indexOf(_active) : _active;
    if (row < 0) {
      return;
    }
    final double top = row * (_rowHeight + 2);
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
      if (widget.items[i].enabled &&
          widget.items[i].label.toLowerCase().startsWith(_typed)) {
        if (!_open) {
          _choose(i);
        } else {
          _move(i);
        }
        return;
      }
    }
  }

  /// The keys of the search field that work the list; the rest type.
  KeyEventResult _onSearchKey(FocusNode node, KeyEvent event) {
    if (event is KeyUpEvent || !_open) {
      return KeyEventResult.ignored;
    }
    final LogicalKeyboardKey key = event.logicalKey;
    if (key == LogicalKeyboardKey.arrowDown) {
      _move(_step(_active, 1));
    } else if (key == LogicalKeyboardKey.arrowUp) {
      _move(_step(_active, -1));
    } else if (key == LogicalKeyboardKey.pageUp) {
      _move(_step(-1, 1));
    } else if (key == LogicalKeyboardKey.pageDown) {
      _move(_step(widget.items.length, -1));
    } else if (key == LogicalKeyboardKey.enter ||
        key == LogicalKeyboardKey.numpadEnter) {
      if (_active >= 0 && _shows(_active)) {
        _choose(_active);
      }
    } else if (key == LogicalKeyboardKey.escape) {
      _hide();
    } else if (key == LogicalKeyboardKey.tab) {
      _hide();
      return KeyEventResult.ignored;
    } else {
      return KeyEventResult.ignored;
    }
    return KeyEventResult.handled;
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
        _move(_step(_active, 1));
      } else if (key == LogicalKeyboardKey.arrowUp) {
        _move(_step(_active, -1));
      } else if (key == LogicalKeyboardKey.home ||
          key == LogicalKeyboardKey.pageUp) {
        _move(_step(-1, 1));
      } else if (key == LogicalKeyboardKey.end ||
          key == LogicalKeyboardKey.pageDown) {
        _move(_step(widget.items.length, -1));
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
      // Typing on a searchable list's button starts the search.
      if (_searchable) {
        _show(query: ch);
      } else {
        _typeAhead(ch);
      }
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
    final String shown =
        current?.short ?? current?.label ?? widget.placeholder ?? '';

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
    // The keyboard of the search field takes room: the list moves.
    if (_searchable) {
      _place(MediaQuery.of(context));
    }
    final List<int> visible = _visible;
    final ZxDropdownSearch? search = widget.search;
    final Widget choices = SingleChildScrollView(
      controller: _scroll,
      padding: EdgeInsets.fromLTRB(6, search == null ? 6 : 0, 6, 6),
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
            for (int k = 0; k < visible.length; k++) ...<Widget>[
              if (k > 0) const SizedBox(height: 2),
              _option(context, visible[k]),
            ],
            if (visible.isEmpty && search != null)
              Padding(
                padding: const EdgeInsets.symmetric(
                  horizontal: space3,
                  vertical: space3,
                ),
                child: Semantics(
                  liveRegion: true,
                  child: Text(
                    search.noMatches,
                    style: zx.text.rowDetail.copyWith(color: c.inkMuted),
                  ),
                ),
              ),
          ],
        ),
      ),
    );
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
              child: search == null
                  ? choices
                  : Column(
                      mainAxisSize: MainAxisSize.min,
                      crossAxisAlignment: CrossAxisAlignment.stretch,
                      children: <Widget>[
                        Padding(
                          padding: const EdgeInsets.fromLTRB(6, 6, 6, 6),
                          child: Semantics(
                            label: search.hint,
                            child: ZxSearchField(
                              key: const ValueKey<String>('zx-dropdown-search'),
                              hint: search.hint,
                              clearLabel: search.clearLabel,
                              controller: _query,
                              focusNode: _searchFocus,
                              onChanged: _searched,
                            ),
                          ),
                        ),
                        Flexible(child: choices),
                      ],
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
    final bool enabled = item.enabled;
    final bool active = enabled && i == _active;
    final Color ink = chosen
        ? c.lockInk
        : (enabled ? c.ink : c.ink.withValues(alpha: 0.38));
    final Color quiet = enabled
        ? c.inkMuted
        : c.inkMuted.withValues(alpha: 0.6);
    return Semantics(
      role: SemanticsRole.listItem,
      selected: chosen,
      button: true,
      enabled: enabled,
      label: item.detail == null ? item.label : '${item.label}, ${item.detail}',
      excludeSemantics: true,
      onTap: enabled ? () => _choose(i) : null,
      child: MouseRegion(
        cursor: enabled ? SystemMouseCursors.click : SystemMouseCursors.basic,
        onEnter: enabled ? (_) => setState(() => _active = i) : null,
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
                if (item.leading case final Widget leading) ...<Widget>[
                  Opacity(opacity: item.enabled ? 1 : 0.4, child: leading),
                  const SizedBox(width: 10),
                ] else if (item.icon != null) ...<Widget>[
                  ScannerIcon(item.icon!, size: 20, color: ink),
                  const SizedBox(width: 10),
                ],
                if (item.detail == null)
                  Expanded(
                    child: Text(
                      item.label,
                      style: zx.text.row.copyWith(fontSize: 14, color: ink),
                    ),
                  )
                else ...<Widget>[
                  // The label takes only what it needs; the detail the
                  // rest, on two lines when it is long.
                  ConstrainedBox(
                    constraints: BoxConstraints(maxWidth: _width * 0.55),
                    child: Text(
                      item.label,
                      style: zx.text.row.copyWith(fontSize: 14, color: ink),
                    ),
                  ),
                  const SizedBox(width: space3),
                  Expanded(
                    child: Text(
                      item.detail!,
                      maxLines: 2,
                      overflow: TextOverflow.ellipsis,
                      textAlign: TextAlign.end,
                      style: zx.text.rowDetail.copyWith(
                        fontSize: 12,
                        color: quiet,
                      ),
                    ),
                  ),
                ],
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
