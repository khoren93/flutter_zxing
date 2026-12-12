import 'dart:ui' show Locale, PlatformDispatcher;

import 'package:flutter/services.dart';
import 'package:phone_numbers_parser/phone_numbers_parser.dart';

import 'country_names.dart';

/// The key of a phone field's country in a draft: `numberCountry` beside
/// `number`. Its value is an ISO 3166 code (`AM`), or empty for none: the
/// number is then written whole, with its `+`.
String phoneCountryKey(String id) => '${id}Country';

/// The country of [iso], or `null` for none and for a code phone numbers
/// do not know.
IsoCode? phoneCountry(String? iso) =>
    iso == null || iso.isEmpty ? null : IsoCode.values.asNameMap()[iso];

/// The country of the device's region (`en_AM` → Armenia), which a new
/// phone field starts with; `null` when it names none.
IsoCode? deviceCountry([PlatformDispatcher? dispatcher]) {
  final PlatformDispatcher d = dispatcher ?? PlatformDispatcher.instance;
  for (final Locale locale in <Locale>[d.locale, ...d.locales]) {
    if (phoneCountry(locale.countryCode?.toUpperCase()) case final IsoCode c) {
      return c;
    }
  }
  return null;
}

/// The flag of [country]: its two regional indicator letters.
String countryFlag(IsoCode country) => String.fromCharCodes(<int>[
  for (final int unit in country.name.codeUnits) 0x1F1E6 + unit - 0x41,
]);

/// The calling code of [country] with its plus: `+374`.
String callingCode(IsoCode country) =>
    '+${PhoneNumber(isoCode: country, nsn: '').countryCode}';

/// The name of [country] in the country list.
String countryName(IsoCode country) =>
    countryNames[country.name] ?? country.name;

/// Whether [text] is a whole number with its calling code: `+374…` or
/// `00374…`.
bool isInternational(String text) {
  final String t = text.trimLeft();
  return t.startsWith('+') || t.startsWith('00');
}

/// The digits of [text].
String digitsOf(String text) => text.replaceAll(RegExp(r'\D'), '');

/// [text] read as a number of [country] (or as a whole international
/// number); `null` when it is none.
PhoneNumber? parsePhone(String text, IsoCode? country) {
  final String t = text.trim();
  if (t.isEmpty || (country == null && !isInternational(t))) {
    return null;
  }
  try {
    return PhoneNumber.parse(t, destinationCountry: country);
  } on PhoneNumberException {
    return null;
  }
}

/// The digits [digits] of a number of [country] grouped as people write
/// it there, as far as they are typed: `91 234567`, `(202) 555-01`. A
/// number with the national prefix keeps it (`091 234567`). The digits are
/// never changed: when no grouping keeps them, they are shown as typed.
String formatPhoneDigits(String digits, IsoCode? country) {
  if (digits.isEmpty || country == null) {
    return digits;
  }
  try {
    final PhoneNumber p = PhoneNumber.parse(
      digits,
      destinationCountry: country,
    );
    final String formatted = p.nsn == digits
        ? p.format(format: PhoneNumberFormat.nsn)
        : p.format(format: PhoneNumberFormat.national);
    return digitsOf(formatted) == digits ? formatted : digits;
  } on Object {
    return digits;
  }
}

/// The number a code holds, E.164 when it can be read (`+37491234567`),
/// else [text] as typed, trimmed.
String phoneE164(String text, IsoCode? country) {
  final PhoneNumber? p = parsePhone(text, country);
  if (p == null || p.nsn.isEmpty) {
    return text.trim();
  }
  return p.international;
}

/// Whether [text] is a valid number of [country]; `null` when it is
/// empty.
bool? phoneValid(String text, IsoCode? country) {
  if (text.trim().isEmpty) {
    return null;
  }
  return parsePhone(text, country)?.isValid() ?? false;
}

/// The number as people read it, with its calling code: `+374 91 234567`;
/// [text] when it cannot be read.
String phoneDisplay(String text, IsoCode? country) {
  final PhoneNumber? p = parsePhone(text, country);
  if (p == null || p.nsn.isEmpty) {
    return text.trim();
  }
  return p.format();
}

/// A number written whole (`+374 91 234567`, `tel:` content) as a phone
/// field shows it: its country and its digits grouped. A number without
/// its calling code, or one that cannot be read, stays as it is with no
/// country.
(String text, String country) phoneFieldOf(String number) {
  final String t = number.trim();
  if (!isInternational(t)) {
    return (t, '');
  }
  final PhoneNumber? p = parsePhone(t, null);
  if (p == null || p.nsn.isEmpty) {
    return (t, '');
  }
  return (formatPhoneDigits(p.nsn, p.isoCode), p.isoCode.name);
}

/// Groups a phone number as it is typed for the country [country] gives
/// at the moment; the caret stays after the same digit. A number typed
/// with its `+` is left as it is, for the field to read its country.
class PhoneInputFormatter extends TextInputFormatter {
  PhoneInputFormatter(this.country);

  final IsoCode? Function() country;

  static final RegExp _allowed = RegExp(r'[^0-9+\-()./ ]');

  @override
  TextEditingValue formatEditUpdate(
    TextEditingValue oldValue,
    TextEditingValue newValue,
  ) {
    final IsoCode? c = country();
    if (c == null || isInternational(newValue.text)) {
      final String text = newValue.text.replaceAll(_allowed, '');
      if (text == newValue.text) {
        return newValue;
      }
      return TextEditingValue(
        text: text,
        selection: TextSelection.collapsed(offset: text.length),
      );
    }
    String text = newValue.text;
    int caret = newValue.selection.isValid
        ? newValue.selection.baseOffset.clamp(0, text.length)
        : text.length;
    // A separator deleted alone: the digit before it goes too, else the
    // grouping would put it back at once.
    if (newValue.selection.isCollapsed &&
        oldValue.text.length == text.length + 1 &&
        digitsOf(oldValue.text) == digitsOf(text) &&
        caret > 0) {
      int i = caret - 1;
      while (i >= 0 && !RegExp(r'\d').hasMatch(text[i])) {
        i--;
      }
      if (i >= 0) {
        text = text.substring(0, i) + text.substring(i + 1);
        caret = i;
      }
    }
    final int before = digitsOf(text.substring(0, caret)).length;
    final String formatted = formatPhoneDigits(digitsOf(text), c);
    int offset = formatted.length;
    if (before == 0) {
      offset = 0;
    } else {
      int seen = 0;
      for (int i = 0; i < formatted.length; i++) {
        if (RegExp(r'\d').hasMatch(formatted[i])) {
          seen++;
          if (seen == before) {
            offset = i + 1;
            break;
          }
        }
      }
    }
    return TextEditingValue(
      text: formatted,
      selection: TextSelection.collapsed(offset: offset),
    );
  }
}
