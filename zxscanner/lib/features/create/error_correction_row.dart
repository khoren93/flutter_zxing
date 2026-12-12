import 'package:flutter_zxing/rendering.dart';
import 'package:material_ui/material_ui.dart';

import '../../app/l10n.dart';
import '../../ui/dropdown.dart';
import '../../ui/surfaces.dart';
import 'code_design.dart';

/// The name of [level] in [format], as its menu shows it: L–H for QR codes
/// (Micro QR has no H and rMQR no L: the writer takes the nearest), the
/// share of the symbol for Aztec, the security level for PDF417.
String eccLabel(BarcodeFormat format, ErrorCorrection level) =>
    switch (format) {
      BarcodeFormat.microQrCode => const <String>['L', 'M', 'Q', 'Q'],
      BarcodeFormat.rmqrCode => const <String>['M', 'M', 'H', 'H'],
      BarcodeFormat.aztec ||
      BarcodeFormat.aztecCode => const <String>['10 %', '23 %', '36 %', '50 %'],
      BarcodeFormat.pdf417 ||
      BarcodeFormat.compactPdf417 => const <String>['2', '3', '4', '5'],
      _ => const <String>['L', 'M', 'Q', 'H'],
    }[level.index];

/// How much of a QR code [level] restores, in percent.
int qrRestores(ErrorCorrection level) =>
    const <int>[7, 15, 25, 30][level.index];

/// The error correction of a code (no board: in the Logo part of the style
/// controls): Auto, which shows the level it picks, or a level. Levels too
/// little for the logo are shown greyed out and cannot be chosen; one chosen before the logo grew is
/// shown with what is used instead. A level a standard fixes is shown and
/// cannot change.
class ErrorCorrectionRow extends StatelessWidget {
  const ErrorCorrectionRow({
    required this.design,
    required this.format,
    required this.onChanged,
    this.fixed,
    super.key,
  });

  final CodeDesign design;
  final BarcodeFormat format;
  final ValueChanged<CodeDesign> onChanged;

  /// The level the code's standard fixes, if any.
  final ErrorCorrection? fixed;

  /// The menu's value for Auto.
  static const int _auto = -1;

  @override
  Widget build(BuildContext context) {
    final AppLocalizations l = context.l10n;
    final BarcodeStyle style = design.toStyle();
    final ErrorCorrection? auto = style.autoErrorCorrection(format);
    final ErrorCorrection? least = style.leastErrorCorrection(format);
    final ErrorCorrection? chosen = design.errorCorrection;
    final ErrorCorrection? used = design.errorCorrectionFor(format);
    final bool qr =
        format == BarcodeFormat.qrCode || format == BarcodeFormat.qrCodeModel2;
    String name(ErrorCorrection e) => eccLabel(format, e);

    final ErrorCorrection? standard = fixed;
    if (standard != null) {
      return ZxGroup(
        children: <Widget>[
          ZxRow(
            title: l.createEcc,
            detail: l.createEccFixed(name(standard)),
            trailing: ZxDropdown<int>(
              inline: true,
              semanticLabel: l.createEcc,
              value: standard.index,
              items: <ZxDropdownItem<int>>[
                ZxDropdownItem<int>(standard.index, name(standard)),
              ],
              onChanged: null,
            ),
          ),
        ],
      );
    }

    final String autoName = auto == null ? '' : name(auto);
    final String detail = chosen != null && used == null && least != null
        ? l.createEccTooLow(name(chosen), name(least))
        : l.createEccDetail;
    return ZxGroup(
      children: <Widget>[
        ZxRow(
          title: l.createEcc,
          detail: detail,
          trailing: ZxDropdown<int>(
            inline: true,
            menuWidth: 320,
            semanticLabel: l.createEcc,
            value: used?.index ?? _auto,
            items: <ZxDropdownItem<int>>[
              ZxDropdownItem<int>(
                _auto,
                auto == null ? l.createEccAutoPlain : l.createEccAuto(autoName),
                detail: design.logo != null && least != null
                    ? l.createEccAutoLogo
                    : l.createEccAutoDetail,
              ),
              for (final ErrorCorrection e in ErrorCorrection.values)
                if (least != null && e.index < least.index)
                  ZxDropdownItem<int>(
                    e.index,
                    name(e),
                    detail: l.createEccTooLittle,
                    enabled: false,
                  )
                else
                  ZxDropdownItem<int>(
                    e.index,
                    name(e),
                    detail: qr ? l.createEccRestores(qrRestores(e)) : null,
                  ),
            ],
            onChanged: (int i) => onChanged(
              design.copyWith(
                errorCorrection: () =>
                    i == _auto ? null : ErrorCorrection.values[i],
              ),
            ),
          ),
        ),
      ],
    );
  }
}
