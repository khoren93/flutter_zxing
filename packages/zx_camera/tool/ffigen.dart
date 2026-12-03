// Generates lib/src/ffi/bindings.g.dart from src/zxc.h. After editing it, run,
// in tool/,
//   dart run ffigen.dart
import 'dart:io';

import 'package:ffigen/ffigen.dart';

// Short, and calling nobody back: see src/zxc.h.
const _leaf = {
  'zxc_now',
  'zxc_free',
  'zxc_platform_functions',
  'zxc_camera_get_stats',
  'zxc_task_set_max_rate',
  'zxc_task_send',
  'zxc_task_get_stats',
  'zxc_task_take_result',
  'zxc_task_expect_isolate',
  'zxc_task_attach',
  'zxc_task_take_frame',
  'zxc_task_add_lost',
  'zxc_crop',
};

const _finalizers = {
  'zxc_free',
  'zxc_camera_release',
  'zxc_task_release',
  'zxc_task_detach',
  'zxc_converter_free',
};

Future<void> main() async {
  final root = Platform.script.resolve('../');
  await FfiGenerator(
    input: Input(
      entryPoints: [root.resolve('src/zxc.h')],
      include: (header) => header.path.startsWith(root.resolve('src/').path),
      appendCompilerOptions: true,
      compilerOptions: ['-I${root.resolve('src/include').toFilePath()}'],
    ),
    output: Output(
      dart: DartOutput(path: root.resolve('lib/src/ffi/bindings.g.dart')),
      style: const NativeExternalBindings(),
      commentType: const CommentType(CommentStyle.any, CommentLength.full),
      preamble: '// ignore_for_file: type=lint, public_member_api_docs',
    ),
    visitors: [
      Visitor(
        func: (node) {
          node.isIncluded = node.name.startsWith('zxc_');
          node.isLeaf = _leaf.contains(node.name);
          node.exposeSymbolAddress = _finalizers.contains(node.name);
        },
        struct: (node) => node.isIncluded = node.name.startsWith('zxc_'),
        unnamedEnumConstant: (node) =>
            node.isIncluded = node.name.startsWith('ZXC_'),
        macroConstant: (node) => node.isIncluded = node.name.startsWith('ZXC_'),
      ),
    ],
  ).generate();
}
