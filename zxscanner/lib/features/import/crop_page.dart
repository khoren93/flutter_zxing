import 'dart:async';
import 'dart:math' as math;

import 'package:flutter/services.dart';
import 'package:flutter_riverpod/flutter_riverpod.dart';
import 'package:flutter_zxing/scanner.dart' show ScannerIcon;
import 'package:material_ui/material_ui.dart';

import '../../app/l10n.dart';
import '../../ui/buttons.dart';
import '../../ui/glass.dart';
import '../../ui/icons.dart';
import '../../ui/tappable.dart';
import '../../ui/theme.dart';
import '../../ui/tokens.dart';
import 'import_models.dart';
import 'import_session.dart';
import 'import_start.dart';

/// Opens Crop to the code over the whole app, dark as the camera (board
/// ZxsStatesCrop). It closes by itself once codes are found in a part.
Future<void> showCropPage(BuildContext context) {
  final ThemeData dark = buildTheme(
    brightness: Brightness.dark,
    highContrast: ZxTheme.of(context).highContrast,
    accent: ZxTheme.of(context).accent,
    latin: usesLatinScript(Localizations.localeOf(context)),
  );
  return Navigator.of(context, rootNavigator: true).push(
    MaterialPageRoute<void>(
      fullscreenDialog: true,
      builder: (BuildContext context) =>
          Theme(data: dark, child: const CropPage()),
    ),
  );
}

/// The decoded photo: at most this long a side, enough for any screen.
const int _shownSide = 2048;

/// The smallest frame, in logical pixels on the screen.
const double _minFrame = 40;

/// How far an arrow key moves the frame or changes its size, in parts of
/// the photo.
const double _keyStep = 0.02;

/// The photo of [ImportState.croppable], large, with a frame to drag onto
/// the code; Read this part reads only what is in the frame.
class CropPage extends ConsumerStatefulWidget {
  const CropPage({super.key});

  @override
  ConsumerState<CropPage> createState() => _CropPageState();
}

class _CropPageState extends ConsumerState<CropPage> {
  /// The frame, in fractions of the photo's width and height: it starts on
  /// the middle of the photo.
  Rect _part = const Rect.fromLTRB(0.25, 0.25, 0.75, 0.75);

  /// Width over height of the photo, once it is decoded.
  double? _aspect;

  bool _reading = false;

  /// The last part read had no code.
  bool _nothing = false;

  ImageProvider? _image;
  ImageStream? _stream;
  late final ImageStreamListener _listener = ImageStreamListener(
    (ImageInfo info, bool _) {
      if (mounted) {
        setState(() => _aspect = info.image.width / info.image.height);
      }
    },
    onError: (Object error, StackTrace? stack) {
      // Shown without the picture; the part can still be read.
    },
  );

  final FocusNode _frameFocus = FocusNode(debugLabel: 'crop frame');

  @override
  void didChangeDependencies() {
    super.didChangeDependencies();
    if (_image != null) {
      return;
    }
    final FileOutcome? photo = ref.read(importSessionProvider).croppable;
    if (photo == null) {
      return;
    }
    final ImageProvider image = _image = ResizeImage(
      MemoryImage(photo.bytes!),
      width: _shownSide,
      height: _shownSide,
      policy: ResizeImagePolicy.fit,
    );
    _stream = image.resolve(createLocalImageConfiguration(context))
      ..addListener(_listener);
  }

  @override
  void dispose() {
    _stream?.removeListener(_listener);
    _frameFocus.dispose();
    super.dispose();
  }

  void _setPart(Rect part) {
    setState(() {
      _part = part;
      _nothing = false;
    });
  }

  Future<void> _read() async {
    if (_reading) {
      return;
    }
    setState(() {
      _reading = true;
      _nothing = false;
    });
    final int found = await ref
        .read(importSessionProvider.notifier)
        .readPart(_part, importLabels(context));
    if (!mounted) {
      return;
    }
    if (found > 0) {
      Navigator.of(context).pop();
      return;
    }
    setState(() {
      _reading = false;
      _nothing = true;
    });
  }

