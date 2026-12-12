import 'package:flutter/services.dart';
import 'package:flutter_zxing/scanner.dart';
import 'package:material_ui/material_ui.dart';

import 'icons.dart';
import 'tappable.dart';
import 'theme.dart';
import 'tokens.dart';

/// Draws a field's box: raised with an edge, a ring of the accent while it
/// is being edited.
class FieldBox extends StatelessWidget {
  const FieldBox({
    required this.active,
    required this.child,
    this.height = 48,
    this.padding = const EdgeInsets.symmetric(horizontal: 14),
    this.invalid = false,
    super.key,
  });

  final bool active;
  final Widget child;
  final double? height;
  final EdgeInsetsGeometry padding;

  /// The value has a problem: a red edge, also while editing.
  final bool invalid;

  @override
  Widget build(BuildContext context) {
    final ZxTheme zx = ZxTheme.of(context);
    final ZxColors c = zx.colors;
    return AnimatedContainer(
      duration: motion(context, motionFast),
      curve: easeStandard,
      height: height,
      padding: padding,
      alignment: Alignment.centerLeft,
      decoration: ShapeDecoration(
        color: c.raised,
        shape: RoundedRectangleBorder(
          borderRadius: BorderRadius.circular(radiusMd),
          side: invalid
              ? BorderSide(color: c.danger, width: 2)
              : active
              ? BorderSide(
                  color: zx.highContrast ? c.lockInk : zx.accent.fill,
                  width: 2,
                )
              : BorderSide(color: c.line, width: zx.edgeWidth),
        ),
      ),
      child: child,
    );
  }
}

/// A text field with its label above.
class ZxTextField extends StatefulWidget {
  const ZxTextField({
    required this.label,
    this.controller,
    this.hint,
    this.mono = false,
    this.obscure = false,
    this.keyboardType,
    this.textInputAction,
    this.onChanged,
    this.onSubmitted,
    this.error,
    this.autofocus = false,
    this.help,
    this.trailing = const <Widget>[],
    this.unit,
    this.maxLines = 1,
    this.focusNode,
    this.leading = const <Widget>[],
    this.inputFormatters,
    this.autofillHints,
    this.warning,
    super.key,
  });

  final String label;
  final TextEditingController? controller;
  final String? hint;

  /// Payloads, keys, numbers as they are: in mono.
  final bool mono;
  final bool obscure;
  final TextInputType? keyboardType;
  final TextInputAction? textInputAction;
  final ValueChanged<String>? onChanged;
  final ValueChanged<String>? onSubmitted;

  /// A problem with the value, shown under the field; the field is
  /// edged in red.
  final String? error;

  /// Whether it takes focus when shown, as in a dialog that asks for it.
  final bool autofocus;

  /// A quiet line under the field when there is no [error].
  final String? help;

  /// Buttons inside the field, after the value: show a password, make one.
  final List<Widget> trailing;

  /// A unit after the value: `EUR`, `mm`.
  final String? unit;

  /// More than 1: the field grows up to this many lines.
  final int maxLines;

  final FocusNode? focusNode;

  /// Inside the field, before the value: a phone number's country.
  final List<Widget> leading;

  final List<TextInputFormatter>? inputFormatters;
  final Iterable<String>? autofillHints;

  /// A doubt about the value that does not stop anything, under the field
  /// when there is no [error]: a number that looks wrong for its country.
  final String? warning;

  @override
  State<ZxTextField> createState() => _ZxTextFieldState();
}

class _ZxTextFieldState extends State<ZxTextField> {
  FocusNode? _own;

  FocusNode get _focus => widget.focusNode ?? (_own ??= FocusNode());

  @override
  void initState() {
    super.initState();
    _focus.addListener(_changed);
  }

  @override
  void didUpdateWidget(ZxTextField oldWidget) {
    super.didUpdateWidget(oldWidget);
    if (oldWidget.focusNode != widget.focusNode) {
      (oldWidget.focusNode ?? _own)?.removeListener(_changed);
      _focus.addListener(_changed);
    }
  }

  void _changed() => setState(() {});

