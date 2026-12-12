import 'dart:async';
import 'dart:typed_data';

import 'package:flutter_riverpod/flutter_riverpod.dart';
import 'package:go_router/go_router.dart';
import 'package:material_ui/material_ui.dart';

import '../../app/l10n.dart';
import '../../app/routes.dart';
import '../../platform/import_sources.dart';
import '../../platform/screen_area.dart';
import 'import_models.dart';
import 'import_session.dart';

/// The words an import saves with, in the language of [context].
ImportLabels importLabels(BuildContext context) {
  final AppLocalizations l10n = context.l10n;
  final MaterialLocalizations dates = MaterialLocalizations.of(context);
  final bool h24 = MediaQuery.alwaysUse24HourFormatOf(context);
  return ImportLabels(
    where: (FoundCode code) => code.part
        ? l10n.importPart(code.file)
        : code.page == null
        ? code.file
        : l10n.importWhere(code.file, code.page!),
    folder: (List<String> files) {
      if (files.length == 1) {
        return files.single;
      }
      final DateTime now = DateTime.now();
      return l10n.importFolderFiles(
        '${dates.formatMediumDate(now)}, '
        '${dates.formatTimeOfDay(TimeOfDay.fromDateTime(now), alwaysUse24HourFormat: h24)}',
      );
    },
  );
}

/// Reads [files] and opens the page of the import; nothing for none.
void startImport(BuildContext context, WidgetRef ref, List<ImportFile> files) {
  if (files.isEmpty || !context.mounted) {
    return;
  }
  unawaited(
    ref
        .read(importSessionProvider.notifier)
        .start(files, importLabels(context)),
  );
  final GoRouter router = GoRouter.of(context);
  if (router.state.uri.path != importPath) {
    unawaited(router.push(importPath));
  }
}

/// Reads the clipboard; says so when it holds nothing to read.
Future<void> pasteImport(BuildContext context, WidgetRef ref) async {
  final List<ImportFile> files = await ref
      .read(importSourcesProvider)
      .clipboard(context.l10n.importClipboard);
  if (!context.mounted) {
    return;
  }
  if (files.isEmpty) {
    showNotice(context, context.l10n.importClipboardEmpty);
    return;
  }
  startImport(context, ref, files);
}

/// Picks photos and reads them.
Future<void> photosImport(BuildContext context, WidgetRef ref) async {
  final List<ImportFile> files = await ref.read(importSourcesProvider).photos();
  if (context.mounted) {
    startImport(context, ref, files);
  }
}

/// Picks files and reads them.
Future<void> filesImport(BuildContext context, WidgetRef ref) async {
  final List<ImportFile> files = await ref.read(importSourcesProvider).files();
  if (context.mounted) {
    startImport(context, ref, files);
  }
}

/// Lets the user select an area of the screen and reads it; says so where
/// the system cannot select one.
Future<void> screenAreaImport(BuildContext context, WidgetRef ref) async {
  final String name = context.l10n.scanScreenArea;
  final Uint8List? picture;
  try {
    picture = await ref.read(screenAreaProvider).pick();
  } on ScreenAreaUnavailable {
    if (context.mounted) {
      showNotice(context, context.l10n.scanScreenAreaUnavailable);
    }
    return;
  }
  if (picture != null && context.mounted) {
    startImport(context, ref, <ImportFile>[
      ImportFile.data(name: name, kind: ImportKind.screen, bytes: picture),
    ]);
  }
}

/// A short message at the bottom of the window. On the form of a code,
/// which has no tab bar, it keeps clear of the Save and Export buttons.
void showNotice(BuildContext context, String text) {
  final GoRouter? router = GoRouter.maybeOf(context);
  final bool onForm =
      router != null &&
      hidesTabBar(router.routerDelegate.currentConfiguration.uri);
  final ScaffoldMessengerState? messenger = ScaffoldMessenger.maybeOf(context);
  messenger
    ?..hideCurrentSnackBar()
    ..showSnackBar(
      SnackBar(
        content: Text(text),
        behavior: SnackBarBehavior.floating,
        margin: onForm ? const EdgeInsets.fromLTRB(16, 0, 16, 72) : null,
      ),
    );
}
