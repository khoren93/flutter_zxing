import 'package:flutter/foundation.dart';
import 'package:flutter_test/flutter_test.dart';
import 'package:zxscanner/app/store_links.dart';
import 'package:zxscanner/app/version.dart';

void main() {
  String? none(String name) => null;

  Uri rate(
    TargetPlatform platform, {
    Map<String, String> env = const <String, String>{},
  }) => rateUrl(
    platform: platform,
    isWeb: false,
    environment: (String name) => env[name],
  );

  test('Rate opens the store the app came from', () {
    expect(
      rate(TargetPlatform.iOS).toString(),
      'https://apps.apple.com/app/id1629106248?action=write-review',
    );
    expect(
      rate(TargetPlatform.macOS).toString(),
      'macappstore://apps.apple.com/app/id1629106248?action=write-review',
    );
    expect(
      rate(TargetPlatform.android).toString(),
      'https://play.google.com/store/apps/details?id=com.markosyan.zxscanner',
    );
    expect(
      rate(
        TargetPlatform.linux,
        env: <String, String>{'FLATPAK_ID': 'com.markosyan.zxscanner'},
      ).toString(),
      'https://flathub.org/apps/com.markosyan.zxscanner',
    );
    expect(
      rate(
        TargetPlatform.linux,
        env: <String, String>{'SNAP_NAME': 'zxscanner'},
      ).toString(),
      'https://snapcraft.io/zxscanner',
    );
  });

  test('without a store, Rate opens the source code', () {
    expect(rate(TargetPlatform.linux), sourceCodeUrl);
    // Not in the Microsoft Store yet.
    expect(microsoftStoreId, isNull);
    expect(rate(TargetPlatform.windows), sourceCodeUrl);
    expect(
      rateUrl(platform: TargetPlatform.android, isWeb: true, environment: none),
      sourceCodeUrl,
    );
  });
}
