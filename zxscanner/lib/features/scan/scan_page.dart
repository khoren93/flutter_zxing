import 'package:flutter_riverpod/flutter_riverpod.dart';
import 'package:material_ui/material_ui.dart';

import '../../app/shell.dart';
import '../../platform/capabilities.dart';

/// The camera on phones and tablets; drop, paste, files, screen area and the
/// webcam on desktops and the web. Built in C1.
class ScanPage extends ConsumerWidget {
  const ScanPage({super.key});

  @override
  Widget build(BuildContext context, WidgetRef ref) {
    final Capabilities capabilities = ref.watch(capabilitiesProvider);
    return Scaffold(
      appBar: AppBar(
        title: const Text('Scan'),
        actions: sectionActions(context),
      ),
      body: Center(
        child: Text(
          capabilities.startsOnCamera
              ? 'Camera'
              : capabilities.canScanScreenArea
              ? 'Drop, paste, open files, screen area or webcam'
              : 'Drop, paste, open files or webcam',
        ),
      ),
    );
  }
}