  /// Arrows move the frame; with Shift they change its size from the
  /// right and bottom edges.
  KeyEventResult _onFrameKey(FocusNode node, KeyEvent event) {
    if (event is! KeyDownEvent && event is! KeyRepeatEvent) {
      return KeyEventResult.ignored;
    }
    final Offset? step = switch (event.logicalKey) {
      LogicalKeyboardKey.arrowLeft => const Offset(-_keyStep, 0),
      LogicalKeyboardKey.arrowRight => const Offset(_keyStep, 0),
      LogicalKeyboardKey.arrowUp => const Offset(0, -_keyStep),
      LogicalKeyboardKey.arrowDown => const Offset(0, _keyStep),
      _ => null,
    };
    if (step == null) {
      return KeyEventResult.ignored;
    }
    _setPart(
      HardwareKeyboard.instance.isShiftPressed
          ? _resized(_part, _Corner.bottomRight, step, _minPart)
          : _moved(_part, step),
    );
    return KeyEventResult.handled;
  }

  /// The smallest frame in parts of the photo, for the photo as shown.
  Size _minPart = const Size(0.1, 0.1);

  @override
  Widget build(BuildContext context) {
    final ZxTheme zx = ZxTheme.of(context);
    final AppLocalizations l10n = context.l10n;
    final EdgeInsets pad = MediaQuery.viewPaddingOf(context);
    return CallbackShortcuts(
      bindings: <ShortcutActivator, VoidCallback>{
        const SingleActivator(LogicalKeyboardKey.escape): () =>
            Navigator.of(context).maybePop(),
        const SingleActivator(LogicalKeyboardKey.enter): pressFocusedOr(
          () => unawaited(_read()),
        ),
        const SingleActivator(LogicalKeyboardKey.numpadEnter): pressFocusedOr(
          () => unawaited(_read()),
        ),
      },
      child: Scaffold(
        backgroundColor: cameraColor,
        body: Column(
          crossAxisAlignment: CrossAxisAlignment.stretch,
          children: <Widget>[
            Padding(
              padding: EdgeInsets.fromLTRB(20, pad.top + 12, 20, 16),
              child: Row(
                children: <Widget>[
                  _GlassButton(
                    tooltip: MaterialLocalizations.of(context)
                        .closeButtonTooltip,
                    onPressed: () => Navigator.of(context).maybePop(),
                  ),
                  Expanded(
                    child: Semantics(
                      container: true,
                      header: true,
                      child: Text(
                        l10n.importCrop,
                        textAlign: TextAlign.center,
                        maxLines: 1,
                        overflow: TextOverflow.ellipsis,
                        style: zx.text.heading.copyWith(color: Colors.white),
                      ),
                    ),
                  ),
                  const SizedBox(width: 44),
                ],
              ),
            ),
            Expanded(
              child: LayoutBuilder(
                builder: (BuildContext context, BoxConstraints box) =>
                    _photo(box.biggest),
              ),
            ),
            Center(
              child: ConstrainedBox(
                constraints: const BoxConstraints(maxWidth: 520),
                child: Padding(
                  padding: EdgeInsets.fromLTRB(16, 20, 16, pad.bottom + 24),
                  child: Column(
                    crossAxisAlignment: CrossAxisAlignment.stretch,
                    children: <Widget>[
                      ConstrainedBox(
                        constraints: const BoxConstraints(minHeight: 72),
                        child: Center(
                          child: _nothing
                              ? const _NothingToast()
                              : Text(
                                  l10n.importCropHint,
                                  textAlign: TextAlign.center,
                                  style: zx.text.body.copyWith(
                                    color: Colors.white.withValues(alpha: 0.88),
                                  ),
                                ),
                        ),
                      ),
                      const SizedBox(height: space4),
                      ZxButton(
                        label: l10n.importCropRead,
                        icon: ZxIcons.area,
                        kind: ZxButtonKind.primary,
                        large: true,
                        expand: true,
                        onPressed: _reading ? null : () => unawaited(_read()),
                      ),
                    ],
                  ),
                ),
              ),
            ),
          ],
        ),
      ),
    );
  }

