import 'dart:async';
import 'dart:collection';
import 'dart:typed_data';
import 'dart:ui' as ui;

import 'package:flutter/foundation.dart' show listEquals;
import 'package:flutter/widgets.dart';
import 'package:flutter_zxing/scanner.dart';

import '../../data/code_picture.dart';

/// The library's [BarcodeThumbnail] of [barcode], with the camera's
/// cut-out History kept of it ([CutOutPicture]) where the code is pictured
/// by one. A matrix code's kept modules travel in [barcode] itself
/// (`Barcode.symbol`); without a picture the thumbnail is as the library
/// draws [barcode].
class KeptThumbnail extends StatefulWidget {
  const KeptThumbnail(this.barcode, {this.picture, this.size = 56, super.key});

  final Barcode barcode;

  /// `Codes.picture`.
  final Uint8List? picture;

  final double size;

  @override
  State<KeptThumbnail> createState() => _KeptThumbnailState();
}

class _KeptThumbnailState extends State<KeptThumbnail> {
  ui.Image? _cutOut;
  Uint8List? _png;

  @override
  void initState() {
    super.initState();
    _load();
  }

  @override
  void didUpdateWidget(KeptThumbnail oldWidget) {
    super.didUpdateWidget(oldWidget);
    if (!identical(oldWidget.picture, widget.picture)) {
      _load();
    }
  }

  @override
  void dispose() {
    _cutOut?.dispose();
    super.dispose();
  }

  void _load() {
    final Uint8List? png = switch (CodePicture.read(widget.picture)) {
      CutOutPicture(:final Uint8List png) => png,
      _ => null,
    };
    if (png != null && _png != null && listEquals(png, _png)) {
      return;
    }
    _png = png;
    _cutOut?.dispose();
    _cutOut = png == null ? null : _cachedCutOut(png);
    if (png != null && _cutOut == null) {
      unawaited(_decode(png));
    }
  }

  Future<void> _decode(Uint8List png) async {
    final ui.Image? image = await _decodeCutOut(png);
    if (!mounted || !identical(png, _png)) {
      image?.dispose();
      return;
    }
    setState(() => _cutOut = image);
  }

  @override
  Widget build(BuildContext context) =>
      BarcodeThumbnail(widget.barcode, cutOut: _cutOut, size: widget.size);
}

/// The cut-outs decoded lately, so that a row scrolled back into view
/// shows its picture at once. Each thumbnail shows its own clone.
final LinkedHashMap<int, (Uint8List, ui.Image)> _decoded =
    LinkedHashMap<int, (Uint8List, ui.Image)>();

/// How many of [_decoded] are kept.
const int _keptDecoded = 48;

/// A clone of the image of [png], if decoded lately.
ui.Image? _cachedCutOut(Uint8List png) {
  final int key = Object.hashAll(png);
  final (Uint8List, ui.Image)? hit = _decoded.remove(key);
  if (hit == null || !listEquals(hit.$1, png)) {
    hit?.$2.dispose();
    return null;
  }
  _decoded[key] = hit;
  return hit.$2.clone();
}

/// The image of [png] for one thumbnail, kept for the others; `null` for
/// bytes that are not a picture.
Future<ui.Image?> _decodeCutOut(Uint8List png) async {
  final ui.Image image;
  try {
    final ui.Codec codec = await ui.instantiateImageCodec(png);
    image = (await codec.getNextFrame()).image;
    codec.dispose();
  } on Object {
    return null;
  }
  final int key = Object.hashAll(png);
  _decoded.remove(key)?.$2.dispose();
  _decoded[key] = (png, image);
  while (_decoded.length > _keptDecoded) {
    _decoded.remove(_decoded.keys.first)!.$2.dispose();
  }
  return image.clone();
}
