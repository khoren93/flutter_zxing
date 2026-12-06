import 'package:flutter_test/flutter_test.dart';
import 'package:material_ui/material_ui.dart';
import 'package:zxscanner/ui/tokens.dart';

double contrast(Color a, Color b) {
  final double la = a.computeLuminance();
  final double lb = b.computeLuminance();
  return (la > lb ? la + 0.05 : lb + 0.05) / (la > lb ? lb + 0.05 : la + 0.05);
}

void main() {
  final Map<String, (ZxColors, double)> themes = <String, (ZxColors, double)>{
    'light': (ZxColors.light, 4.5),
    'dark': (ZxColors.dark, 4.5),
    // Increase Contrast: 7:1 for text (D-09).
    'light, high contrast': (ZxColors.lightHighContrast, 7),
    'dark, high contrast': (ZxColors.darkHighContrast, 7),
  };

  themes.forEach((String name, (ZxColors, double) entry) {
    final (ZxColors c, double text) = entry;
    test('$name: text reads on pages and cards', () {
      for (final Color ground in <Color>[c.surface, c.raised]) {
        for (final (String what, Color ink) in <(String, Color)>[
          ('ink', c.ink),
          ('ink-muted', c.inkMuted),
          ('lock-ink', c.lockInk),
          ('signal-ink', c.signalInk),
          ('danger', c.danger),
          ('made-ink', c.madeInk),
        ]) {
          expect(
            contrast(ink, ground),
            greaterThanOrEqualTo(text),
            reason: what,
          );
        }
      }
      expect(
        contrast(c.onPrimaryFill, c.primaryFill),
        greaterThanOrEqualTo(text),
      );
    });

    test('$name: the focus ring stands out (3:1)', () {
      expect(contrast(c.focus, c.surface), greaterThanOrEqualTo(3));
      expect(contrast(c.focus, c.raised), greaterThanOrEqualTo(3));
    });
  });

  test('high contrast lines are visible controls edges (3:1)', () {
    for (final ZxColors c in <ZxColors>[
      ZxColors.lightHighContrast,
      ZxColors.darkHighContrast,
    ]) {
      expect(contrast(c.line, c.raised), greaterThanOrEqualTo(3));
    }
  });

  test('the canvas fonts are used only for Latin script', () {
    expect(usesLatinScript(const Locale('en')), isTrue);
    expect(usesLatinScript(const Locale('de')), isTrue);
    expect(usesLatinScript(const Locale('ru')), isFalse);
    expect(usesLatinScript(const Locale('hy')), isFalse);
    expect(usesLatinScript(const Locale('ja')), isFalse);
    expect(ZxTypography(latin: true).body.fontFamily, 'Instrument Sans');
    expect(ZxTypography(latin: false).body.fontFamily, isNull);
    expect(ZxTypography(latin: false).payload.fontFamily, monoFamily);
  });
}