  @override
  void dispose() {
    _focus.removeListener(_changed);
    _own?.dispose();
    super.dispose();
  }

  @override
  Widget build(BuildContext context) {
    final ZxTheme zx = ZxTheme.of(context);
    final ZxColors c = zx.colors;
    final TextStyle style = (widget.mono ? zx.text.payload : zx.text.body)
        .copyWith(color: c.ink, fontWeight: FontWeight.w500);
    return Column(
      crossAxisAlignment: CrossAxisAlignment.stretch,
      mainAxisSize: MainAxisSize.min,
      children: <Widget>[
        Padding(
          padding: const EdgeInsets.only(bottom: 6),
          // Said by the field itself, below.
          child: ExcludeSemantics(
            child: Text(
              widget.label,
              style: zx.text.label.copyWith(
                letterSpacing: 0,
                color: c.inkMuted,
              ),
            ),
          ),
        ),
        // The whole box is the field: a node of its own named by the label
        // (alone, a field's semantics joined the page's), and a tap beside
        // the text still focuses it.
        Semantics(
          container: true,
          label: widget.label,
          child: GestureDetector(
            behavior: HitTestBehavior.opaque,
            excludeFromSemantics: true,
            onTap: _focus.requestFocus,
            child: FieldBox(
              active: _focus.hasFocus,
              invalid: widget.error != null,
              height: widget.maxLines > 1 ? null : 48,
              padding: EdgeInsets.only(
                left: widget.leading.isEmpty ? 14 : 4,
                right: widget.trailing.isEmpty ? 14 : 4,
                top: widget.maxLines > 1 ? 12 : 0,
                bottom: widget.maxLines > 1 ? 12 : 0,
              ),
              child: Row(
                children: <Widget>[
                  ...widget.leading,
                  Expanded(
                    child: TextField(
                      controller: widget.controller,
                      focusNode: _focus,
                      autofocus: widget.autofocus,
                      obscureText: widget.obscure,
                      keyboardType: widget.maxLines > 1
                          ? TextInputType.multiline
                          : widget.keyboardType,
                      textInputAction: widget.textInputAction,
                      onChanged: widget.onChanged,
                      onSubmitted: widget.onSubmitted,
                      inputFormatters: widget.inputFormatters,
                      autofillHints: widget.autofillHints,
                      minLines: 1,
                      maxLines: widget.obscure ? 1 : widget.maxLines,
                      style: style,
                      decoration: InputDecoration.collapsed(
                        hintText: widget.hint,
                        hintStyle: style.copyWith(color: c.inkMuted),
                      ),
                    ),
                  ),
                  if (widget.unit != null) ...<Widget>[
                    const SizedBox(width: space2),
                    Text(
                      widget.unit!,
                      style: zx.text.rowDetail.copyWith(color: c.inkMuted),
                    ),
                  ],
                  ...widget.trailing,
                ],
              ),
            ),
          ),
        ),
        if (widget.error != null)
          Padding(
            padding: const EdgeInsets.only(top: 6),
            child: Semantics(
              liveRegion: true,
              child: Row(
                crossAxisAlignment: CrossAxisAlignment.start,
                children: <Widget>[
                  Padding(
                    padding: const EdgeInsets.only(top: 1, right: 6),
                    child: ScannerIcon(ZxIcons.warn, size: 16, color: c.danger),
                  ),
                  Expanded(
                    child: Text(
                      widget.error!,
                      style: zx.text.rowDetail.copyWith(color: c.danger),
                    ),
                  ),
                ],
              ),
            ),
          )
        else if (widget.warning != null)
          Padding(
            padding: const EdgeInsets.only(top: 6),
            child: Semantics(
              liveRegion: true,
              child: Row(
                crossAxisAlignment: CrossAxisAlignment.start,
                children: <Widget>[
                  Padding(
                    padding: const EdgeInsets.only(top: 1, right: 6),
                    child: ScannerIcon(
                      ZxIcons.warn,
                      size: 16,
                      color: c.signalInk,
                    ),
                  ),
                  Expanded(
                    child: Text(
                      widget.warning!,
                      style: zx.text.rowDetail.copyWith(color: c.signalInk),
                    ),
                  ),
                ],
              ),
            ),
          )
        else if (widget.help != null)
          Padding(
            padding: const EdgeInsets.only(top: 6),
            child: Text(
              widget.help!,
              style: zx.text.rowDetail.copyWith(color: c.inkMuted),
            ),
          ),
      ],
    );
  }
}

