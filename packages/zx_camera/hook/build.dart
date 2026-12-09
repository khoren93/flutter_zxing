// Builds the core, src/zxc*.c, for the platform the app is built for, and for
// the computer that runs `flutter test`.
import 'package:code_assets/code_assets.dart';
import 'package:hooks/hooks.dart';
import 'package:native_toolchain_c/native_toolchain_c.dart';

void main(List<String> args) async {
  await build(args, (input, output) async {
    if (!input.config.buildCodeAssets) {
      return;
    }
    final os = input.config.code.targetOS;
    final windows = os == OS.windows;
    final apple = os == OS.iOS || os == OS.macOS;
    final builder = CBuilder.library(
      name: 'zxc',
      assetName: 'src/ffi/bindings.g.dart',
      sources: [
        if (os == OS.android) 'src/zxc_android.c',
        'src/zxc_apple.c',
        'src/zxc_camera.c',
        'src/zxc_image.c',
        'src/zxc_os.c',
        'src/zxc_task.c',
      ],
      includes: const ['src/include'],
      std: 'c11',
      flags: [
        if (!windows) '-fvisibility=hidden',
        // Pages of 16 KB, as Android 15 can have them.
        if (os == OS.android) '-Wl,-z,max-page-size=16384',
        if (apple) ...[
          '-Wl,-dead_strip',
          '-framework',
          'CoreFoundation',
          '-framework',
          'CoreVideo',
        ] else if (!windows) ...[
          '-ffunction-sections',
          '-Wl,--gc-sections',
        ],
      ],
      libraries: [if (os == OS.linux) 'pthread'],
    );
    try {
      await builder.run(input: input, output: output);
      // ignore: avoid_catching_errors, the type of it is not exported
    } on Error catch (error, stackTrace) {
      if (!'$error'.contains('No compiler configured')) rethrow;
      throw BuildError(
        message: noCompiler(os, input.config.code.targetArchitecture),
        wrappedException: error,
        wrappedTrace: stackTrace,
      );
    }
    // Those that are in none of `includes`.
    output.dependencies.addAll([
      for (final header in const ['zxc.h', 'zxc_internal.h', 'zxc_os.h'])
        input.packageRoot.resolve('src/$header'),
    ]);
  });
}

/// What to do when there is no C compiler for [os] here: `flutter test` builds
/// the core for this computer, which a machine set up for Android or the web
/// alone may have no compiler for.
String noCompiler(OS os, Architecture architecture) {
  final install = switch (os) {
    OS.macOS ||
    OS.iOS => 'Xcode, or its command line tools: xcode-select --install',
    OS.windows => 'Visual Studio with "Desktop development with C++"',
    OS.android => 'the Android NDK, which Flutter installs when it builds',
    _ => 'clang or gcc, such as: sudo apt install clang',
  };
  return 'zx_camera: no C compiler for ${os.name} ($architecture) on this '
      'computer. The package compiles its core, a few C files, for the app, '
      'and for this computer when tests run. Install $install. '
      'See https://khoren.dev/flutter_zxing/zx_camera/guide/setting-up';
}
