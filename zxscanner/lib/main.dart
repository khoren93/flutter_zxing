import 'package:flutter/foundation.dart';
import 'package:flutter/services.dart';
import 'package:flutter_riverpod/flutter_riverpod.dart';
import 'package:material_ui/material_ui.dart';

import 'app/app.dart';

void main() {
  LicenseRegistry.addLicense(_fontLicenses);
  runApp(const ProviderScope(child: ZxScannerApp()));
}

/// The SIL Open Font License of the bundled fonts, for the licence page.
Stream<LicenseEntry> _fontLicenses() async* {
  for (final (String family, String file) in <(String, String)>[
    ('Sora', 'OFL-Sora.txt'),
    ('Instrument Sans', 'OFL-InstrumentSans.txt'),
    ('JetBrains Mono', 'OFL-JetBrainsMono.txt'),
  ]) {
    yield LicenseEntryWithLineBreaks(<String>[
      family,
    ], await rootBundle.loadString('assets/fonts/$file'));
  }
}
