import 'dart:async';
import 'dart:ui' show SemanticsRole;

import 'package:flutter/services.dart';
import 'package:flutter_zxing/scanner.dart';
import 'package:material_ui/material_ui.dart';

import 'buttons.dart';
import 'fields.dart';
import 'icons.dart';
import 'slider.dart';
import 'tappable.dart';
import 'theme.dart';
import 'tokens.dart';

/// The words of the colour picker, in the app's language.
@immutable
final class ZxColorTexts {
  const ZxColorTexts({
    required this.custom,
    required this.title,
    required this.hue,
    required this.saturation,
    required this.brightness,
    required this.hex,
    required this.hexProblem,
    required this.recent,
    required this.before,
    required this.after,
    required this.cancel,
    required this.done,
    required this.colour,
  });

  /// The swatch that opens the picker: "Custom…".
  final String custom;

  /// The picker's title.
  final String title;
  final String hue;
  final String saturation;
  final String brightness;

  /// The label of the hex field.
  final String hex;

  /// Under a hex field that is not a colour.
  final String hexProblem;

  /// The label of the recent colours.
  final String recent;

  /// The colour before and the one picked, for screen readers.
  final String before;
  final String after;
  final String cancel;
  final String done;

  /// A swatch's name: "Colour 1F3A5F".
  final String Function(String hex) colour;
}

/// A colour as six hex digits, `1F3A5F`.
String colorDigits(Color c) =>
    (c.toARGB32() & 0xFFFFFF).toRadixString(16).padLeft(6, '0').toUpperCase();

/// The colour of `#1F3A5F`, `1f3a5f` or `#abc`, opaque; `null` when it is
/// not one.
Color? parseColorDigits(String text) {
  String t = text.trim();
  if (t.startsWith('#')) {
    t = t.substring(1);
  }
  if (t.length == 3) {
    t = t.split('').map((String d) => '$d$d').join();
  }
  if (t.length != 6 || !RegExp(r'^[0-9a-fA-F]{6}$').hasMatch(t)) {
    return null;
  }
  return Color(0xFF000000 | int.parse(t, radix: 16));
}

/// A choice before the palette, such as "Transparent" or "Same as the
/// code".
@immutable
final class ZxColorExtra {
  const ZxColorExtra({
    required this.label,
    required this.fill,
    required this.selected,
    required this.onTap,
    this.icon,
  });

  final String label;

  /// Drawn in the swatch; a transparent colour draws a cross.
  final Color fill;
  final bool selected;
  final VoidCallback onTap;

  /// Drawn over [fill], such as a link for a colour that follows another.
  final ScannerIconData? icon;
}

/// The app's colour choice: [extras], then a palette of swatches, then
/// "Custom…", which opens a picker of any colour (hue, saturation and
/// brightness, hex digits, the recent colours). A colour not in the
/// palette shows in the custom swatch.
///
/// A group of radio buttons for screen readers; every swatch is a button
/// for the keyboard.
class ZxColorPicker extends StatelessWidget {
  const ZxColorPicker({
    required this.value,
    required this.onChanged,
    required this.label,
    required this.texts,
    required this.palette,
    this.extras = const <ZxColorExtra>[],
    this.recent = const <Color>[],
    this.onRecent,
    super.key,
  });

  /// The colour chosen; with an extra selected, what the picker starts
  /// from.
  final Color value;
  final ValueChanged<Color> onChanged;

  /// What the colour is of, for screen readers.
  final String label;
  final ZxColorTexts texts;
  final List<Color> palette;
  final List<ZxColorExtra> extras;

  /// Colours picked lately, offered in the picker.
  final List<Color> recent;

  /// Called with a colour picked in the picker, to remember it.
  final ValueChanged<Color>? onRecent;

  Future<void> _custom(BuildContext context) async {
    final Color? picked = await showZxColorDialog(
      context,
      initial: value.a == 0 ? palette.first : value,
      texts: texts,
      recent: recent,
    );
    if (picked != null) {
      onRecent?.call(picked);
      onChanged(picked);
    }
  }

