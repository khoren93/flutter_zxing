import 'package:flutter/services.dart';
import 'package:material_ui/material_ui.dart';
import 'package:phone_numbers_parser/metadata.dart'
    show metadataExamplesByIsoCode;
import 'package:phone_numbers_parser/phone_numbers_parser.dart';

import '../../app/l10n.dart';
import '../../ui/dropdown.dart';
import '../../ui/fields.dart';
import '../../ui/theme.dart';
import 'phone_input.dart';

/// The countries of the list, by name.
final List<IsoCode> _countries = IsoCode.values.toList()
  ..sort((IsoCode a, IsoCode b) => countryName(a).compareTo(countryName(b)));

/// A phone number: its country (flag and calling code) before it, the
/// digits grouped as that country writes them while they are typed. A
/// number pasted or typed whole, `+374 91 234567`, picks its country. A
/// number that does not look right for the country is pointed out under
/// the field once it is left, and the code is still made.
class PhoneField extends StatefulWidget {
  const PhoneField({
    required this.label,
    required this.controller,
    required this.country,
    required this.onChanged,
    this.error,
    this.textInputAction,
    super.key,
  });

  final String label;
  final TextEditingController controller;

  /// The country the number is of; `null` for none: typed whole.
  final IsoCode? country;

  /// The text of the field and its country, on every change of either.
  final void Function(String text, IsoCode? country) onChanged;

  final String? error;
  final TextInputAction? textInputAction;

  @override
  State<PhoneField> createState() => _PhoneFieldState();
}

class _PhoneFieldState extends State<PhoneField> {
  final FocusNode _focus = FocusNode(debugLabel: 'PhoneField');
  late final PhoneInputFormatter _formatter = PhoneInputFormatter(
    () => widget.country,
  );
  late String _last = widget.controller.text;

  @override
  void initState() {
    super.initState();
    _focus.addListener(_focused);
  }

  @override
  void dispose() {
    _focus.removeListener(_focused);
    _focus.dispose();
    super.dispose();
  }

  void _focused() => setState(() {});

  void _put(String text) {
    widget.controller.value = TextEditingValue(
      text: text,
      selection: TextSelection.collapsed(offset: text.length),
    );
    _last = text;
  }

  void _typed(String text) {
    final bool pasted = text.length - _last.length > 1;
    _last = text;
    // A whole number picks its country: at once when pasted, else once
    // it is complete (`+1` alone is many countries).
    if (isInternational(text)) {
      final PhoneNumber? p = parsePhone(text, null);
      if (p != null && p.nsn.isNotEmpty && (pasted || p.isValid())) {
        final String local = formatPhoneDigits(p.nsn, p.isoCode);
        _put(local);
        widget.onChanged(local, p.isoCode);
        return;
      }
    }
    widget.onChanged(text, widget.country);
  }

  void _picked(String iso) {
    final IsoCode? country = phoneCountry(iso);
    final String text = widget.controller.text;
    if (!isInternational(text)) {
      _put(formatPhoneDigits(digitsOf(text), country));
    }
    widget.onChanged(widget.controller.text, country);
  }

  @override
  Widget build(BuildContext context) {
    final AppLocalizations l = context.l10n;
    final ZxTheme zx = ZxTheme.of(context);
    final IsoCode? country = widget.country;
    final String text = widget.controller.text;
    String? warning;
    if (!_focus.hasFocus && phoneValid(text, country) == false) {
      warning = country == null && !isInternational(text)
          ? l.createPhoneCheckWhole
          : l.createPhoneCheck;
    }
    return ZxTextField(
      label: widget.label,
      controller: widget.controller,
      focusNode: _focus,
      hint: country == null
          ? '+374 91 234567'
          : formatPhoneDigits(_example(country), country),
      keyboardType: TextInputType.phone,
      autofillHints: const <String>[AutofillHints.telephoneNumber],
      inputFormatters: <TextInputFormatter>[_formatter],
      textInputAction: widget.textInputAction,
      error: widget.error,
      warning: warning,
      onChanged: _typed,
      leading: <Widget>[
        // At most half the field: the number keeps the rest.
        Flexible(
          child: ZxDropdown<String>(
            key: const ValueKey<String>('phone-country'),
            semanticLabel: l.createPhoneCountry,
            inline: true,
            menuWidth: 320,
            value: country?.name ?? '',
            search: ZxDropdownSearch(
              hint: l.createPhoneSearch,
              clearLabel: l.createClearSearch,
              noMatches: l.createPhoneNoMatches,
            ),
            items: <ZxDropdownItem<String>>[
              ZxDropdownItem<String>(
                '',
                l.createPhoneNoCountry,
                short: '+',
                detail: l.createPhoneNoCountryDetail,
              ),
              for (final IsoCode c in _countries)
                ZxDropdownItem<String>(
                  c.name,
                  '${countryFlag(c)}  ${countryName(c)}',
                  short: '${countryFlag(c)} ${callingCode(c)}',
                  detail: callingCode(c),
                  keywords: c.name,
                ),
            ],
            onChanged: _picked,
          ),
        ),
        Container(
          width: zx.edgeWidth,
          height: 24,
          margin: const EdgeInsetsDirectional.only(start: 2, end: 10),
          color: zx.colors.line,
        ),
      ],
    );
  }
}

/// An example number of [country], for the empty field: a mobile one.
String _example(IsoCode country) =>
    metadataExamplesByIsoCode[country]?.mobile ?? '';