  /// The photo fitted into [space], dimmed outside the frame, with the
  /// frame and its corners.
  Widget _photo(Size space) {
    final double aspect = _aspect ?? 3 / 4;
    final double width = math.min(space.width, space.height * aspect);
    final double height = width / aspect;
    final Rect photo = Rect.fromLTWH(
      (space.width - width) / 2,
      (space.height - height) / 2,
      width,
      height,
    );
    _minPart = Size(
      math.min(1, _minFrame / width),
      math.min(1, _minFrame / height),
    );
    final Rect frame = Rect.fromLTRB(
      photo.left + _part.left * width,
      photo.top + _part.top * height,
      photo.left + _part.right * width,
      photo.top + _part.bottom * height,
    );
    Offset inParts(Offset delta) => Offset(delta.dx / width, delta.dy / height);
    final ImageProvider? image = _image;
    final bool ring =
        _frameFocus.hasFocus &&
        FocusManager.instance.highlightMode == FocusHighlightMode.traditional;
    return Stack(
      children: <Widget>[
        Positioned.fromRect(
          rect: photo,
          child: image == null
              ? const SizedBox.shrink()
              : Image(
                  image: image,
                  fit: BoxFit.fill,
                  excludeFromSemantics: true,
                  errorBuilder: (
                    BuildContext context,
                    Object error,
                    StackTrace? stack,
                  ) => const SizedBox.shrink(),
                ),
        ),
        Positioned.fill(
          child: IgnorePointer(
            child: CustomPaint(
              painter: _Dim(photo: photo, frame: frame),
            ),
          ),
        ),
        Positioned.fromRect(
          rect: frame,
          child: Semantics(
            label: context.l10n.importCropFrame,
            hint: context.l10n.importCropFrameHint,
            child: Focus(
              focusNode: _frameFocus,
              autofocus: true,
              onKeyEvent: _onFrameKey,
              onFocusChange: (bool _) => setState(() {}),
              child: GestureDetector(
                behavior: HitTestBehavior.opaque,
                onPanUpdate: (DragUpdateDetails d) =>
                    _setPart(_moved(_part, inParts(d.delta))),
                child: Container(
                  decoration: BoxDecoration(
                    borderRadius: BorderRadius.circular(radiusSm),
                    border: Border.all(
                      color: ring
                          ? ZxTheme.of(context).accent.fill
                          : Colors.white.withValues(alpha: 0.92),
                      width: ring ? 3 : 1.5,
                    ),
                  ),
                ),
              ),
            ),
          ),
        ),
        for (final _Corner corner in _Corner.values)
          Positioned(
            left: frame.left + corner.x * frame.width - 22,
            top: frame.top + corner.y * frame.height - 22,
            width: 44,
            height: 44,
            child: ExcludeSemantics(
              child: GestureDetector(
                behavior: HitTestBehavior.opaque,
                onPanUpdate: (DragUpdateDetails d) => _setPart(
                  _resized(_part, corner, inParts(d.delta), _minPart),
                ),
                child: CustomPaint(
                  painter: _CornerMark(
                    corner,
                    color: ZxTheme.of(context).accent.fill,
                  ),
                ),
              ),
            ),
          ),
      ],
    );
  }
}

/// A corner of the frame: where it is (0 or 1 across and down).
enum _Corner {
  topLeft(0, 0),
  topRight(1, 0),
  bottomRight(1, 1),
  bottomLeft(0, 1);

  const _Corner(this.x, this.y);

  final double x;
  final double y;
}

/// [part] moved by [delta], kept inside the photo.
Rect _moved(Rect part, Offset delta) {
  final double dx = delta.dx.clamp(-part.left, 1 - part.right);
  final double dy = delta.dy.clamp(-part.top, 1 - part.bottom);
  return part.shift(Offset(dx, dy));
}

/// [part] with [corner] moved by [delta], inside the photo and at least
/// [min] large.
Rect _resized(Rect part, _Corner corner, Offset delta, Size min) {
  double left = part.left;
  double top = part.top;
  double right = part.right;
  double bottom = part.bottom;
  if (corner.x == 0) {
    left = (left + delta.dx).clamp(0, right - min.width);
  } else {
    right = (right + delta.dx).clamp(left + min.width, 1);
  }
  if (corner.y == 0) {
    top = (top + delta.dy).clamp(0, bottom - min.height);
  } else {
    bottom = (bottom + delta.dy).clamp(top + min.height, 1);
  }
  return Rect.fromLTRB(left, top, right, bottom);
}