  @override
  Widget build(BuildContext context) {
    final bool extraChosen = extras.any((ZxColorExtra e) => e.selected);
    final bool custom = !extraChosen && !palette.contains(value);
    return Semantics(
      role: SemanticsRole.radioGroup,
      label: label,
      child: Wrap(
        spacing: space2,
        runSpacing: space2,
        children: <Widget>[
          for (final ZxColorExtra e in extras)
            ZxSwatch(
              fill: e.fill,
              label: e.label,
              selected: e.selected,
              icon: e.icon,
              onTap: e.onTap,
            ),
          for (final Color c in palette)
            ZxSwatch(
              fill: c,
              label: texts.colour(colorDigits(c)),
              selected: !extraChosen && c == value,
              onTap: () => onChanged(c),
            ),
          ZxSwatch(
            fill: custom ? value : const Color(0x00000000),
            rainbow: !custom,
            icon: custom ? ZxIcons.palette : ZxIcons.plus,
            label: custom
                ? '${texts.custom} ${texts.colour(colorDigits(value))}'
                : texts.custom,
            selected: custom,
            onTap: () => unawaited(_custom(context)),
          ),
        ],
      ),
    );
  }
}

/// A round colour to pick, 44 wide: a ring around the chosen one. A
/// transparent [fill] draws a cross; [second] makes it a gradient;
/// [rainbow] draws the hue wheel of a custom colour.
class ZxSwatch extends StatelessWidget {
  const ZxSwatch({
    required this.fill,
    required this.label,
    required this.selected,
    required this.onTap,
    this.second,
    this.icon,
    this.rainbow = false,
    super.key,
  });

  final Color fill;
  final Color? second;
  final String label;
  final bool selected;
  final VoidCallback onTap;
  final ScannerIconData? icon;
  final bool rainbow;

  @override
  Widget build(BuildContext context) {
    final ZxTheme zx = ZxTheme.of(context);
    final ZxColors c = zx.colors;
    final bool clear = fill.a == 0 && !rainbow;
    final Color ink = rainbow || clear
        ? c.ink
        : (fill.computeLuminance() > 0.45
              ? const Color(0xFF0E1218)
              : const Color(0xFFFFFFFF));
    return Tappable(
      onTap: onTap,
      selected: selected,
      semanticLabel: label,
      tooltip: label,
      excludeChildSemantics: true,
      builder: (BuildContext context, TapState state) => Container(
        width: 44,
        height: 44,
        padding: const EdgeInsets.all(3),
        decoration: BoxDecoration(
          shape: BoxShape.circle,
          border: Border.all(
            color: selected
                ? (zx.highContrast ? c.lockInk : zx.accent.fill)
                : const Color(0x00000000),
            width: 2.5,
          ),
        ),
        child: DecoratedBox(
          decoration: BoxDecoration(
            shape: BoxShape.circle,
            color: clear
                ? c.raised
                : (second == null && !rainbow ? fill : null),
            gradient: rainbow
                ? const SweepGradient(colors: _hues)
                : second == null
                ? null
                : LinearGradient(
                    begin: Alignment.topLeft,
                    end: Alignment.bottomRight,
                    colors: <Color>[fill, second!],
                  ),
            border: Border.all(color: c.line, width: zx.edgeWidth),
          ),
          child: clear && icon == null
              ? Center(
                  child: ScannerIcon(
                    ZxIcons.close,
                    size: 18,
                    color: c.inkMuted,
                  ),
                )
              : icon == null
              ? null
              : Center(
                  child: rainbow
                      ? Container(
                          width: 24,
                          height: 24,
                          decoration: BoxDecoration(
                            color: c.raised,
                            shape: BoxShape.circle,
                          ),
                          child: ScannerIcon(icon!, size: 16, color: ink),
                        )
                      : ScannerIcon(icon!, size: 18, color: ink),
                ),
        ),
      ),
    );
  }
}

