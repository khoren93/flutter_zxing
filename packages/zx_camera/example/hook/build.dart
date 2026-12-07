// Builds the example's native code for the platform the app is built for:
// native/mean_brightness.c, and native/works.c that the comparison runs.
import 'package:code_assets/code_assets.dart';
import 'package:hooks/hooks.dart';
import 'package:native_toolchain_c/native_toolchain_c.dart';

void main(List<String> args) async {
  await build(args, (input, output) async {
    if (!input.config.buildCodeAssets) {
      return;
    }
    final flags = [
      if (input.config.code.targetOS == OS.android)
        '-Wl,-z,max-page-size=16384',
    ];
    await CBuilder.library(
      name: 'mean_brightness',
      assetName: 'native_brightness.dart',
      sources: const ['native/mean_brightness.c'],
      // An app of its own has a copy of zxc_processor.h.
      includes: const ['../src/include'],
      std: 'c11',
      flags: flags,
    ).run(input: input, output: output);
    await CBuilder.library(
      name: 'works',
      assetName: 'src/native/works_native.dart',
      sources: const ['native/works.c'],
      includes: const ['../src/include', 'native'],
      std: 'c11',
      flags: flags,
    ).run(input: input, output: output);
  });
}