/// The search field of History and the kind lists: an icon, the query and
/// a clear button.
class ZxSearchField extends StatefulWidget {
  const ZxSearchField({
    required this.hint,
    required this.clearLabel,
    this.controller,
    this.onChanged,
    this.focusNode,
    this.trailing,
    super.key,
  });

  final String hint;

  /// The clear button's label.
  final String clearLabel;
  final TextEditingController? controller;
  final ValueChanged<String>? onChanged;

  /// The field's focus node, to focus it from a shortcut; one is made when
  /// `null`.
  final FocusNode? focusNode;

  /// Shown at the end while the field is empty, such as its shortcut.
  final Widget? trailing;

  @override
  State<ZxSearchField> createState() => _ZxSearchFieldState();
}

class _ZxSearchFieldState extends State<ZxSearchField> {
  FocusNode? _ownFocus;
  TextEditingController? _own;

  FocusNode get _focus => widget.focusNode ?? (_ownFocus ??= FocusNode());

  TextEditingController get _controller =>
      widget.controller ?? (_own ??= TextEditingController());

  @override
  void initState() {
    super.initState();
    _focus.addListener(_changed);
    _controller.addListener(_changed);
  }

  void _changed() => setState(() {});

  @override
  void dispose() {
    _controller.removeListener(_changed);
    _focus.removeListener(_changed);
    _own?.dispose();
    _ownFocus?.dispose();
    super.dispose();
  }

  void _clear() {
    _controller.clear();
    widget.onChanged?.call('');
  }

  @override
  Widget build(BuildContext context) {
    final ZxTheme zx = ZxTheme.of(context);
    final ZxColors c = zx.colors;
    final TextStyle style = zx.text.row.copyWith(
      color: c.ink,
      fontWeight: FontWeight.w500,
    );
    return CallbackShortcuts(
      bindings: <ShortcutActivator, VoidCallback>{
        const SingleActivator(LogicalKeyboardKey.escape): _clear,
      },
      // The whole box is the field: a node of its own (alone, the field's
      // semantics joined the page's), and a tap beside the text focuses it.
      child: Semantics(
        container: true,
        child: GestureDetector(
          behavior: HitTestBehavior.opaque,
          excludeFromSemantics: true,
          onTap: _focus.requestFocus,
          child: FieldBox(
            active: _focus.hasFocus,
            // Android's smallest target.
            height: 48,
            padding: const EdgeInsets.only(left: 12, right: 4),
            child: Row(
              children: <Widget>[
                ScannerIcon(ZxIcons.search, size: 20, color: c.inkMuted),
                const SizedBox(width: space2),
                Expanded(
                  child: TextField(
                    controller: _controller,
                    focusNode: _focus,
                    onChanged: widget.onChanged,
                    textInputAction: TextInputAction.search,
                    style: style,
                    decoration: InputDecoration.collapsed(
                      hintText: widget.hint,
                      hintStyle: style.copyWith(color: c.inkMuted),
                    ),
                  ),
                ),
                if (_controller.text.isEmpty && widget.trailing != null)
                  Padding(
                    padding: const EdgeInsets.only(right: space2),
                    child: widget.trailing,
                  ),
                if (_controller.text.isNotEmpty)
                  Tappable(
                    onTap: _clear,
                    tooltip: widget.clearLabel,
                    builder: (BuildContext context, TapState state) => SizedBox(
                      width: 36,
                      height: 36,
                      child: Center(
                        child: ScannerIcon(
                          ZxIcons.xcircle,
                          size: 20,
                          color: c.inkMuted,
                        ),
                      ),
                    ),
                  ),
              ],
            ),
          ),
        ),
      ),
    );
  }
}
