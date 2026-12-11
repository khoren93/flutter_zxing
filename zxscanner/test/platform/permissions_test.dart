import 'package:flutter/services.dart';
import 'package:flutter_test/flutter_test.dart';
import 'package:zx_camera/zx_camera.dart';
import 'package:zxscanner/platform/permissions.dart';
import 'package:zxscanner/platform/system_channel.dart';

SystemPermissions _on(
  TargetPlatform platform, {
  bool web = false,
  ZxCameraPermission? camera,
}) => SystemPermissions(
  platform: platform,
  isWeb: web,
  checkCamera: () async =>
      camera ?? (throw MissingPluginException('no camera here')),
);

void main() {
  TestWidgetsFlutterBinding.ensureInitialized();

  test("the camera: zx_camera's answer, without asking", () async {
    expect(
      await _on(
        TargetPlatform.iOS,
        camera: ZxCameraPermission.granted,
      ).camera(),
      Permit.allowed,
    );
    expect(
      await _on(TargetPlatform.iOS, camera: ZxCameraPermission.denied).camera(),
      Permit.notAsked,
    );
    expect(
      await _on(
        TargetPlatform.macOS,
        camera: ZxCameraPermission.blocked,
      ).camera(),
      Permit.notAllowed,
    );
    // Android cannot tell a refusal from a question not asked yet.
    expect(
      await _on(
        TargetPlatform.android,
        camera: ZxCameraPermission.denied,
      ).camera(),
      Permit.notAllowed,
    );
    expect(await _on(TargetPlatform.linux).camera(), isNull);
  });

  test('photos: none needed on Android, none at all on desktops', () async {
    expect(await _on(TargetPlatform.android).photos(), Permit.notNeeded);
    expect(await _on(TargetPlatform.macOS).photos(), isNull);
    expect(await _on(TargetPlatform.android, web: true).photos(), isNull);
    expect(_on(TargetPlatform.android).canOpenPhotoSettings, isFalse);
  });

  test('photos on iOS: adding only, read by the runner', () async {
    final List<String> calls = <String>[];
    String answer = 'notAsked';
    TestDefaultBinaryMessengerBinding.instance.defaultBinaryMessenger
        .setMockMethodCallHandler(systemChannel, (MethodCall call) async {
          calls.add(call.method);
          return answer;
        });
    addTearDown(
      () => TestDefaultBinaryMessengerBinding.instance.defaultBinaryMessenger
          .setMockMethodCallHandler(systemChannel, null),
    );
    final SystemPermissions ios = _on(TargetPlatform.iOS);
    expect(ios.canOpenPhotoSettings, isTrue);
    expect(await ios.photos(), Permit.notAsked);
    answer = 'allowed';
    expect(await ios.photos(), Permit.allowed);
    answer = 'notAllowed';
    expect(await ios.photos(), Permit.notAllowed);
    answer = 'something new';
    expect(await ios.photos(), isNull);
    expect(calls, everyElement('photosAccess'));
  });
}
