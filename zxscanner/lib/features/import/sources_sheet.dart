import 'dart:async';

import 'package:flutter_riverpod/flutter_riverpod.dart';
import 'package:flutter_zxing/scanner.dart' show ScannerIconData;
import 'package:material_ui/material_ui.dart';

import '../../app/l10n.dart';
import '../../platform/capabilities.dart';
import '../../ui/icons.dart';
import '../../ui/surfaces.dart';
import '../../ui/theme.dart';
import '../../ui/tokens.dart';
import 'import_start.dart';

/// Where the codes are read from.
enum ImportSourceKind { photos, files, clipboard }

/// Opens the sheet of sources over the camera (board ZxsScanSources) and
/// reads the one chosen: photos, files or the clipboard. [context] and
/// [ref] are the page's, which outlives the sheet and the picker.
Future<void> showImportSources(BuildContext context, WidgetRef ref) async {
  final ImportSourceKind? source = await showModalBottomSheet<ImportSourceKind>(
    context: context,
    useRootNavigator: true,
    isScrollControlled: true,
    // The sheet draws its own grab handle.
    showDragHandle: false,
    backgroundColor: Colors.transparent,
    builder: (BuildContext context) => Theme(
      data: buildTheme(
        brightness: Brightness.dark,
        highContrast: ZxTheme.of(context).highContrast,
        accent: ZxTheme.of(context).accent,
        latin: usesLatinScript(Localizations.localeOf(context)),
      ),
      child: const ImportSourcesSheet(),
    ),
  );
  if (source == null || !context.mounted) {
    return;
  }
  await switch (source) {
    ImportSourceKind.photos => photosImport(context, ref),
    ImportSourceKind.files => filesImport(context, ref),
    ImportSourceKind.clipboard => pasteImport(context, ref),
  };
}

/// Whether the sources sheet should open as soon as Scan shows: Not now
/// on the camera step of onboarding asks for photos and files instead.
final NotifierProvider<SourcesRequestedNotifier, bool>
sourcesRequestedProvider = NotifierProvider<SourcesRequestedNotifier, bool>(
  SourcesRequestedNotifier.new,
);

/// Holds whether the sources sheet is asked for.
class SourcesRequestedNotifier extends Notifier<bool> {
  @override
  bool build() => false;

  /// Asks for the sheet.
  void request() => state = true;

  /// The sheet was opened: returns whether it was asked for.
  bool take() {
    final bool asked = state;
    state = false;
    return asked;
  }
}

/// The sources, each a row; a tap closes the sheet with its source.
class ImportSourcesSheet extends ConsumerWidget {
  const ImportSourcesSheet({super.key});

  @override
  Widget build(BuildContext context, WidgetRef ref) {
    final ZxTheme zx = ZxTheme.of(context);
    final ZxColors c = zx.colors;
    final AppLocalizations l10n = context.l10n;
    final bool photos = ref.watch(capabilitiesProvider).canPickPhotos;
    void pick(ImportSourceKind source) => Navigator.of(context).pop(source);

    return Container(
      decoration: BoxDecoration(
        color: c.surface,
        borderRadius: const BorderRadius.vertical(
          top: Radius.circular(radiusSheet),
        ),
      ),
      padding: EdgeInsets.fromLTRB(
        20,
        12,
        20,
        20 + MediaQuery.viewPaddingOf(context).bottom,
      ),
      child: Column(
        mainAxisSize: MainAxisSize.min,
        crossAxisAlignment: CrossAxisAlignment.stretch,
        children: <Widget>[
          Center(
            child: Container(
              width: 40,
              height: 5,
              decoration: ShapeDecoration(
                color: c.line,
                shape: const StadiumBorder(),
              ),
            ),
          ),
          const SizedBox(height: space4),
          Semantics(
            container: true,
            header: true,
            child: Text(
              l10n.importReadFrom,
              style: zx.text.title.copyWith(color: c.ink),
            ),
          ),
          const SizedBox(height: space4),
          if (photos) ...<Widget>[
            _Source(
              icon: ZxIcons.image,
              title: l10n.importPhotos,
              detail: l10n.importPhotosDetail,
              onTap: () => pick(ImportSourceKind.photos),
            ),
            const SizedBox(height: 10),
          ],
          _Source(
            icon: ZxIcons.file,
            title: l10n.importFiles,
            detail: l10n.importFilesDetail,
            onTap: () => pick(ImportSourceKind.files),
          ),
          const SizedBox(height: 10),
          _Source(
            icon: ZxIcons.paste,
            title: l10n.importClipboard,
            detail: l10n.importClipboardDetail,
            onTap: () => pick(ImportSourceKind.clipboard),
          ),
          const SizedBox(height: space4),
          Padding(
            padding: const EdgeInsets.symmetric(horizontal: space1),
            child: Text(
              l10n.importDropHint,
              style: zx.text.rowDetail.copyWith(color: c.inkMuted),
            ),
          ),
        ],
      ),
    );
  }
}

class _Source extends StatelessWidget {
  const _Source({
    required this.icon,
    required this.title,
    required this.detail,
    required this.onTap,
  });

  final ScannerIconData icon;
  final String title;
  final String detail;
  final VoidCallback onTap;

  @override
  Widget build(BuildContext context) => ZxGroup(
    children: <Widget>[
      ZxRow(
        leading: ZxIconTile(icon, tone: ZxTileTone.brand),
        title: title,
        detail: detail,
        chevron: true,
        onTap: onTap,
      ),
    ],
  );
}