/// The hues around the wheel.
const List<Color> _hues = <Color>[
  Color(0xFFFF0000),
  Color(0xFFFFFF00),
  Color(0xFF00FF00),
  Color(0xFF00FFFF),
  Color(0xFF0000FF),
  Color(0xFFFF00FF),
  Color(0xFFFF0000),
];

/// A button with a swatch and a label that opens the colour picker: one
/// colour of a gradient.
class ZxColorButton extends StatelessWidget {
  const ZxColorButton({
    required this.value,
    required this.label,
    required this.onChanged,
    required this.texts,
    this.recent = const <Color>[],
    this.onRecent,
    super.key,
  });

  final Color value;
  final String label;
  final ValueChanged<Color> onChanged;
  final ZxColorTexts texts;
  final List<Color> recent;
  final ValueChanged<Color>? onRecent;

  @override
  Widget build(BuildContext context) {
    final ZxTheme zx = ZxTheme.of(context);
    final ZxColors c = zx.colors;
    return Tappable(
      onTap: () async {
        final Color? picked = await showZxColorDialog(
          context,
          initial: value,
          texts: texts,
          recent: recent,
        );
        if (picked != null) {
          onRecent?.call(picked);
          onChanged(picked);
        }
      },
      semanticLabel: label,
      semanticValue: texts.colour(colorDigits(value)),
      excludeChildSemantics: true,
      focusRadius: BorderRadius.circular(radiusMd),
      builder: (BuildContext context, TapState state) => PressFade(
        state: state,
        child: Container(
          constraints: const BoxConstraints(minHeight: 44),
          padding: const EdgeInsets.fromLTRB(6, 6, space3, 6),
          decoration: BoxDecoration(
            color: c.raised,
            borderRadius: BorderRadius.circular(radiusMd),
            border: Border.all(color: c.line, width: zx.edgeWidth),
          ),
          child: Row(
            mainAxisSize: MainAxisSize.min,
            children: <Widget>[
              Container(
                width: 28,
                height: 28,
                decoration: BoxDecoration(
                  color: value,
                  shape: BoxShape.circle,
                  border: Border.all(color: c.line, width: zx.edgeWidth),
                ),
              ),
              const SizedBox(width: space2),
              Flexible(
                child: Column(
                  mainAxisSize: MainAxisSize.min,
                  crossAxisAlignment: CrossAxisAlignment.start,
                  children: <Widget>[
                    Text(
                      label,
                      maxLines: 1,
                      overflow: TextOverflow.ellipsis,
                      style: zx.text.label.copyWith(
                        letterSpacing: 0,
                        color: c.inkMuted,
                      ),
                    ),
                    Text(
                      '#${colorDigits(value)}',
                      style: zx.text.mono.copyWith(
                        fontSize: 13,
                        letterSpacing: 0,
                        color: c.ink,
                      ),
                    ),
                  ],
                ),
              ),
            ],
          ),
        ),
      ),
    );
  }
}

/// Opens the picker of any colour, starting at [initial]; returns the
/// colour picked, or `null` when cancelled. A dialog over the app, so no
/// sheet or card clips it.
Future<Color?> showZxColorDialog(
  BuildContext context, {
  required Color initial,
  required ZxColorTexts texts,
  List<Color> recent = const <Color>[],
}) => showDialog<Color>(
  context: context,
  builder: (BuildContext context) =>
      ZxColorDialog(initial: initial, texts: texts, recent: recent),
);

/// The picker of any colour: a saturation and brightness square, sliders
/// of hue, saturation and brightness, hex digits and the recent colours.
class ZxColorDialog extends StatefulWidget {
  const ZxColorDialog({
    required this.initial,
    required this.texts,
    this.recent = const <Color>[],
    super.key,
  });

  final Color initial;
  final ZxColorTexts texts;
  final List<Color> recent;

  @override
  State<ZxColorDialog> createState() => _ZxColorDialogState();
}

class _ZxColorDialogState extends State<ZxColorDialog> {
  late HSVColor _hsv = HSVColor.fromColor(widget.initial.withAlpha(0xFF));
  late final TextEditingController _hex = TextEditingController(
    text: colorDigits(widget.initial),
  );
  final FocusNode _hexFocus = FocusNode();
  bool _hexBad = false;

