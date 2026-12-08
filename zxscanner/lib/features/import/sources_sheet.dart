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

/// Opens the sheet of sources over the camera (board ZxsScanSources):
/// photos, files and the clipboard.
Future<void> showImportSources(BuildContext context) =>
    showModalBottomSheet<void>(
      context: context,
      useRootNavigator: true,
      isScrollControlled: true,
      backgroundColor: Colors.transparent,
      builder: (BuildContext context) => Theme(
        data: buildTheme(
          brightness: Brightness.dark,
          highContrast: ZxTheme.of(context).highContrast,
          latin: usesLatinScript(Localizations.localeOf(context)),
        ),
        child: const ImportSourcesSheet(),
      ),
    );

/// The sources, each a row; the sheet closes before the picker opens.
class ImportSourcesSheet extends ConsumerWidget {
  const ImportSourcesSheet({super.key});

  @override
  Widget build(BuildContext context, WidgetRef ref) {
    final ZxTheme zx = ZxTheme.of(context);
    final ZxColors c = zx.colors;
    final AppLocalizations l10n = context.l10n;
    final bool photos = ref.watch(capabilitiesProvider).canPickPhotos;
    // The page under the sheet, which stays when the sheet closes.
    final NavigatorState root = Navigator.of(context);
    void pick(Future<void> Function(BuildContext, WidgetRef) source) {
      final BuildContext page = root.context;
      root.pop();
      unawaited(source(page, ref));
    }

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
              onTap: () => pick(photosImport),
            ),
            const SizedBox(height: 10),
          ],
          _Source(
            icon: ZxIcons.file,
            title: l10n.importFiles,
            detail: l10n.importFilesDetail,
            onTap: () => pick(filesImport),
          ),
          const SizedBox(height: 10),
          _Source(
            icon: ZxIcons.paste,
            title: l10n.importClipboard,
            detail: l10n.importClipboardDetail,
            onTap: () => pick(pasteImport),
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
