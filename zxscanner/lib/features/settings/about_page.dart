import 'dart:async';

import 'package:flutter_riverpod/flutter_riverpod.dart';
import 'package:flutter_zxing/scanner.dart';
import 'package:go_router/go_router.dart';
import 'package:material_ui/material_ui.dart';

import '../../app/l10n.dart';
import '../../app/routes.dart';
import '../../app/store_links.dart';
import '../../app/version.dart';
import '../../platform/system_actions.dart';
import '../../ui/icons.dart';
import '../../ui/mark.dart';
import '../../ui/surfaces.dart';
import '../../ui/tappable.dart';
import '../../ui/theme.dart';
import '../../ui/tokens.dart';
import 'settings_scaffold.dart';

/// The app's privacy policy. It lives with the source code until the
/// project's site publishes it.
final Uri privacyPolicyUrl = Uri.parse(
  'https://github.com/khoren93/flutter_zxing/blob/main/zxscanner/PRIVACY_POLICY.md',
);

/// Settings › About (board ZxsSettingsAbout): the mark, the version, what
/// the app is, what it is made with, the source code with its licence,
/// what is new, a rating in the store the app came from, a word to a
/// friend, the privacy policy and the licences of what it uses.
class AboutPage extends ConsumerWidget {
  const AboutPage({super.key});

  @override
  Widget build(BuildContext context, WidgetRef ref) {
    final AppLocalizations l10n = context.l10n;
    final ZxTheme zx = ZxTheme.of(context);
    final ZxColors c = zx.colors;
    final SystemActions system = ref.read(systemActionsProvider);
    return SettingsScaffold(
      title: l10n.settingsAboutApp,
      gap: 14,
      children: <Widget>[
        Padding(
          padding: const EdgeInsets.symmetric(horizontal: space3),
          child: Column(
            children: <Widget>[
              const ZxMark(size: 88),
              const SizedBox(height: space2),
              // One word: with large text it shrinks to fit, not breaks.
              FittedBox(
                fit: BoxFit.scaleDown,
                child: Text(
                  'ZXScanner',
                  style: zx.text.largeTitle.copyWith(color: c.ink),
                ),
              ),
              Text(
                '$appVersion ($appBuild)',
                style: zx.text.mono.copyWith(color: c.inkMuted),
              ),
              const SizedBox(height: space1),
              Text(
                l10n.settingsAboutDescription,
                textAlign: TextAlign.center,
                style: zx.text.body.copyWith(color: c.inkMuted),
              ),
            ],
          ),
        ),
        _MadeWith(onTap: () => unawaited(system.openLink(flutterZxingUrl))),
        ZxGroup(
          children: <Widget>[
            ZxRow(
              leading: const ZxIconTile(ZxIcons.code),
              title: l10n.settingsSourceCode,
              detail: l10n.settingsSourceCodeDetail,
              trailing: const ExternalMark(),
              onTap: () => unawaited(system.openLink(sourceCodeUrl)),
            ),
            ZxRow(
              leading: const ZxIconTile(ZxIcons.newIcon),
              title: l10n.settingsWhatsNew,
              chevron: true,
              onTap: () => unawaited(context.push(settingsWhatsNewPath)),
            ),
            ZxRow(
              leading: const ZxIconTile(ZxIcons.star),
              title: l10n.settingsRate,
              trailing: const ExternalMark(),
              onTap: () => unawaited(system.openLink(rateUrl())),
            ),
            ZxRow(
              leading: const ZxIconTile(ZxIcons.share),
              title: l10n.settingsTellFriend,
              chevron: true,
              onTap: () => unawaited(
                system.share(l10n.settingsTellFriendText('$sourceCodeUrl')),
              ),
            ),
            ZxRow(
              leading: const ZxIconTile(ZxIcons.shield),
              title: l10n.settingsPrivacyPolicy,
              detail: l10n.settingsPrivacyPolicyDetail,
              trailing: const ExternalMark(),
              onTap: () => unawaited(system.openLink(privacyPolicyUrl)),
            ),
            ZxRow(
              leading: const ZxIconTile(ZxIcons.book),
              title: l10n.settingsLicences,
              chevron: true,
              onTap: () => showLicensePage(
                context: context,
                applicationName: 'ZXScanner',
                applicationVersion: '$appVersion ($appBuild)',
                applicationIcon: const Padding(
                  padding: EdgeInsets.all(space3),
                  child: ZxMark(size: 56),
                ),
              ),
            ),
          ],
        ),
      ],
    );
  }
}

/// "Made with flutter_zxing", set apart on a soft accent ground.
class _MadeWith extends StatelessWidget {
  const _MadeWith({required this.onTap});

  final VoidCallback onTap;

  @override
  Widget build(BuildContext context) {
    final ZxTheme zx = ZxTheme.of(context);
    final ZxColors c = zx.colors;
    final AppLocalizations l10n = context.l10n;
    return Tappable(
      onTap: onTap,
      semanticLabel: l10n.settingsMadeWith,
      focusRadius: BorderRadius.circular(radiusLg),
      builder: (BuildContext context, TapState state) => PressFade(
        state: state,
        child: Container(
          padding: const EdgeInsets.all(space3),
          decoration: ShapeDecoration(
            color: c.lockSoft,
            shape: RoundedRectangleBorder(
              borderRadius: BorderRadius.circular(radiusLg),
            ),
          ),
          child: Row(
            children: <Widget>[
              Container(
                width: 40,
                height: 40,
                alignment: Alignment.center,
                decoration: ShapeDecoration(
                  color: c.raised,
                  shape: RoundedRectangleBorder(
                    borderRadius: BorderRadius.circular(12),
                  ),
                ),
                child: ScannerIcon(ZxIcons.heart, size: 22, color: c.lockInk),
              ),
              const SizedBox(width: space3),
              Expanded(
                child: Column(
                  crossAxisAlignment: CrossAxisAlignment.start,
                  children: <Widget>[
                    Text(
                      l10n.settingsMadeWith,
                      style: zx.text.row.copyWith(
                        color: c.ink,
                        fontWeight: FontWeight.w600,
                      ),
                    ),
                    Text(
                      l10n.settingsMadeWithAbout,
                      style: zx.text.rowDetail.copyWith(color: c.inkMuted),
                    ),
                  ],
                ),
              ),
              const SizedBox(width: space2),
              ScannerIcon(ZxIcons.open, size: 18, color: c.ink),
            ],
          ),
        ),
      ),
    );
  }
}
