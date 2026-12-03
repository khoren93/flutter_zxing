// Builds native/mean_brightness.c for the platform the app is built for.
import 'package:code_assets/code_assets.dart';
import 'package:hooks/hooks.dart';
import 'package:native_toolchain_c/native_toolchain_c.dart';

void main(List<String> args) async {
  await build(args, (input, output) async {
    if (!input.config.buildCodeAssets) {
      return;
    }
    await CBuilder.library(
      name: 'mean_brightness',
      assetName: 'native_brightness.dart',
      sources: const ['native/mean_brightness.c'],
      // An app of its own has a copy of zxc_processor.h.
      includes: const ['../src/include'],
      std: 'c11',
      flags: [
        if (input.config.code.targetOS == OS.android)
          '-Wl,-z,max-page-size=16384',
      ],
    ).run(input: input, output: output);
  });
}
