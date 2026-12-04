// The look of the example: a dark instrument, zx_camera in cyan, the camera
// plugin in amber.
import 'package:material_ui/material_ui.dart';

/// Colors.
abstract final class Look {
  static const ground = Color(0xFF0B0D10);
  static const card = Color(0xFF14181D);
  static const raised = Color(0xFF1A1F25);
  static const track = Color(0xFF2A3038);
  static const text = Color(0xFFE8EAED);
  static const soft = Color(0xFFC9CED4);
  static const muted = Color(0xFF9AA3AD);
  static const faint = Color(0xFF4A525B);
  static const zx = Color(0xFF5CE1E6);
  static const plugin = Color(0xFFFFB547);
  static const worse = Color(0xFFFF7A6B);
  static const line = Color(0x14FFFFFF);
  static const edge = Color(0x24FFFFFF);
  static const glass = Color(0xCC0B0D10);

  /// Numbers: the system's monospaced font.
  static const mono = 'Menlo';

  /// Where [mono] is not.
  static const monoFallback = ['monospace', 'Roboto Mono', 'Courier'];

  /// The app's theme.
  static ThemeData theme() {
    final scheme = ColorScheme.fromSeed(
      seedColor: zx,
      brightness: Brightness.dark,
      surface: ground,
      primary: zx,
      onPrimary: ground,
      onSurface: text,
      onSurfaceVariant: muted,
      surfaceContainerHigh: card,
      surfaceContainerHighest: raised,
      outlineVariant: edge,
    );
    return ThemeData(
      colorScheme: scheme,
      scaffoldBackgroundColor: ground,
      canvasColor: ground,
      textTheme: Typography.whiteMountainView.apply(
        bodyColor: text,
        displayColor: text,
      ),
      switchTheme: SwitchThemeData(
        thumbColor: WidgetStateProperty.resolveWith(
          (states) => states.contains(WidgetState.selected) ? ground : muted,
        ),
        trackColor: WidgetStateProperty.resolveWith(
          (states) => states.contains(WidgetState.selected) ? zx : track,
        ),
        trackOutlineColor: const WidgetStatePropertyAll(Colors.transparent),
      ),
    );
  }
}

/// Text styles.
abstract final class Txt {
  static const title = TextStyle(
    fontSize: 20,
    fontWeight: FontWeight.w600,
    color: Look.text,
  );
  static const body = TextStyle(fontSize: 14, color: Look.text);
  static const note = TextStyle(fontSize: 12, color: Look.muted, height: 1.4);
  static const small = TextStyle(fontSize: 11, color: Look.muted);
  static TextStyle number(
    double size, {
    Color color = Look.text,
    FontWeight weight = FontWeight.w600,
  }) => TextStyle(
    fontFamily: Look.mono,
    fontFamilyFallback: Look.monoFallback,
    fontSize: size,
    fontWeight: weight,
    color: color,
    fontFeatures: const [FontFeature.tabularFigures()],
  );
}

/// A dark panel over the camera picture. Not blurred: a blur over live video
/// costs the GPU and CPU of the phone, and the comparison measures both.
class Glass extends StatelessWidget {
  /// Creates a panel.
  const Glass({
    super.key,
    required this.child,
    this.radius = 14,
    this.padding = EdgeInsets.zero,
    this.border,
  });

  /// What it holds.
  final Widget child;

  /// Its corners.
  final double radius;

  /// Around [child].
  final EdgeInsets padding;

  /// Its border, if any.
  final Color? border;

  @override
  Widget build(BuildContext context) => DecoratedBox(
    decoration: BoxDecoration(
      color: Look.glass,
      borderRadius: BorderRadius.circular(radius),
      border: Border.all(color: border ?? Look.line),
    ),
    child: Padding(padding: padding, child: child),
  );
}

/// A card on the ground.
class Panel extends StatelessWidget {
  /// Creates a card.
  const Panel({
    super.key,
    required this.child,
    this.padding = const EdgeInsets.all(14),
    this.border = Look.line,
  });

  /// What it holds.
  final Widget child;

