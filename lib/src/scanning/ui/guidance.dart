import 'dart:async';

import 'package:flutter/widgets.dart';

import '../l10n/scanner_localizations.dart';

/// The shortest time between two spoken guidances of the scanner.
const Duration guidanceInterval = Duration(seconds: 2);

/// Says the scanner's guidance ("Move closer", "Move up and to the left")
/// to a screen reader through [say]: each new guidance once, and never two
/// within [guidanceInterval]. A guidance that comes sooner waits for the
/// interval to end; only the latest waits.
class GuidanceAnnouncer {
  /// Creates an announcer that speaks through [say].
  GuidanceAnnouncer(this.say);

  /// Speaks a text.
  final ValueChanged<String> say;

  String? _spoken;
  String? _waiting;
  Timer? _quiet;

  /// The guidance now; `null` while there is none, such as under a result,
  /// after which the same guidance is spoken again.
  void update(String? text) {
    if (text == null) {
      _spoken = null;
      _waiting = null;
      return;
    }
    if (_quiet != null) {
      _waiting = text == _spoken ? null : text;
      return;
    }
    if (text != _spoken) {
      _speak(text);
    }
  }

  void _speak(String text) {
    _spoken = text;
    _waiting = null;
    say(text);
    _quiet = Timer(guidanceInterval, () {
      _quiet = null;
      if (_waiting case final String next) {
        _speak(next);
      }
    });
  }

  /// Stops speaking: nothing that waits is said.
  void dispose() {
    _quiet?.cancel();
    _quiet = null;
    _waiting = null;
  }
}

/// Which way to move the camera so that a code at [code] comes to the
/// middle of [window], as a [ScannerLocalizations.guideMove] direction;
/// `null` when it is near the middle. [mirrored]: a preview shown as in a
/// mirror, where left and right are left out.
String? guideDirection(Rect code, Rect window, {bool mirrored = false}) {
  // Past an edge of the window, or its middle a fifth of the window away.
  String? side(
    double low,
    double high,
    double windowLow,
    double windowHigh,
    String before,
    String after,
  ) {
    final double middle = (low + high) / 2;
    final double windowMiddle = (windowLow + windowHigh) / 2;
    final double span = windowHigh - windowLow;
    if (low < windowLow - 1 || middle < windowMiddle - span / 5) {
      return before;
    }
    if (high > windowHigh + 1 || middle > windowMiddle + span / 5) {
      return after;
    }
    return null;
  }

  final String? vertical = side(
    code.top,
    code.bottom,
    window.top,
    window.bottom,
    'up',
    'down',
  );
  final String? horizontal = mirrored
      ? null
      : side(code.left, code.right, window.left, window.right, 'left', 'right');
  return switch ((vertical, horizontal)) {
    (null, null) => null,
    (final String v, null) => v,
    (null, final String h) => h,
    (final String v, final String h) =>
      '$v${h[0].toUpperCase()}${h.substring(1)}',
  };
}

/// Whether a code at [code] is small in [window]: the camera should come
/// closer.
bool guideCloser(Rect code, Rect window) =>
    (code.longestSide) < 0.25 * window.shortestSide;

/// Marks the result sheet of the code just found: its title says "Code
/// found" ([ScannerLocalizations.codeFound]) and carries [titleKey], for
/// the scanner to move a screen reader's focus to it.
class FoundCodeScope extends InheritedWidget {
  /// Marks [child].
  const FoundCodeScope({
    super.key,
    required this.titleKey,
    required super.child,
  });

  /// The key of the title's semantics.
  final GlobalKey titleKey;

  /// The scope around [context], if any.
  static FoundCodeScope? maybeOf(BuildContext context) =>
      context.dependOnInheritedWidgetOfExactType<FoundCodeScope>();

  @override
  bool updateShouldNotify(FoundCodeScope oldWidget) =>
      oldWidget.titleKey != titleKey;
}