  Color get _color => _hsv.toColor();

  @override
  void dispose() {
    _hex.dispose();
    _hexFocus.dispose();
    super.dispose();
  }

  void _set(HSVColor hsv) {
    setState(() {
      _hsv = hsv;
      _hexBad = false;
      final String digits = colorDigits(hsv.toColor());
      if (_hex.text.toUpperCase() != digits) {
        _hex.text = digits;
      }
    });
  }

  void _typed(String text) {
    final Color? c = parseColorDigits(text);
    setState(() {
      _hexBad = c == null;
      if (c != null) {
        // Keep the hue of a grey: its own is 0.
        final HSVColor next = HSVColor.fromColor(c);
        _hsv = next.saturation == 0 || next.value == 0
            ? next.withHue(_hsv.hue)
            : next;
      }
    });
  }

  void _done() {
    if (_hexBad) {
      return;
    }
    Navigator.of(context).pop(_color);
  }

  @override
  Widget build(BuildContext context) {
    final ZxTheme zx = ZxTheme.of(context);
    final ZxColors c = zx.colors;
    final ZxColorTexts t = widget.texts;
    final Color color = _color;
    final HSVColor full = _hsv.withSaturation(1).withValue(1);
    String percent(double v) => '${(v * 100).round()} %';
    return Dialog(
      backgroundColor: c.raised,
      insetPadding: const EdgeInsets.all(space4),
      shape: RoundedRectangleBorder(
        borderRadius: BorderRadius.circular(radiusLg),
      ),
      child: ConstrainedBox(
        constraints: const BoxConstraints(maxWidth: 400),
        child: SingleChildScrollView(
          padding: const EdgeInsets.all(space5),
          child: Column(
            mainAxisSize: MainAxisSize.min,
            crossAxisAlignment: CrossAxisAlignment.stretch,
            children: <Widget>[
              Row(
                children: <Widget>[
                  Expanded(
                    child: Semantics(
                      container: true,
                      header: true,
                      child: Text(
                        t.title,
                        style: zx.text.heading.copyWith(color: c.ink),
                      ),
                    ),
                  ),
                  // Before and after, side by side.
                  Semantics(
                    label:
                        '${t.before} ${t.colour(colorDigits(widget.initial))}, '
                        '${t.after} ${t.colour(colorDigits(color))}',
                    child: Container(
                      width: 72,
                      height: 32,
                      clipBehavior: Clip.antiAlias,
                      decoration: BoxDecoration(
                        borderRadius: BorderRadius.circular(radiusSm),
                        border: Border.all(color: c.line, width: zx.edgeWidth),
                      ),
                      child: Row(
                        children: <Widget>[
                          Expanded(child: ColoredBox(color: widget.initial)),
                          Expanded(
                            child: ColoredBox(
                              key: const ValueKey<String>('zx-color-after'),
                              color: color,
                            ),
                          ),
                        ],
                      ),
                    ),
                  ),
                ],
              ),
              const SizedBox(height: space4),
              _SvSquare(hsv: _hsv, onChanged: _set),
              const SizedBox(height: space3),
              _Labelled(
                label: t.hue,
                value: '${_hsv.hue.round()}°',
                child: ZxSlider(
                  key: const ValueKey<String>('zx-color-hue'),
                  value: _hsv.hue,
                  min: 0,
                  max: 360,
                  step: 1,
                  track: _hues,
                  thumbColor: full.toColor(),
                  semanticLabel: t.hue,
                  valueLabel: (double v) => '${v.round()}°',
                  onChanged: (double v) => _set(_hsv.withHue(v % 360)),
                ),
              ),
              _Labelled(
                label: t.saturation,
                value: percent(_hsv.saturation),
                child: ZxSlider(
                  key: const ValueKey<String>('zx-color-saturation'),
                  value: _hsv.saturation,
                  min: 0,
                  max: 1,
                  step: 0.01,
                  track: <Color>[
                    _hsv.withSaturation(0).toColor(),
                    _hsv.withSaturation(1).toColor(),
                  ],
                  thumbColor: color,
                  semanticLabel: t.saturation,
                  valueLabel: percent,
                  onChanged: (double v) => _set(_hsv.withSaturation(v)),
                ),
              ),
              _Labelled(
                label: t.brightness,
                value: percent(_hsv.value),
                child: ZxSlider(
                  key: const ValueKey<String>('zx-color-brightness'),
                  value: _hsv.value,
                  min: 0,
                  max: 1,
                  step: 0.01,
                  track: <Color>[
                    const Color(0xFF000000),
                    _hsv.withValue(1).toColor(),
                  ],
                  thumbColor: color,
                  semanticLabel: t.brightness,
                  valueLabel: percent,
                  onChanged: (double v) => _set(_hsv.withValue(v)),
                ),
              ),
              const SizedBox(height: space3),
              ZxTextField(
                key: const ValueKey<String>('zx-color-hex'),
                label: t.hex,
                controller: _hex,
                focusNode: _hexFocus,
                mono: true,
                hint: '1F3A5F',
                textInputAction: TextInputAction.done,
                error: _hexBad ? t.hexProblem : null,
                onChanged: _typed,
                onSubmitted: (String _) => _done(),
              ),
              if (widget.recent.isNotEmpty) ...<Widget>[
                const SizedBox(height: space4),
                Text(
                  t.recent,
                  style: zx.text.label.copyWith(color: c.inkMuted),
                ),
                const SizedBox(height: space2),
                Semantics(
                  role: SemanticsRole.radioGroup,
                  label: t.recent,
                  child: Wrap(
                    spacing: space2,
                    runSpacing: space2,
                    children: <Widget>[
                      for (final Color r in widget.recent)
                        ZxSwatch(
                          fill: r,
                          label: t.colour(colorDigits(r)),
                          selected: r.toARGB32() == color.toARGB32(),
                          onTap: () => _set(HSVColor.fromColor(r)),
                        ),
                    ],
                  ),
                ),
              ],
              const SizedBox(height: space5),
              Wrap(
                alignment: WrapAlignment.end,
                spacing: space2,
                runSpacing: space2,
                children: <Widget>[
                  ZxButton(
                    label: t.cancel,
                    onPressed: () => Navigator.of(context).pop(),
                  ),
                  ZxButton(
                    key: const ValueKey<String>('zx-color-done'),
                    label: t.done,
                    kind: ZxButtonKind.primary,
                    onPressed: _hexBad ? null : _done,
                  ),
                ],
              ),
            ],
          ),
        ),
      ),
    );
  }
}

