import 'dart:async';

import 'package:flutter/foundation.dart' show kIsWeb;
import 'package:flutter_riverpod/flutter_riverpod.dart';
import 'package:flutter_zxing/scanner.dart' show ScannerIconData;
import 'package:material_ui/material_ui.dart';

import '../../app/l10n.dart';
import '../../platform/capabilities.dart';
import '../../platform/location.dart';
import '../../platform/permissions.dart';
import '../../ui/icons.dart';
import '../../ui/surfaces.dart';
import '../../ui/theme.dart';
import '../../ui/tokens.dart';
import 'privacy.dart';
import 'settings_scaffold.dart';

/// Settings › Privacy and lock › Access (board ZxsSettingsPrivacy): what
/// the system lets the app use (the camera, the photo library, the
/// location), read without asking, with the way to the system's settings
/// where they are changed. Read again when the app comes back, as the
/// user may have changed them there.
class AccessSection extends ConsumerStatefulWidget {
  const AccessSection({super.key});

  @override
  ConsumerState<AccessSection> createState() => _AccessSectionState();
}

class _AccessSectionState extends ConsumerState<AccessSection> {
  late final AppLifecycleListener _life;

  /// Whether the permissions have been read once.
  bool _known = false;
  Permit? _camera;
  Permit? _photos;
  LocationAccess? _location;

  @override
  void initState() {
    super.initState();
    _life = AppLifecycleListener(onResume: () => unawaited(_read()));
    unawaited(_read());
  }

  @override
  void dispose() {
    _life.dispose();
    super.dispose();
  }

  Future<void> _read() async {
    final Permissions permissions = ref.read(permissionsProvider);
    final (Permit? camera, Permit? photos, LocationAccess location) = await (
      permissions.camera(),
      permissions.photos(),
      ref.read(locationProvider).access(),
    ).wait;
    if (!mounted) {
      return;
    }
    setState(() {
      _known = true;
      _camera = camera;
      _photos = photos;
      _location = location;
    });
  }

  @override
  Widget build(BuildContext context) {
    // Turning Save the place on asks for the location.
    ref.listen(
      privacyProvider.select((PrivacySettings s) => s.place),
      (bool? was, bool now) => unawaited(_read()),
    );
    final AppLocalizations l10n = context.l10n;
    final Capabilities capabilities = ref.watch(capabilitiesProvider);
    final Permissions permissions = ref.watch(permissionsProvider);
    final Location location = ref.watch(locationProvider);
    final Permit? place = switch (_location) {
      LocationAccess.allowed => Permit.allowed,
      LocationAccess.denied => Permit.notAsked,
      LocationAccess.deniedForever => Permit.notAllowed,
      LocationAccess.serviceOff => Permit.serviceOff,
      LocationAccess.unavailable || null => null,
    };
    final Permit? photos = capabilities.canPickPhotos ? _photos : null;
    final List<Widget> rows = <Widget>[
      if (_camera case final Permit camera)
        _AccessRow(
          icon: ZxIcons.camera,
          title: l10n.accessCamera,
          detail: kIsWeb ? l10n.accessInBrowser : null,
          permit: camera,
          onOpen: capabilities.canOpenCameraSettings
              ? capabilities.openCameraSettings
              : null,
        ),
      if (photos != null)
        _AccessRow(
          icon: ZxIcons.photo,
          title: l10n.accessPhotos,
          detail: photos == Permit.notNeeded
              ? l10n.accessPhotosPicker
              : l10n.accessPhotosSave,
          permit: photos,
          onOpen: permissions.canOpenPhotoSettings
              ? permissions.openPhotoSettings
              : null,
        ),
      if (place != null)
        _AccessRow(
          icon: ZxIcons.pin,
          title: l10n.accessLocation,
          detail: l10n.accessLocationDetail,
          permit: place,
          onOpen: location.canOpenSettings
              ? () => location.openSettings(_location!)
              : null,
        ),
    ];
    if (!_known || rows.isEmpty) {
      return const SizedBox.shrink();
    }
    return Column(
      crossAxisAlignment: CrossAxisAlignment.stretch,
      children: <Widget>[
        ZxSectionLabel(l10n.accessSection),
        const SizedBox(height: space2),
        ZxGroup(children: rows),
      ],
    );
  }
}

/// One permission: its name, how far it is allowed, and, where the system
/// has a page for it, a tap to that page.
class _AccessRow extends StatelessWidget {
  const _AccessRow({
    required this.icon,
    required this.title,
    required this.permit,
    required this.onOpen,
    this.detail,
  });

  final ScannerIconData icon;
  final String title;
  final String? detail;
  final Permit permit;

  /// Opens the system's settings; `null` where it has none.
  final Future<void> Function()? onOpen;

  @override
  Widget build(BuildContext context) {
    final ZxTheme zx = ZxTheme.of(context);
    final AppLocalizations l10n = context.l10n;
    final String value = switch (permit) {
      Permit.allowed => l10n.accessAllowed,
      Permit.notAsked => l10n.accessNotAsked,
      Permit.notAllowed => l10n.accessNotAllowed,
      Permit.serviceOff => l10n.accessServiceOff,
      Permit.notNeeded => l10n.accessNotNeeded,
    };
    // Not asked yet: the system asks when the app needs it, and its
    // settings have nothing to change until then.
    final bool opens =
        onOpen != null &&
        permit != Permit.notAsked &&
        permit != Permit.notNeeded;
    return ZxRow(
      leading: ZxIconTile(icon),
      title: title,
      detail: detail,
      trailing: Row(
        mainAxisSize: MainAxisSize.min,
        children: <Widget>[
          Flexible(
            child: Text(
              value,
              maxLines: 1,
              overflow: TextOverflow.ellipsis,
              style: zx.text.row.copyWith(color: zx.colors.inkMuted),
            ),
          ),
          if (opens) ...<Widget>[
            const SizedBox(width: space1),
            const ExternalMark(),
          ],
        ],
      ),
      onTap: opens ? () => unawaited(onOpen!()) : null,
    );
  }
}
