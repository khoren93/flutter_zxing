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
    await CBuilder.library(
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
    ).run(input: input, output: output);
    // Those that are in none of `includes`.
    output.dependencies.addAll([
      for (final header in const ['zxc.h', 'zxc_internal.h', 'zxc_os.h'])
        input.packageRoot.resolve('src/$header'),
    ]);
  });
}
