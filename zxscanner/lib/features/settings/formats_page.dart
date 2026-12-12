import 'package:flutter_riverpod/flutter_riverpod.dart';
import 'package:flutter_zxing/scanner.dart' show BarcodeFormat;
import 'package:material_ui/material_ui.dart';

import '../../app/l10n.dart';
import '../../ui/controls.dart';
import '../../ui/icons.dart';
import '../../ui/surfaces.dart';
import '../../ui/theme.dart';
import '../../ui/tokens.dart';
import '../scan/code_formats.dart';
import 'settings_scaffold.dart';

/// Settings › Codes to read (board ZxsSettingsFormats): every kind, or
/// only the chosen ones, and light and mirrored codes. Only the camera and
/// the webcam follow it: photos and files always try every kind.
class FormatsPage extends ConsumerWidget {
  const FormatsPage({super.key});

  @override
  Widget build(BuildContext context, WidgetRef ref) {
    final AppLocalizations l10n = context.l10n;
    final ZxTheme zx = ZxTheme.of(context);
    final ReadFormats formats = ref.watch(readFormatsProvider);
    final ReadFormatsNotifier notifier = ref.read(readFormatsProvider.notifier);
    return SettingsScaffold(
      title: l10n.settingsCodesToRead,
      gap: 10,
      children: <Widget>[
        ZxSegmented<bool>(
          expand: true,
          semanticLabel: l10n.settingsFormatsWhich,
          segments: <ZxSegment<bool>>[
            ZxSegment<bool>(true, l10n.settingsFormatsAll),
            ZxSegment<bool>(false, l10n.settingsFormatsOnly),
          ],
          value: formats.all,
          onChanged: notifier.readAll,
        ),
        Padding(
          padding: const EdgeInsets.symmetric(horizontal: space1),
          child: Text(
            l10n.settingsFormatsTotal(
              formats.families.length,
              CodeFamily.formatCount(formats.families),
            ),
            key: const ValueKey<String>('formats-total'),
            style: zx.text.rowDetail.copyWith(color: zx.colors.inkMuted),
          ),
        ),
        _Families(
          label: l10n.settingsFormats2d,
          families: CodeFamily.matrix,
          formats: formats,
        ),
        _Families(
          label: l10n.settingsFormats1d,
          families: CodeFamily.linear,
          formats: formats,
        ),
        ZxSectionLabel(l10n.settingsFormatsAlso),
        ZxGroup(
          children: <Widget>[
            SettingsSwitchRow(
              title: l10n.settingsFormatsInverted,
              detail: l10n.settingsFormatsInvertedDetail,
              value: formats.inverted,
              onChanged: notifier.setInverted,
            ),
            SettingsSwitchRow(
              title: l10n.settingsFormatsMirrored,
              detail: l10n.settingsFormatsMirroredDetail,
              value: formats.mirrored,
              onChanged: notifier.setMirrored,
            ),
          ],
        ),
        SettingsNote(icon: ZxIcons.info, child: Text(l10n.settingsFormatsNote)),
      ],
    );
  }
}

/// The chips of the 2D codes or of the barcodes, with how many are read,
/// and under them what the families of several formats include.
class _Families extends ConsumerWidget {
  const _Families({
    required this.label,
    required this.families,
    required this.formats,
  });

  final String label;
  final List<CodeFamily> families;
  final ReadFormats formats;

  @override
  Widget build(BuildContext context, WidgetRef ref) {
    final ZxTheme zx = ZxTheme.of(context);
    final Set<CodeFamily> on = formats.families;
    final int count = families.where(on.contains).length;
    return Column(
      crossAxisAlignment: CrossAxisAlignment.stretch,
      children: <Widget>[
        Row(
          children: <Widget>[
            Expanded(child: ZxSectionLabel(label)),
            Padding(
              padding: const EdgeInsets.only(right: space1, top: space2),
              child: Text(
                context.l10n.settingsCodesSome(count, families.length),
                style: zx.text.rowDetail.copyWith(color: zx.colors.inkMuted),
              ),
            ),
          ],
        ),
        const SizedBox(height: space1),
        Wrap(
          spacing: space2,
          runSpacing: space2,
          children: <Widget>[
            for (final CodeFamily f in families)
              ZxChip(
                label: f.label,
                selected: on.contains(f),
                checkWhenSelected: true,
                onTap: () => _toggle(ref, f),
              ),
          ],
        ),
        const SizedBox(height: space2),
        for (final CodeFamily f in families)
          if (f.includes.length > 1)
            Padding(
              padding: const EdgeInsets.fromLTRB(space1, 2, space1, 2),
              child: Text.rich(
                TextSpan(
                  children: <InlineSpan>[
                    TextSpan(
                      text: f.label,
                      style: TextStyle(
                        fontWeight: FontWeight.w600,
                        color: zx.colors.ink,
                      ),
                    ),
                    TextSpan(
                      text:
                          ': ${<String>[for (final BarcodeFormat v in f.includes) v.displayName].join(', ')}',
                    ),
                  ],
                ),
                key: ValueKey<String>('formats-includes-${f.name}'),
                style: zx.text.rowDetail.copyWith(color: zx.colors.inkMuted),
              ),
            ),
      ],
    );
  }

  /// With every kind read, a tap on one leaves it out: the choice starts
  /// from all of them.
  void _toggle(WidgetRef ref, CodeFamily family) {
    final ReadFormatsNotifier notifier = ref.read(readFormatsProvider.notifier);
    if (formats.all) {
      notifier.readAllExcept(family);
    } else {
      notifier.toggle(family);
    }
  }
}