/// A slider's label and value over it.
class _Labelled extends StatelessWidget {
  const _Labelled({
    required this.label,
    required this.value,
    required this.child,
  });

  final String label;
  final String value;
  final Widget child;

  @override
  Widget build(BuildContext context) {
    final ZxTheme zx = ZxTheme.of(context);
    final TextStyle style = zx.text.label.copyWith(
      letterSpacing: 0,
      color: zx.colors.inkMuted,
    );
    return Column(
      crossAxisAlignment: CrossAxisAlignment.stretch,
      children: <Widget>[
        ExcludeSemantics(
          child: Row(
            children: <Widget>[
              Expanded(child: Text(label, style: style)),
              Text(value, style: style),
            ],
          ),
        ),
        child,
      ],
    );
  }
}

/// Saturation across, brightness up: dragged or moved with the arrows.
/// Screen readers use the sliders under it instead.
class _SvSquare extends StatefulWidget {
  const _SvSquare({required this.hsv, required this.onChanged});

  final HSVColor hsv;
  final ValueChanged<HSVColor> onChanged;

  @override
  State<_SvSquare> createState() => _SvSquareState();
}

class _SvSquareState extends State<_SvSquare> {
  bool _focused = false;

  void _at(Offset p, Size size) {
    final double s = (p.dx / size.width).clamp(0, 1);
    final double v = 1 - (p.dy / size.height).clamp(0, 1);
    widget.onChanged(widget.hsv.withSaturation(s).withValue(v));
  }

