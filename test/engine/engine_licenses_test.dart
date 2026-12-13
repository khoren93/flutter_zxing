import 'dart:io';

import 'package:flutter/foundation.dart';
import 'package:flutter_test/flutter_test.dart';
import 'package:flutter_zxing/src/engine/engine_licenses.dart';

/// The text of [path] with LF line ends: git on Windows checks the
/// submodules out with CRLF (core.autocrlf=true).
String _text(String path) =>
    File(path).readAsStringSync().replaceAll('\r\n', '\n');

void main() {
  test('the embedded licences equal the engine sources', () {
    expect(zxingCppLicense, _text('third_party/zxing-cpp/LICENSE'));
    expect(zintLicense, _text('third_party/zxing-cpp/zint/LICENSE'));
  });

  test('the app licence page lists zxing-cpp and zint once', () async {
    registerEngineLicenses();
    registerEngineLicenses();
    final List<LicenseEntry> entries = await LicenseRegistry.licenses.toList();
    final List<String> names = <String>[
      for (final LicenseEntry e in entries) ...e.packages,
    ];
    expect(names.where((String n) => n == 'zxing-cpp'), hasLength(1));
    expect(names.where((String n) => n == 'zint'), hasLength(1));
  });
}
