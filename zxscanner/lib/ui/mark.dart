import 'package:flutter_zxing/scanner.dart';
import 'package:material_ui/material_ui.dart';

import 'tokens.dart';

// The mark of the app icon (canvas ZxsMark) on its 100-unit grid, scaled
// to the 24-unit box of ScannerIcon.
const ScannerIconData _brackets = ScannerIconData(
  stroke:
      'M5.76 9.6V7.68a1.92 1.92 0 0 1 1.92-1.92h1.92 '
      'M14.4 5.76h1.92a1.92 1.92 0 0 1 1.92 1.92v1.92 '
      'M18.24 14.4v1.92a1.92 1.92 0 0 1-1.92 1.92H14.4 '
      'M9.6 18.24H7.68a1.92 1.92 0 0 1-1.92-1.92V14.4',
  strokeWidth: 1.44,
);

const ScannerIconData _z = ScannerIconData(
  stroke: 'M8.88 8.88H15.12L8.88 15.12H15.12',
);

/// The app's mark: white brackets around a mint Z on the camera ground.
class ZxMark extends StatelessWidget {
  const ZxMark({this.size = 28, super.key});

  final double size;

  @override
  Widget build(BuildContext context) => ExcludeSemantics(
    child: Container(
      width: size,
      height: size,
      decoration: ShapeDecoration(
        color: cameraColor,
        shape: RoundedSuperellipseBorder(
          borderRadius: BorderRadius.circular(size * 0.3),
        ),
      ),
      child: Stack(
        children: <Widget>[
          ScannerIcon(_brackets, size: size, color: const Color(0xFFFFFFFF)),
          ScannerIcon(_z, size: size, color: lockColor),
        ],
      ),
    ),
  );
}
