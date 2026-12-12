// The demo's history of scanned and created codes, kept with
// shared_preferences. A scan keeps its module grid (drawn exactly again) or,
// for codes that need it, the camera's cut-out as a small PNG.
import 'dart:async';
import 'dart:convert';
import 'dart:ui' as ui;

import 'package:flutter/foundation.dart';
import 'package:flutter/widgets.dart';
import 'package:flutter_zxing/flutter_zxing.dart';
import 'package:shared_preferences/shared_preferences.dart';

/// Where a history item came from.
enum HistoryOrigin { scanned, created }

/// One scanned or created code.
@immutable
final class HistoryItem {
  const HistoryItem({
    required this.id,
    required this.barcode,
    required this.origin,
    required this.time,
    this.source = 'camera',
    this.preset,
    this.errorCorrection,
    this.showText,
    this.cutOutPng,
  });

  final String id;

  /// The code, rebuilt from what was stored: text, bytes, format and, for
  /// matrix codes, the modules as read.
  final Barcode barcode;
  final HistoryOrigin origin;
  final DateTime time;

  /// "camera" or "photo" for scans.
  final String source;

  /// The style preset of a created code.
  final String? preset;

  /// The writer settings of a created code; GS1 is its content type.
  final ErrorCorrection? errorCorrection;
  final bool? showText;

  /// The writer that draws a created code again as it was made.
  BarcodeWriter get writer => BarcodeWriter(
    barcode.format,
    errorCorrection: errorCorrection,
    gs1: barcode.contentType == BarcodeContentType.gs1,
    showText: showText,
  );

  /// The camera's cut-out of a scan whose picture cannot be drawn again.
  final Uint8List? cutOutPng;

  BarcodeContent get content => barcode.content;

  Map<String, Object?> toJson() {
    final BarcodeSymbol? symbol = barcode.symbol;
    final BarcodeSequence? sequence = barcode.sequence;
    return <String, Object?>{
      'id': id,
      'format': barcode.format.name,
      'text': barcode.text,
      'bytes': base64Encode(barcode.bytes),
      'contentType': barcode.contentType.name,
      'sid': barcode.symbologyIdentifier,
      'rotation': barcode.rotation,
      'mirrored': barcode.isMirrored,
      'inverted': barcode.isInverted,
      'ec': barcode.ecLevel,
      'version': barcode.version,
      if (sequence != null)
        'sequence': <String, Object?>{
          'i': sequence.index,
          'n': sequence.size,
          'id': sequence.id,
        },
      'origin': origin.name,
      'time': time.millisecondsSinceEpoch,
      'source': source,
      'preset': preset,
      'ecc': errorCorrection?.name,
      'showText': showText,
      if (symbol != null)
        'symbol': <String, Object?>{
          'w': symbol.width,
          'h': symbol.height,
          'q': symbol.quietZone,
          'm': base64Encode(symbol.modules),
        },
      if (cutOutPng != null) 'cut': base64Encode(cutOutPng!),
    };
  }

  static HistoryItem? fromJson(Map<String, Object?> json) {
    final BarcodeFormat? format = BarcodeFormat.values
        .where((BarcodeFormat f) => f.name == json['format'])
        .firstOrNull;
    if (format == null) {
      return null;
    }
    final Map<String, Object?>? s = (json['symbol'] as Map<Object?, Object?>?)
        ?.cast<String, Object?>();
    final Map<String, Object?>? sequence =
        (json['sequence'] as Map<Object?, Object?>?)?.cast<String, Object?>();
    return HistoryItem(
      id: json['id']! as String,
      barcode: Barcode(
        format: format,
        text: json['text']! as String,
        bytes: base64Decode(json['bytes']! as String),
        position: _noPosition,
        contentType: BarcodeContentType.values.firstWhere(
          (BarcodeContentType t) => t.name == json['contentType'],
          orElse: () => BarcodeContentType.text,
        ),
        symbologyIdentifier: json['sid'] as String? ?? '',
        rotation: json['rotation'] as int? ?? 0,
        isMirrored: json['mirrored'] as bool? ?? false,
        isInverted: json['inverted'] as bool? ?? false,
        ecLevel: json['ec'] as String?,
        version: json['version'] as String?,
        sequence: sequence == null
            ? null
            : BarcodeSequence(
                index: sequence['i']! as int,
                size: sequence['n']! as int,
                id: sequence['id'] as String? ?? '',
              ),
        symbol: s == null
            ? null
            : BarcodeSymbol(
                format: format,
                width: s['w']! as int,
                height: s['h']! as int,
                quietZone: s['q']! as int,
                modules: base64Decode(s['m']! as String),
              ),
      ),
      origin: HistoryOrigin.values.byName(json['origin']! as String),
      time: DateTime.fromMillisecondsSinceEpoch(json['time']! as int),
      source: json['source'] as String? ?? 'camera',
      preset: json['preset'] as String?,
      errorCorrection: ErrorCorrection.values
          .where((ErrorCorrection e) => e.name == json['ecc'])
          .firstOrNull,
      showText: json['showText'] as bool?,
      cutOutPng: json['cut'] == null
          ? null
          : base64Decode(json['cut']! as String),
    );
  }
}