  KeyEventResult _key(FocusNode node, KeyEvent event) {
    if (event is! KeyDownEvent && event is! KeyRepeatEvent) {
      return KeyEventResult.ignored;
    }
    final HSVColor h = widget.hsv;
    const double step = 0.02;
    final HSVColor? next = switch (event.logicalKey) {
      LogicalKeyboardKey.arrowLeft => h.withSaturation(
        (h.saturation - step).clamp(0, 1),
      ),
      LogicalKeyboardKey.arrowRight => h.withSaturation(
        (h.saturation + step).clamp(0, 1),
      ),
      LogicalKeyboardKey.arrowUp => h.withValue((h.value + step).clamp(0, 1)),
      LogicalKeyboardKey.arrowDown => h.withValue((h.value - step).clamp(0, 1)),
      _ => null,
    };
    if (next == null) {
      return KeyEventResult.ignored;
    }
    widget.onChanged(next);
    return KeyEventResult.handled;
  }

  @override
  Widget build(BuildContext context) {
    final ZxTheme zx = ZxTheme.of(context);
    return ExcludeSemantics(
      child: Focus(
        onKeyEvent: _key,
        onFocusChange: (bool on) => setState(() => _focused = on),
        child: LayoutBuilder(
          builder: (BuildContext context, BoxConstraints box) {
            final Size size = Size(box.maxWidth, 150);
            return GestureDetector(
              onTapDown: (TapDownDetails d) => _at(d.localPosition, size),
              onPanStart: (DragStartDetails d) => _at(d.localPosition, size),
              onPanUpdate: (DragUpdateDetails d) => _at(d.localPosition, size),
              child: CustomPaint(
                size: size,
                painter: _SvPainter(
                  hsv: widget.hsv,
                  line: zx.colors.line,
                  focus: _focused ? zx.colors.focus : null,
                  focusWidth: zx.focusWidth,
                ),
              ),
            );
          },
        ),
      ),
    );
  }
}

class _SvPainter extends CustomPainter {
  const _SvPainter({
    required this.hsv,
    required this.line,
    required this.focus,
    required this.focusWidth,
  });

  final HSVColor hsv;
  final Color line;
  final Color? focus;
  final double focusWidth;

  @override
  void paint(Canvas canvas, Size size) {
    final Rect box = Offset.zero & size;
    final RRect r = RRect.fromRectAndRadius(
      box,
      const Radius.circular(radiusMd),
    );
    canvas
      ..save()
      ..clipRRect(r)
      ..drawRect(
        box,
        Paint()
          ..shader = LinearGradient(
            colors: <Color>[
              const Color(0xFFFFFFFF),
              hsv.withSaturation(1).withValue(1).toColor(),
            ],
          ).createShader(box),
      )
      ..drawRect(
        box,
        Paint()
          ..shader = const LinearGradient(
            begin: Alignment.topCenter,
            end: Alignment.bottomCenter,
            colors: <Color>[Color(0x00000000), Color(0xFF000000)],
          ).createShader(box),
      )
      ..restore()
      ..drawRRect(
        r,
        Paint()
          ..style = PaintingStyle.stroke
          ..color = line,
      );
    final Offset at = Offset(
      hsv.saturation * size.width,
      (1 - hsv.value) * size.height,
    );
    canvas
      ..drawCircle(
        at,
        9,
        Paint()
          ..style = PaintingStyle.stroke
          ..strokeWidth = 3
          ..color = const Color(0xFFFFFFFF),
      )
      ..drawCircle(
        at,
        10.5,
        Paint()
          ..style = PaintingStyle.stroke
          ..color = const Color(0x66000000),
      );
    if (focus case final Color ring) {
      canvas.drawRRect(
        r.inflate(focusRingGap + focusWidth / 2),
        Paint()
          ..style = PaintingStyle.stroke
          ..strokeWidth = focusWidth
          ..color = ring,
      );
    }
  }

  @override
  bool shouldRepaint(_SvPainter old) =>
      old.hsv != hsv || old.line != line || old.focus != focus;
}