  /// Around [child].
  final EdgeInsets padding;

  /// Its border.
  final Color border;

  @override
  Widget build(BuildContext context) => DecoratedBox(
    decoration: BoxDecoration(
      color: Look.card,
      borderRadius: BorderRadius.circular(16),
      border: Border.all(color: border),
    ),
    child: Padding(padding: padding, child: child),
  );
}

/// Buttons in a row, one of them chosen: a segmented control.
class Segments<T> extends StatelessWidget {
  /// Creates the control.
  const Segments({
    super.key,
    required this.label,
    required this.values,
    required this.selected,
    required this.onChanged,
    required this.text,
    this.color,
    this.height = 40,
    this.mono = true,
  });

  /// What is chosen, for screen readers.
  final String label;

  /// The choices.
  final List<T> values;

  /// The chosen one.
  final T selected;

  /// Called with the new choice.
  final ValueChanged<T>? onChanged;

  /// The text of a choice.
  final String Function(T value) text;

  /// The color of a chosen one; the accent if null.
  final Color Function(T value)? color;

  /// Its height.
  final double height;

  /// Whether the text is in the font of numbers.
  final bool mono;

  @override
  Widget build(BuildContext context) => Semantics(
    label: label,
    container: true,
    child: Container(
      padding: const EdgeInsets.all(4),
      decoration: BoxDecoration(
        color: Look.card,
        borderRadius: BorderRadius.circular(14),
      ),
      child: Row(
        children: [
          for (final value in values)
            Expanded(
              child: Padding(
                padding: const EdgeInsets.symmetric(horizontal: 2),
                child: _Segment(
                  text: text(value),
                  selected: value == selected,
                  color: color?.call(value) ?? Look.zx,
                  height: height,
                  mono: mono,
                  onTap: onChanged == null ? null : () => onChanged!(value),
                ),
              ),
            ),
        ],
      ),
    ),
  );
}

class _Segment extends StatelessWidget {
  const _Segment({
    required this.text,
    required this.selected,
    required this.color,
    required this.height,
    required this.mono,
    required this.onTap,
  });

  final String text;
  final bool selected;
  final Color color;
  final double height;
  final bool mono;
  final VoidCallback? onTap;

  @override
  Widget build(BuildContext context) => Semantics(
    inMutuallyExclusiveGroup: true,
    checked: selected,
    button: true,
    child: Material(
      color: selected ? color : Colors.transparent,
      borderRadius: BorderRadius.circular(10),
      child: InkWell(
        borderRadius: BorderRadius.circular(10),
        onTap: onTap,
        child: SizedBox(
          height: height,
          child: Center(
            child: Text(
              text,
              maxLines: 1,
              overflow: TextOverflow.ellipsis,
              style: TextStyle(
                fontFamily: mono ? Look.mono : null,
                fontFamilyFallback: mono ? Look.monoFallback : null,
                fontSize: height > 42 ? 15 : 13,
                fontWeight: selected ? FontWeight.w700 : FontWeight.w500,
                color: selected ? Look.ground : Look.soft,
              ),
            ),
          ),
        ),
      ),
    ),
  );
}

/// A row of a table: a name and its value.
class InfoRow extends StatelessWidget {
  /// Creates the row.
  const InfoRow(this.name, this.value, {super.key, this.last = false});

  /// What the value is.
  final String name;

  /// The value.
  final String value;

  /// Whether it is the last row: no line under it.
  final bool last;

  @override
  Widget build(BuildContext context) => Container(
    padding: const EdgeInsets.symmetric(horizontal: 12, vertical: 11),
    decoration: BoxDecoration(
      border: last ? null : const Border(bottom: BorderSide(color: Look.line)),
    ),
    child: Row(
      children: [
        Text(name, style: const TextStyle(fontSize: 13, color: Look.muted)),
        const SizedBox(width: 12),
        Expanded(
          child: Text(
            value,
            textAlign: TextAlign.right,
            style: Txt.number(12, weight: FontWeight.w400),
          ),
        ),
      ],
    ),
  );
}