const BarcodePosition _noPosition = BarcodePosition(
  topLeft: ui.Offset.zero,
  topRight: ui.Offset.zero,
  bottomRight: ui.Offset.zero,
  bottomLeft: ui.Offset.zero,
);

/// A code created in the demo, as a [Barcode] for thumbnails and results.
Barcode createdBarcode(String text, BarcodeFormat format, {bool gs1 = false}) =>
    Barcode(
      format: format,
      text: text,
      bytes: Uint8List.fromList(utf8.encode(text)),
      position: _noPosition,
      contentType: gs1 ? BarcodeContentType.gs1 : BarcodeContentType.text,
    );

/// The history, newest first.
final class HistoryStore extends ChangeNotifier {
  HistoryStore._();

  /// The app's history.
  static final HistoryStore instance = HistoryStore._();

  static const String _key = 'demo.history.v1';
  static const int _limit = 200;

  final List<HistoryItem> _items = <HistoryItem>[];
  bool _loaded = false;

  List<HistoryItem> get items => List<HistoryItem>.unmodifiable(_items);

  Future<void> load() async {
    if (_loaded) {
      return;
    }
    _loaded = true;
    try {
      final SharedPreferences prefs = await SharedPreferences.getInstance();
      final String? raw = prefs.getString(_key);
      if (raw != null) {
        for (final Object? e in jsonDecode(raw) as List<Object?>) {
          final HistoryItem? item = HistoryItem.fromJson(
            (e! as Map<Object?, Object?>).cast<String, Object?>(),
          );
          if (item != null) {
            _items.add(item);
          }
        }
      }
    } on Object catch (e) {
      debugPrint('History not loaded: $e');
    }
    notifyListeners();
  }

  /// Adds a scan. The same code scanned again within a minute is not added
  /// twice.
  Future<HistoryItem?> addScan(
    Barcode barcode, {
    String source = 'camera',
    ui.Image? cutOut,
  }) async {
    final DateTime now = DateTime.now();
    final HistoryItem? last = _items.firstOrNull;
    if (last != null &&
        last.origin == HistoryOrigin.scanned &&
        last.barcode.text == barcode.text &&
        last.barcode.format == barcode.format &&
        now.difference(last.time) < const Duration(minutes: 1)) {
      return null;
    }
    Uint8List? png;
    if (cutOut != null && BarcodeThumbnail.needsCutOut(barcode)) {
      final ByteData? data = await cutOut.toByteData(
        format: ui.ImageByteFormat.png,
      );
      png = data?.buffer.asUint8List();
    }
    final HistoryItem item = HistoryItem(
      id: '${now.microsecondsSinceEpoch}',
      barcode: barcode,
      origin: HistoryOrigin.scanned,
      time: now,
      source: source,
      cutOutPng: png,
    );
    _insert(item);
    return item;
  }

