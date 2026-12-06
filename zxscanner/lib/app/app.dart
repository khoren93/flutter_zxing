import 'package:flutter_riverpod/flutter_riverpod.dart';
import 'package:go_router/go_router.dart';
import 'package:material_ui/material_ui.dart';

import 'router.dart';

/// The mint of the mark. The full theme comes from the canvas tokens in C0-03.
const Color _mint = Color(0xFF2EE6B5);

/// The app: theme and routes.
class ZxScannerApp extends ConsumerWidget {
  const ZxScannerApp({super.key});

  @override
  Widget build(BuildContext context, WidgetRef ref) {
    final GoRouter router = ref.watch(routerProvider);
    return MaterialApp.router(
      title: 'ZXScanner',
      debugShowCheckedModeBanner: false,
      theme: ThemeData(colorSchemeSeed: _mint),
      darkTheme: ThemeData(colorSchemeSeed: _mint, brightness: Brightness.dark),
      routerConfig: router,
    );
  }
}
