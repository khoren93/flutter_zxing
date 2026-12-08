import 'dart:convert';
import 'dart:io';

import 'package:flutter_test/flutter_test.dart';
import 'package:material_ui/material_ui.dart';
import 'package:zxscanner/app/l10n.dart';
import 'package:zxscanner/app/preferences.dart';

Map<String, Object?> _arb(String locale) =>
    jsonDecode(File('lib/l10n/app_$locale.arb').readAsStringSync())
        as Map<String, Object?>;

Set<String> _placeholders(String text) => <String>{
  for (final RegExpMatch m in RegExp(r'\{(\w+)[},]').allMatches(text)) m[1]!,
};

void main() {
  final Map<String, Object?> template = _arb('en');
  final Iterable<String> keys = template.keys.where(
    (String k) => !k.startsWith('@'),
  );

  test('every message of the template is described', () {
    for (final String key in keys) {
      final Object? meta = template['@$key'];
      expect(meta, isA<Map<String, Object?>>(), reason: key);
      expect(
        ((meta! as Map<String, Object?>)['description'] as String?) ?? '',
        isNotEmpty,
        reason: key,
      );
    }
  });

  for (final Locale locale in AppLocalizations.supportedLocales) {
    final String code = locale.languageCode;
    test('$code has every message, with the same placeholders', () {
      final Map<String, Object?> arb = _arb(code);
      expect(arb['@@locale'], code);
      for (final String key in keys) {
        final Object? text = arb[key];
        expect(text, isA<String>(), reason: '$code: $key is missing');
        expect((text! as String).trim(), isNotEmpty, reason: '$code: $key');
        expect(
          _placeholders(text as String),
          _placeholders(template[key]! as String),
          reason: '$code: $key',
        );
      }
      final Iterable<String> extra = arb.keys.where(
        (String k) => !k.startsWith('@') && !template.containsKey(k),
      );
      expect(extra, isEmpty, reason: '$code has messages the template lacks');
    });
  }

  test('the language menu offers exactly the translated languages', () {
    expect(
      <String>[
        for (final AppLanguage l in AppLanguage.values)
          if (l.locale != null) l.locale!.languageCode,
      ]..sort(),
      <String>[
        for (final Locale l in AppLocalizations.supportedLocales)
          l.languageCode,
      ]..sort(),
    );
  });
}
