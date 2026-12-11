import 'package:flutter/foundation.dart';

import '../platform/host/host.dart' as host;
import 'version.dart';

/// The app's id on the App Store. The Mac app has the same bundle id, so
/// it is the same app there (one purchase for iPhone, iPad and Mac).
const String appStoreId = '1629106248';

/// The app's id on Google Play, Flathub and in the Snap Store's name.
const String appPackage = 'com.markosyan.zxscanner';

/// The app's product id in the Microsoft Store, `null` while the app is
/// not reserved in Partner Center (the identity in `msix_config` of
/// pubspec.yaml is a placeholder until then). Without it, Rate opens
/// [sourceCodeUrl].
const String? microsoftStoreId = null;

/// The page where the user rates the app: the store the app came from, or
/// its source code where it came from none (the web, a build from source,
/// Windows before the Microsoft Store). [environment] reads the variables
/// a Flatpak and a Snap run with.
Uri rateUrl({
  TargetPlatform? platform,
  bool isWeb = kIsWeb,
  String? Function(String name) environment = host.environmentValue,
}) {
  if (isWeb) {
    return sourceCodeUrl;
  }
  return switch (platform ?? defaultTargetPlatform) {
    TargetPlatform.iOS => Uri.parse(
      'https://apps.apple.com/app/id$appStoreId?action=write-review',
    ),
    TargetPlatform.macOS => Uri.parse(
      'macappstore://apps.apple.com/app/id$appStoreId?action=write-review',
    ),
    TargetPlatform.android => Uri.parse(
      'https://play.google.com/store/apps/details?id=$appPackage',
    ),
    TargetPlatform.windows => switch (microsoftStoreId) {
      final String id => Uri.parse('ms-windows-store://review/?ProductId=$id'),
      null => sourceCodeUrl,
    },
    TargetPlatform.linux =>
      (environment('FLATPAK_ID') ?? '').isNotEmpty
          ? Uri.parse('https://flathub.org/apps/$appPackage')
          : (environment('SNAP_NAME') ?? '').isNotEmpty
          ? Uri.parse('https://snapcraft.io/${environment('SNAP_NAME')}')
          : sourceCodeUrl,
    TargetPlatform.fuchsia => sourceCodeUrl,
  };
}
