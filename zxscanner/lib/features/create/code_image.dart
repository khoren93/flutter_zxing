import 'dart:async';
import 'dart:collection';

import 'package:flutter_riverpod/flutter_riverpod.dart';
import 'package:flutter_zxing/content.dart';
import 'package:flutter_zxing/rendering.dart';
import 'package:material_ui/material_ui.dart';

import '../../data/scanned.dart';
import '../../platform/code_maker.dart';

/// Symbols made lately, so lists and the preview do not encode the same
/// code twice.
final LinkedHashMap<(CodeSpec, BarcodeStyle), BarcodeSymbol> _symbols =
    LinkedHashMap<(CodeSpec, BarcodeStyle), BarcodeSymbol>();

/// Encodes [spec] for [style] with [maker], or takes it from the symbols
/// made lately.
Future<BarcodeSymbol> encodeCached(
  CodeMaker maker,
  CodeSpec spec,
  BarcodeStyle style,
) async {
  // Only the logo changes the symbol: colours and text are drawn on it.
  final BarcodeStyle key = BarcodeStyle(logo: style.logo);
  final BarcodeSymbol? cached = _symbols.remove((spec, key));
  if (cached != null) {
    _symbols[(spec, key)] = cached;
    return cached;
  }
  final BarcodeSymbol symbol = await maker.encode(spec, style);
  _symbols[(spec, key)] = symbol;
  while (_symbols.length > 64) {
    _symbols.remove(_symbols.keys.first);
  }
  return symbol;
}

/// A made code drawn by the library: encoded through the app's
/// [CodeMaker], then shown by `BarcodeView.symbol`. Keeps the last code on
/// screen while the next one is encoded.
class CodeImage extends ConsumerStatefulWidget {
  const CodeImage({
    required this.spec,
    required this.style,
    this.size,
    this.semanticLabel,
    this.onEncoded,
    this.placeholder,
    super.key,
  });

  final CodeSpec spec;
  final BarcodeStyle style;

  /// The width; the height follows the code.
  final double? size;
  final String? semanticLabel;

  /// Called with the symbol, or with the error the writer threw.
  final void Function(BarcodeSymbol? symbol, Object? error)? onEncoded;

  /// Shown before the first code and when the code cannot be made.
  final Widget? placeholder;

  @override
  ConsumerState<CodeImage> createState() => _CodeImageState();
}

class _CodeImageState extends ConsumerState<CodeImage> {
  BarcodeSymbol? _symbol;
  BarcodeStyle? _styleOf;
  int _request = 0;

  @override
  void initState() {
    super.initState();
    _encode();
  }

  @override
  void didUpdateWidget(CodeImage oldWidget) {
    super.didUpdateWidget(oldWidget);
    if (oldWidget.spec != widget.spec ||
        oldWidget.style.logo != widget.style.logo) {
      _encode();
    } else if (oldWidget.style != widget.style) {
      _styleOf = widget.style;
    }
  }

  void _encode() {
    final int request = ++_request;
    final CodeSpec spec = widget.spec;
    final BarcodeStyle style = widget.style;
    unawaited(
      encodeCached(ref.read(codeMakerProvider), spec, style).then(
        (BarcodeSymbol symbol) {
          if (!mounted || request != _request) {
            return;
          }
          setState(() {
            _symbol = symbol;
            _styleOf = style;
          });
          widget.onEncoded?.call(symbol, null);
        },
        onError: (Object error) {
          if (!mounted || request != _request) {
            return;
          }
          setState(() => _symbol = null);
          widget.onEncoded?.call(null, error);
        },
      ),
    );
  }

  @override
  Widget build(BuildContext context) {
    final BarcodeSymbol? symbol = _symbol;
    if (symbol == null) {
      return widget.placeholder ??
          SizedBox(width: widget.size, height: widget.size);
    }
    // The symbol of an earlier logo stays until the new one is made: draw
    // it with the style it was made for, so the logo fits.
    final BarcodeStyle style = _styleOf?.logo == widget.style.logo
        ? widget.style
        : (_styleOf ?? widget.style);
    // Says what the code holds, not only that there is one.
    final String? payload = widget.spec.payload;
    final String holds = payload == null || payload.isEmpty
        ? widget.spec.format.displayName
        : '${widget.spec.format.displayName}: '
              '${contentTitle(BarcodeContent.parseText(payload), payload)}';
    return BarcodeView.symbol(
      symbol,
      style: style,
      width: widget.size,
      semanticLabel: widget.semanticLabel == null
          ? holds
          : '${widget.semanticLabel}. $holds',
    );
  }
}
