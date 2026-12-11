import 'dart:async';
import 'dart:ui' as ui;

import 'package:flutter_zxing/scanner.dart';

/// The last captures a [ScannerController] reported, so that a code a
/// template's `check` took can be cut out of the frame it was found in:
/// the check gets the code alone.
class RecentCaptures {
  RecentCaptures(ScannerController controller) {
    _listening = controller.barcodes.listen(_keep);
  }

  /// How many captures are kept; each holds only the part of its frame
  /// around its codes.
  static const int _kept = 16;

  final List<BarcodeCapture> _captures = <BarcodeCapture>[];
  late final StreamSubscription<BarcodeCapture> _listening;

  void _keep(BarcodeCapture capture) {
    _captures.add(capture);
    if (_captures.length > _kept) {
      _captures.removeAt(0);
    }
  }

  /// Gives the cut-out of [barcode] from the newest capture that has it,
  /// or `null`; the caller disposes the image.
  Future<ui.Image?> Function() cutOutOf(Barcode barcode) => () async {
    // The template checks a code as its capture is reported, which may be
    // before the capture reaches this listener: a stream hands an event to
    // all its listeners before the next microtask.
    await Future<void>.microtask(() {});
    BarcodeCapture? same;
    Barcode? sameCode;
    for (final BarcodeCapture capture in _captures.reversed) {
      for (final Barcode b in capture.barcodes) {
        if (b == barcode) {
          return capture.snapshot(b);
        }
        if (same == null &&
            b.format == barcode.format &&
            b.text == barcode.text) {
          same = capture;
          sameCode = b;
        }
      }
    }
    // The code as another frame showed it, such as a code picked by its
    // label.
    return same?.snapshot(sameCode);
  };

  /// Stops listening.
  void dispose() => unawaited(_listening.cancel());
}
