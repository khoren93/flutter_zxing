import 'package:material_ui/material_ui.dart';

import '../../app/l10n.dart';
import '../../ui/tappable.dart';
import '../../ui/theme.dart';
import '../../ui/tokens.dart';
import 'create_widgets.dart';

/// The draft's value that keeps the picked mask: its number, or empty for
/// Auto.
const String maskValue = 'mask';

/// Whether module ([row], [col]) is turned over by QR mask [mask], 0 to 7,
/// as ISO/IEC 18004 defines them.
bool qrMaskFlips(int mask, int row, int col) => switch (mask) {
  0 => (row + col).isEven,
  1 => row.isEven,
  2 => col % 3 == 0,
  3 => (row + col) % 3 == 0,
  4 => (row ~/ 2 + col ~/ 3).isEven,
  5 => (row * col) % 2 + (row * col) % 3 == 0,
  6 => ((row * col) % 2 + (row * col) % 3).isEven,
  _ => ((row + col) % 2 + (row * col) % 3).isEven,
};

/// The mask of a QR code: Auto, which the maker picks, or one of the eight,
/// each drawn as its pattern. [chosen] is the one Auto came to, shown under
/// the row.
class MaskPicker extends StatelessWidget {
  const MaskPicker({
    required this.mask,
    required this.chosen,
    required this.onChanged,
    super.key,
  });

  /// `null` for Auto.
  final int? mask;
  final int? chosen;
  final ValueChanged<int?> onChanged;

  @override
  Widget build(BuildContext context) {
    final AppLocalizations l = context.l10n;
    final ZxTheme zx = ZxTheme.of(context);
    final int? auto = mask == null ? chosen : null;
    return CreateLabelled(
      label: l.createMask,
      child: Column(
        crossAxisAlignment: CrossAxisAlignment.stretch,
        children: <Widget>[
          SizedBox(
            height: 52 + MediaQuery.textScalerOf(context).scale(22),
            child: ListView(
              key: const ValueKey<String>('create-masks'),
              scrollDirection: Axis.horizontal,
              children: <Widget>[
                ChoiceTile(
                  key: const ValueKey<String>('create-mask-auto'),
                  name: l.createMaskAuto,
                  semanticLabel: l.createMaskAuto,
                  selected: mask == null,
                  onTap: () => onChanged(null),
                  child: const ChoiceLetter('A'),
                ),
                for (int m = 0; m < 8; m++)
                  ChoiceTile(
                    key: ValueKey<String>('create-mask-$m'),
                    name: '$m',
                    semanticLabel: l.createMaskNumber(m),
                    selected: mask == m,
                    white: true,
                    onTap: () => onChanged(m),
                    child: CustomPaint(
                      size: const Size.square(36),
                      painter: _MaskPainter(m),
                    ),
                  ),
              ],
            ),
          ),
          const SizedBox(height: space1),
          Padding(
            padding: const EdgeInsets.symmetric(horizontal: 4),
            child: Text(
              auto == null ? l.createMaskDetail : l.createMaskAutoChose(auto),
              style: zx.text.rowDetail.copyWith(color: zx.colors.inkMuted),
            ),
          ),
        ],
      ),
    );
  }
}

/// A choice of the Shape tab shown as a small rounded square over its
/// name: a mask's pattern, an error correction level, Auto.
class ChoiceTile extends StatelessWidget {
  const ChoiceTile({
    required this.name,
    required this.semanticLabel,
    required this.selected,
    required this.onTap,
    required this.child,
    this.white = false,
    super.key,
  });

  final String name;
  final String semanticLabel;
  final bool selected;

  /// `null` greys the choice out: it cannot be picked.
  final VoidCallback? onTap;

  /// What the square shows.
  final Widget child;

  /// A white square in both themes, for a pattern drawn in black.
  final bool white;

  @override
  Widget build(BuildContext context) {
    final ZxTheme zx = ZxTheme.of(context);
    final ZxColors c = zx.colors;
    final bool enabled = onTap != null;
    return Tappable(
      onTap: onTap,
      selected: selected,
      semanticLabel: semanticLabel,
      excludeChildSemantics: true,
      focusRadius: BorderRadius.circular(radiusMd),
      builder: (BuildContext context, TapState state) => PressFade(
        state: state,
        child: Opacity(
          opacity: enabled ? 1 : 0.4,
          child: SizedBox(
            width: 60,
            child: Column(
              children: <Widget>[
                Container(
                  width: 48,
                  height: 48,
                  // Room inside, so the corners do not cut a pattern.
                  padding: const EdgeInsets.all(6),
                  alignment: Alignment.center,
                  decoration: ShapeDecoration(
                    color: white ? const Color(0xFFFFFFFF) : c.raised,
                    shape: RoundedRectangleBorder(
                      borderRadius: BorderRadius.circular(radiusMd),
                      side: selected
                          ? BorderSide(
                              color: zx.highContrast
                                  ? c.lockInk
                                  : zx.accent.fill,
                              width: 2.5,
                            )
                          : BorderSide(color: c.line, width: zx.edgeWidth),
                    ),
                  ),
                  child: child,
                ),
                const SizedBox(height: 6),
                Text(
                  name,
                  maxLines: 1,
                  overflow: TextOverflow.ellipsis,
                  style: zx.text.rowDetail.copyWith(
                    color: selected ? c.ink : c.inkMuted,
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

/// A letter or a short value in a [ChoiceTile].
class ChoiceLetter extends StatelessWidget {
  const ChoiceLetter(this.text, {super.key});

  final String text;

  @override
  Widget build(BuildContext context) {
    final ZxTheme zx = ZxTheme.of(context);
    return FittedBox(
      child: Text(text, style: zx.text.label.copyWith(color: zx.colors.ink)),
    );
  }
}

/// The pattern of a mask on a grid of 8 × 8 modules, dark where it turns a
/// module over.
class _MaskPainter extends CustomPainter {
  const _MaskPainter(this.mask);

  final int mask;

  static const int _side = 8;

  @override
  void paint(Canvas canvas, Size size) {
    final double cell = size.width / _side;
    final Paint ink = Paint()..color = const Color(0xFF14171C);
    for (int row = 0; row < _side; row++) {
      for (int col = 0; col < _side; col++) {
        if (qrMaskFlips(mask, row, col)) {
          canvas.drawRect(
            Rect.fromLTWH(col * cell, row * cell, cell, cell),
            ink,
          );
        }
      }
    }
  }

  @override
  bool shouldRepaint(_MaskPainter old) => old.mask != mask;
}
