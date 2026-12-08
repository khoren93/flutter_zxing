import 'package:flutter_riverpod/flutter_riverpod.dart';
import 'package:flutter_zxing/scanner.dart';
import 'package:material_ui/material_ui.dart';

/// A code the webcam read in this session.
@immutable
final class SessionCode {
  const SessionCode(this.barcode, this.time, this.count);

  final Barcode barcode;

  /// When it was read last.
  final DateTime time;

  /// How many times it was read.
  final int count;
}

/// The codes the webcam read since the app started, the last read first;
/// a code read again moves to the top with its count.
class WebcamSession extends Notifier<List<SessionCode>> {
  @override
  List<SessionCode> build() => const <SessionCode>[];

  /// Puts [barcode] at the top.
  void add(Barcode barcode, DateTime time) {
    bool same(SessionCode c) =>
        c.barcode.format == barcode.format && c.barcode.text == barcode.text;
    final int count = state.where(same).fold(0, (_, SessionCode c) => c.count);
    state = <SessionCode>[
      SessionCode(barcode, time, count + 1),
      ...state.where((SessionCode c) => !same(c)),
    ];
  }

  /// Empties the list.
  void clear() => state = const <SessionCode>[];
}

/// The webcam's session list.
final NotifierProvider<WebcamSession, List<SessionCode>> webcamSessionProvider =
    NotifierProvider<WebcamSession, List<SessionCode>>(WebcamSession.new);

/// The text that stands for [barcode] in a list: who a one-time password is
/// for rather than its secret, otherwise the code's text on one line.
String codeLabel(Barcode barcode) => switch (barcode.content) {
  OtpContent(:final String? issuer, :final String account) => issuer ?? account,
  _ => barcode.text.replaceAll(RegExp(r'\s+'), ' ').trim(),
};
