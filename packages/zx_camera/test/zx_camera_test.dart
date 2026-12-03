import 'package:flutter_test/flutter_test.dart';
import 'package:plugin_platform_interface/plugin_platform_interface.dart';
import 'package:zx_camera/zx_camera_pigeon.dart';
import 'package:zx_camera/zx_camera_platform_interface.dart';

class MockZxCameraPlatform
    with MockPlatformInterfaceMixin
    implements ZxCameraPlatform {
  @override
  Future<String?> getPlatformVersion() => Future.value('42');
}

void main() {
  final initialPlatform = ZxCameraPlatform.instance;

  test('PigeonZxCamera is the default instance', () {
    expect(initialPlatform, isInstanceOf<PigeonZxCamera>());
  });

  test('getPlatformVersion', () async {
    ZxCameraPlatform.instance = MockZxCameraPlatform();

    expect(await ZxCameraPlatform.instance.getPlatformVersion(), '42');
  });
}
