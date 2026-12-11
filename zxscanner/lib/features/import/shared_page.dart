import 'dart:async';

import 'package:flutter_riverpod/flutter_riverpod.dart';
import 'package:go_router/go_router.dart';
import 'package:material_ui/material_ui.dart';

import '../../app/routes.dart';
import '../../platform/shared_files.dart';
import 'import_models.dart';
import 'import_session.dart';
import 'import_start.dart';

/// Where the app lands after a share to it or an "Open with" (the web app's
/// share target, `zxscanner://shared` elsewhere): takes what was shared and
/// reads it like any import, in place of this page; with nothing shared,
/// the camera.
class SharedPage extends ConsumerStatefulWidget {
  const SharedPage({super.key});

  @override
  ConsumerState<SharedPage> createState() => _SharedPageState();
}

class _SharedPageState extends ConsumerState<SharedPage> {
  @override
  void initState() {
    super.initState();
    unawaited(_take());
  }

  Future<void> _take() async {
    final List<ImportFile> files = await ref.read(sharedFilesProvider)();
    if (!mounted) {
      return;
    }
    if (files.isEmpty) {
      context.go(AppSection.scan.path);
      return;
    }
    unawaited(
      ref
          .read(importSessionProvider.notifier)
          .start(files, importLabels(context)),
    );
    context.go(importPath);
  }

  @override
  Widget build(BuildContext context) =>
      const Center(child: CircularProgressIndicator());
}