  /// Adds a created code with the writer settings it was made with. The
  /// same code exported again (PNG, then SVG) is not added twice.
  HistoryItem addCreated(
    String text,
    BarcodeFormat format,
    String preset, {
    ErrorCorrection? errorCorrection,
    bool gs1 = false,
    bool? showText,
  }) {
    final HistoryItem? last = _items.firstOrNull;
    if (last != null &&
        last.origin == HistoryOrigin.created &&
        last.barcode.text == text &&
        last.barcode.format == format &&
        last.preset == preset &&
        last.errorCorrection == errorCorrection &&
        last.writer.gs1 == gs1 &&
        last.showText == showText) {
      return last;
    }
    final DateTime now = DateTime.now();
    final HistoryItem item = HistoryItem(
      id: '${now.microsecondsSinceEpoch}',
      barcode: createdBarcode(text, format, gs1: gs1),
      origin: HistoryOrigin.created,
      time: now,
      preset: preset,
      errorCorrection: errorCorrection,
      showText: showText,
    );
    _insert(item);
    return item;
  }

  void remove(HistoryItem item) {
    _items.removeWhere((HistoryItem i) => i.id == item.id);
    notifyListeners();
    unawaited(_save());
  }

  void clear() {
    _items.clear();
    notifyListeners();
    unawaited(_save());
  }

  void _insert(HistoryItem item) {
    _items.insert(0, item);
    if (_items.length > _limit) {
      _items.removeRange(_limit, _items.length);
    }
    notifyListeners();
    unawaited(_save());
  }

  Future<void> _save() async {
    try {
      final SharedPreferences prefs = await SharedPreferences.getInstance();
      await prefs.setString(
        _key,
        jsonEncode(<Object?>[for (final HistoryItem i in _items) i.toJson()]),
      );
    } on Object catch (e) {
      debugPrint('History not saved: $e');
    }
  }
}

/// The picture of a history item: the exact modules, the code drawn again,
/// the camera's cut-out, or (created codes) the code in its style.
class HistoryPicture extends StatelessWidget {
  const HistoryPicture(this.item, {super.key, this.size = 56});

  final HistoryItem item;
  final double size;

  @override
  Widget build(BuildContext context) {
    if (item.origin == HistoryOrigin.created) {
      final BarcodeStyle style =
          BarcodeStyle.presets[item.preset] ?? BarcodeStyle.classic;
      return ClipRRect(
        borderRadius: BorderRadius.circular(size * 0.21),
        child: ColoredBox(
          color: style.backgroundColor,
          child: SizedBox.square(
            dimension: size,
            child: Padding(
              padding: EdgeInsets.all(size * 0.06),
              child: BarcodeView(
                item.barcode.text,
                writer: item.writer,
                style: style.copyWith(quietZone: false),
                semanticLabel: '',
              ),
            ),
          ),
        ),
      );
    }
    final Uint8List? png = item.cutOutPng;
    if (png != null) {
      return _CutOut(png: png, barcode: item.barcode, size: size);
    }
    return BarcodeThumbnail(item.barcode, size: size);
  }
}

/// A thumbnail with the stored cut-out decoded.
class _CutOut extends StatefulWidget {
  const _CutOut({required this.png, required this.barcode, required this.size});

  final Uint8List png;
  final Barcode barcode;
  final double size;

  @override
  State<_CutOut> createState() => _CutOutState();
}

class _CutOutState extends State<_CutOut> {
  ui.Image? _image;

  @override
  void initState() {
    super.initState();
    unawaited(_decode());
  }

  @override
  void didUpdateWidget(_CutOut old) {
    super.didUpdateWidget(old);
    // Another item's row: its own picture.
    if (!identical(widget.png, old.png)) {
      _image?.dispose();
      _image = null;
      unawaited(_decode());
    }
  }

  Future<void> _decode() async {
    final Uint8List png = widget.png;
    final ui.Codec codec = await ui.instantiateImageCodec(png);
    final ui.FrameInfo frame = await codec.getNextFrame();
    codec.dispose();
    // Gone, or given another picture meanwhile.
    if (!mounted || !identical(widget.png, png)) {
      frame.image.dispose();
      return;
    }
    setState(() {
      _image?.dispose();
      _image = frame.image;
    });
  }

  @override
  void dispose() {
    _image?.dispose();
    super.dispose();
  }

  @override
  Widget build(BuildContext context) =>
      BarcodeThumbnail(widget.barcode, cutOut: _image, size: widget.size);
}
