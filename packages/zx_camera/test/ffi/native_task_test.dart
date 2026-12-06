// What becomes of native processors, also of those that are refused. The
// example has one that works.
@TestOn('vm')
library;

import 'dart:ffi';

import 'package:ffi/ffi.dart';
import 'package:flutter_test/flutter_test.dart';
import 'package:zx_camera/ffi.dart';
import 'package:zx_camera/src/camera/camera.dart';
import 'package:zx_camera/src/ffi/bindings.g.dart';
import 'package:zx_camera/src/ffi/core_native.dart';
import 'package:zx_camera/testing.dart';
import 'package:zx_camera/zx_camera.dart';

import '../support/frames.dart';

/// A processor whose functions tell Dart that they were called.
final class _Processor {
  _Processor() {
    _destroy.keepIsolateAlive = false;
    _process.keepIsolateAlive = false;
    _pointer.ref
      ..abi_version = ZXC_ABI_VERSION
      ..struct_size = sizeOf<zxc_processor>()
      ..destroy = _destroy.nativeFunction
      ..process = _process.nativeFunction;
  }

  final Pointer<zxc_processor> _pointer = calloc();

  late final _destroy =
      NativeCallable<Void Function(Pointer<zxc_processor>)>.listener((
        Pointer<zxc_processor> self,
      ) {
        expect(self, _pointer);
        destroyed++;
      });

  late final _process =
      NativeCallable<
        Void Function(
          Pointer<zxc_processor>,
          Pointer<zxc_frame>,
          Pointer<zxc_context>,
        )
      >.listener(
        (
          Pointer<zxc_processor> self,
          Pointer<zxc_frame> frame,
          Pointer<zxc_context> context,
        ) => processed++,
      );

  int destroyed = 0;
  int processed = 0;

  zxc_processor get ref => _pointer.ref;

  Pointer<ZxcProcessor> get pointer => _pointer.cast();

  void free() {
    _destroy.close();
    _process.close();
    calloc.free(_pointer);
  }
}

void main() {
  TestWidgetsFlutterBinding.ensureInitialized();

  late ZxFakeCameras cameras;
  late ZxCamera camera;
  late _Processor processor;
  setUp(() async {
    cameras = ZxFakeCameras()..install();
    camera = ZxCamera();
    processor = _Processor();
    await camera.open();
  });
  tearDown(() {
    camera.dispose();
    cameras.uninstall();
    processor.free();
  });

  ZxFrameTask<int> add({double? maxRate}) => camera.addNativeProcessor(
    processor.pointer,
    decode: (result) => result.bytes.length,
    maxRate: maxRate,
  );

  Future<void> expectDestroyed() async {
    await until(() => processor.destroyed > 0);
    await aWhile();
    expect(processor.destroyed, 1);
    expect((cameraCore(camera) as CameraCoreImpl).tasks, isEmpty);
  }

  test('runs, and is destroyed when it is cancelled', () async {
    final task = add();
    await task.started;
    cameras.submit(grayFrame(1));
    await until(() => processor.processed == 1);
    expect(processor.destroyed, 0);
    await task.cancel();
    await task.done;
    await expectLater(task.results, emitsDone);
    await expectDestroyed();
    expect(task.stats.processed, 1);
  });

  test('is destroyed with the camera', () async {
    final task = add();
    camera.dispose();
    await task.done;
    await expectDestroyed();
  });

  test('takes no messages', () async {
    final task = add();
    expect(() => task.send(null), throwsUnsupportedError);
    await task.cancel();
    await expectDestroyed();
    // Nothing is sent to one that was cancelled, whatever it is.
    task.send(null);
  });

  test('is refused, if it is null', () {
    expect(
      () =>
          camera.addNativeProcessor(nullptr, decode: (result) => result.bytes),
      throwsArgumentError,
    );
  });

  test('is refused, if it is of another version', () async {
    processor.ref.abi_version = 99;
    expect(
      add,
      throwsA(
        isA<ZxCameraException>().having(
          (error) => error.code,
          'code',
          ZxCameraErrorCode.unsupported,
        ),
      ),
    );
    await expectDestroyed();
  });

  test('is refused, if it lacks functions', () async {
    processor.ref.process = nullptr;
    expect(add, throwsArgumentError);
    await expectDestroyed();
  });

  test('is refused, if the rate is none', () async {
    expect(() => add(maxRate: -1), throwsArgumentError);
    await expectDestroyed();
  });

  test('is refused, if the camera was disposed of', () async {
    camera.dispose();
    expect(add, throwsStateError);
    await expectDestroyed();
  });

  test('is refused by a camera that never had a task', () async {
    final unused = ZxCamera()..dispose();
    expect(
      () => unused.addNativeProcessor(
        processor.pointer,
        decode: (result) => result.bytes.length,
      ),
      throwsStateError,
    );
    await expectDestroyed();
  });

  test('is refused the second time, and goes on', () async {
    final task = add();
    expect(add, throwsArgumentError);
    await aWhile();
    expect(processor.destroyed, 0);
    cameras.submit(grayFrame(1));
    await until(() => processor.processed == 1);
    await task.cancel();
    await expectDestroyed();
  });
}