/// The photo dimmed outside the frame.
class _Dim extends CustomPainter {
  const _Dim({required this.photo, required this.frame});

  final Rect photo;
  final Rect frame;

  @override
  void paint(Canvas canvas, Size size) {
    canvas.drawPath(
      Path()
        ..fillType = PathFillType.evenOdd
        ..addRect(photo)
        ..addRRect(
          RRect.fromRectAndRadius(frame, const Radius.circular(radiusSm)),
        ),
      Paint()..color = const Color(0x9E06090D),
    );
  }

  @override
  bool shouldRepaint(_Dim old) => old.photo != photo || old.frame != frame;
}

/// The accent mark of a corner, at the middle of its 44 × 44 handle.
class _CornerMark extends CustomPainter {
  const _CornerMark(this.corner, {required this.color});

  final _Corner corner;

  /// The accent chosen in Settings.
  final Color color;

  @override
  void paint(Canvas canvas, Size size) {
    final Offset c = size.center(Offset.zero);
    final double sx = corner.x == 0 ? 1 : -1;
    final double sy = corner.y == 0 ? 1 : -1;
    canvas.drawPath(
      Path()
        ..moveTo(c.dx, c.dy + sy * 14)
        ..lineTo(c.dx, c.dy)
        ..lineTo(c.dx + sx * 14, c.dy),
      Paint()
        ..color = color
        ..style = PaintingStyle.stroke
        ..strokeWidth = 4.5
        ..strokeCap = StrokeCap.round
        ..strokeJoin = StrokeJoin.round,
    );
  }

  @override
  bool shouldRepaint(_CornerMark old) =>
      old.corner != corner || old.color != color;
}

/// No code in the part read: says so in place.
class _NothingToast extends StatelessWidget {
  const _NothingToast();

  @override
  Widget build(BuildContext context) {
    final ZxTheme zx = ZxTheme.of(context);
    final AppLocalizations l10n = context.l10n;
    return Semantics(
      liveRegion: true,
      child: ZxGlass(
        shape: RoundedRectangleBorder(borderRadius: BorderRadius.circular(20)),
        child: Padding(
          padding: const EdgeInsets.symmetric(horizontal: 16, vertical: 14),
          child: Row(
            crossAxisAlignment: CrossAxisAlignment.start,
            children: <Widget>[
              const ScannerIcon(
                ZxIcons.warn,
                size: 20,
                color: Color(0xFFFFCF5C),
              ),
              const SizedBox(width: space3),
              Expanded(
                child: Column(
                  crossAxisAlignment: CrossAxisAlignment.start,
                  children: <Widget>[
                    Text(
                      l10n.importCropNothing,
                      style: zx.text.bodyStrong.copyWith(color: Colors.white),
                    ),
                    Text(
                      l10n.importCropNothingDetail,
                      style: zx.text.rowDetail.copyWith(
                        color: Colors.white.withValues(alpha: 0.78),
                      ),
                    ),
                  ],
                ),
              ),
            ],
          ),
        ),
      ),
    );
  }
}

/// A round glass button over the dark photo: Close.
class _GlassButton extends StatelessWidget {
  const _GlassButton({required this.tooltip, required this.onPressed});

  final String tooltip;
  final VoidCallback onPressed;

  @override
  Widget build(BuildContext context) => Tappable(
    onTap: onPressed,
    tooltip: tooltip,
    focusRadius: BorderRadius.circular(22),
    builder: (BuildContext context, TapState state) => PressFade(
      state: state,
      child: const ZxGlass(
        shape: CircleBorder(),
        child: SizedBox(
          width: 44,
          height: 44,
          child: Center(
            child: ScannerIcon(ZxIcons.close, size: 22, color: Colors.white),
          ),
        ),
      ),
    ),
  );
}
