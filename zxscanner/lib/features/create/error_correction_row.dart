import 'package:flutter_zxing/rendering.dart';
import 'package:material_ui/material_ui.dart';

import '../../app/l10n.dart';
import '../../ui/theme.dart';
import '../../ui/tokens.dart';
import 'code_design.dart';
import 'create_widgets.dart';
import 'mask_picker.dart';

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

/// The error correction of a code, in the Shape tab beside the mask and
/// drawn like it (no board): Auto, which says the level it picks, then the
/// levels. Levels too little for the logo are greyed out and cannot be
/// chosen; one chosen before the logo grew says what is used instead. A
/// level a standard fixes is the only one that can be chosen.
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

  @override
  Widget build(BuildContext context) {
    final AppLocalizations l = context.l10n;
    final ZxTheme zx = ZxTheme.of(context);
    final BarcodeStyle style = design.toStyle();
    final ErrorCorrection? auto = style.autoErrorCorrection(format);
    final ErrorCorrection? least = style.leastErrorCorrection(format);
    final ErrorCorrection? chosen = design.errorCorrection;
    final ErrorCorrection? used = design.errorCorrectionFor(format);
    final ErrorCorrection? standard = fixed;
    final bool qr =
        format == BarcodeFormat.qrCode || format == BarcodeFormat.qrCodeModel2;
    String name(ErrorCorrection e) => eccLabel(format, e);
    void pick(ErrorCorrection? e) =>
        onChanged(design.copyWith(errorCorrection: () => e));

    final String caption;
    if (standard != null) {
      caption = l.createEccFixed(name(standard));
    } else if (chosen != null && used == null && least != null) {
      caption = l.createEccTooLow(name(chosen), name(least));
    } else if (used == null && auto != null) {
      caption = design.logo != null && least != null
          ? l.createEccAutoChoseLogo(name(auto))
          : l.createEccAutoChose(name(auto));
    } else {
      caption = l.createEccDetail;
    }
    // Micro QR and rMQR name two levels alike: one tile for each name.
    final List<ErrorCorrection> levels = <ErrorCorrection>[
      for (final ErrorCorrection e in ErrorCorrection.values)
        if (ErrorCorrection.values.indexWhere(
              (ErrorCorrection o) => name(o) == name(e),
            ) ==
            e.index)
          e,
    ];
    return CreateLabelled(
      label: l.createEcc,
      child: Column(
        crossAxisAlignment: CrossAxisAlignment.stretch,
        children: <Widget>[
          SizedBox(
            height: 52 + MediaQuery.textScalerOf(context).scale(22),
            child: ListView(
              key: const ValueKey<String>('create-ecc'),
              scrollDirection: Axis.horizontal,
              children: <Widget>[
                ChoiceTile(
                  key: const ValueKey<String>('create-ecc-auto'),
                  name: l.createMaskAuto,
                  semanticLabel: auto == null
                      ? l.createEccAutoPlain
                      : l.createEccAuto(name(auto)),
                  selected: standard == null && used == null,
                  onTap: standard == null ? () => pick(null) : null,
                  child: const ChoiceLetter('A'),
                ),
                for (final ErrorCorrection e in levels)
                  _level(
                    l,
                    e,
                    name: name(e),
                    restores: qr ? '${qrRestores(e)} %' : null,
                    selected: (standard ?? used) == e,
                    tooLittle:
                        standard == null &&
                        least != null &&
                        e.index < least.index,
                    onTap: standard == null ? () => pick(e) : null,
                  ),
              ],
            ),
          ),
          const SizedBox(height: space1),
          Padding(
            padding: const EdgeInsets.symmetric(horizontal: 4),
            child: Text(
              caption,
              style: zx.text.rowDetail.copyWith(color: zx.colors.inkMuted),
            ),
          ),
        ],
      ),
    );
  }

  Widget _level(
    AppLocalizations l,
    ErrorCorrection e, {
    required String name,
    required String? restores,
    required bool selected,
    required bool tooLittle,
    required VoidCallback? onTap,
  }) => ChoiceTile(
    key: ValueKey<String>('create-ecc-${e.name}'),
    name: restores ?? name,
    semanticLabel: <String>[
      name,
      if (restores != null) l.createEccRestores(qrRestores(e)),
      if (tooLittle) l.createEccTooLittle,
    ].join(', '),
    selected: selected,
    onTap: tooLittle ? null : onTap,
    child: ChoiceLetter(name),
  );
}
