import 'package:flutter_riverpod/flutter_riverpod.dart';
import 'package:flutter_zxing/scanner.dart';
import 'package:material_ui/material_ui.dart';

import '../../app/preferences.dart';
import '../../ui/buttons.dart';
import '../../ui/controls.dart';
import '../../ui/dropdown.dart';
import '../../ui/fields.dart';
import '../../ui/glass.dart';
import '../../ui/icons.dart';
import '../../ui/mark.dart';
import '../../ui/surfaces.dart';
import '../../ui/theme.dart';
import '../../ui/tokens.dart';

/// Every component of the app on one page, to check it against the canvas.
/// Only in debug builds, opened from Settings.
class ComponentsPage extends ConsumerStatefulWidget {
  const ComponentsPage({super.key});

  @override
  ConsumerState<ComponentsPage> createState() => _ComponentsPageState();
}

class _ComponentsPageState extends ConsumerState<ComponentsPage> {
  bool _switch = true;
  bool _check = true;
  String _segment = 'all';
  final Set<String> _chips = <String>{'Links'};
  String _format = 'png';
  String? _folder;
  String _language = 'System';

  static const List<ZxDropdownItem<String>> _formats = <ZxDropdownItem<String>>[
    ZxDropdownItem<String>(
      'png',
      'PNG',
      detail: 'Picture',
      icon: ZxIcons.photo,
    ),
    ZxDropdownItem<String>('svg', 'SVG', detail: 'Vector', icon: ZxIcons.file),
    ZxDropdownItem<String>('pdf', 'PDF', detail: 'Print', icon: ZxIcons.book),
  ];

  static const List<String> _languages = <String>[
    'System',
    'English',
    'Deutsch',
    'Español',
    'Français',
    'Português',
    'Русский',
    'Հայերեն',
    '中文',
    '日本語',
  ];

  @override
  Widget build(BuildContext context) {
    final ZxTheme zx = ZxTheme.of(context);
    final ZxColors c = zx.colors;
    final ThemeMode mode = ref.watch(themeModeProvider);
    return Scaffold(
      appBar: AppBar(title: const Text('Components')),
      body: ListView(
        padding: const EdgeInsets.fromLTRB(20, 8, 20, 48),
        children: <Widget>[
          ZxSegmented<ThemeMode>(
            segments: const <ZxSegment<ThemeMode>>[
              ZxSegment<ThemeMode>(ThemeMode.system, 'System'),
              ZxSegment<ThemeMode>(ThemeMode.light, 'Light'),
              ZxSegment<ThemeMode>(ThemeMode.dark, 'Dark'),
            ],
            value: mode,
            onChanged: ref.read(themeModeProvider.notifier).choose,
          ),
          _section(context, 'Colours'),
          Wrap(
            spacing: 8,
            runSpacing: 8,
            children: <Widget>[
              for (final (String name, Color color) in <(String, Color)>[
                ('surface', c.surface),
                ('raised', c.raised),
                ('line', c.line),
                ('ink', c.ink),
                ('ink-muted', c.inkMuted),
                ('lock', zx.accent.fill),
                ('lock-ink', c.lockInk),
                ('lock-soft', c.lockSoft),
                ('signal-ink', c.signalInk),
                ('danger', c.danger),
                ('focus', c.focus),
                ('camera', cameraColor),
              ])
                _Swatch(name: name, color: color),
            ],
          ),
          _section(context, 'Type'),
          for (final (String name, TextStyle style) in <(String, TextStyle)>[
            ('largeTitle', zx.text.largeTitle),
            ('title', zx.text.title),
            ('heading', zx.text.heading),
            ('body', zx.text.body),
            ('row', zx.text.row),
            ('rowDetail', zx.text.rowDetail),
            ('label', zx.text.label),
            ('payload', zx.text.payload),
          ])
            Padding(
              padding: const EdgeInsets.only(bottom: 6),
              child: Text(
                name == 'payload'
                    ? 'https://zxing.dev/4012345678901'
                    : '$name · Kaffeehaus Lumen',
                style: style.copyWith(color: c.ink),
              ),
            ),
          Text(
            'CAPTION · QR CODE',
            style: zx.text.caption.copyWith(color: c.inkMuted),
          ),
          _section(context, 'Buttons'),
          Wrap(
            spacing: 12,
            runSpacing: 12,
            children: <Widget>[
              ZxButton(
                label: 'Open link',
                icon: ZxIcons.open,
                kind: ZxButtonKind.primary,
                large: true,
                onPressed: () {},
              ),
              ZxButton(label: 'Copy', icon: ZxIcons.copy, onPressed: () {}),
              ZxButton(
                label: 'Paste',
                icon: ZxIcons.paste,
                shortcut: '⌘V',
                onPressed: () {},
              ),
              ZxButton(
                label: 'Export',
                kind: ZxButtonKind.ink,
                onPressed: () {},
              ),
              ZxButton(
                label: 'Delete',
                icon: ZxIcons.trash,
                kind: ZxButtonKind.danger,
                onPressed: () {},
              ),
              ZxButton(
                label: 'Select',
                kind: ZxButtonKind.text,
                onPressed: () {},
              ),
              const ZxButton(label: 'Disabled', onPressed: null),
            ],
          ),
          const SizedBox(height: 12),
          Row(
            children: <Widget>[
              ZxIconButton(
                icon: ZxIcons.share,
                tooltip: 'Share',
                onPressed: () {},
              ),
              const SizedBox(width: 12),
              ZxIconButton(
                icon: ZxIcons.star,
                tooltip: 'Favourite',
                selected: true,
                onPressed: () {},
              ),
              const SizedBox(width: 12),
              ZxIconButton(
                icon: ZxIcons.more,
                tooltip: 'More',
                flat: true,
                onPressed: () {},
              ),
            ],
          ),
          _section(context, 'Rows'),
          ZxGroup(
            children: <Widget>[
              ZxRow(
                leading: const ZxIconTile(ZxIcons.sun),
                title: 'Appearance',
                trailing: ZxDropdown<ThemeMode>(
                  inline: true,
                  semanticLabel: 'Appearance',
                  value: mode,
                  items: const <ZxDropdownItem<ThemeMode>>[
                    ZxDropdownItem<ThemeMode>(ThemeMode.system, 'System'),
                    ZxDropdownItem<ThemeMode>(ThemeMode.light, 'Light'),
                    ZxDropdownItem<ThemeMode>(ThemeMode.dark, 'Dark'),
                  ],
                  onChanged: ref.read(themeModeProvider.notifier).choose,
                ),
              ),
              ZxRow(
                leading: const ZxIconTile(ZxIcons.globe),
                title: 'Language',
                trailing: ZxDropdown<String>(
                  inline: true,
                  semanticLabel: 'Language',
                  value: _language,
                  items: <ZxDropdownItem<String>>[
                    for (final String l in _languages)
                      ZxDropdownItem<String>(l, l),
                  ],
                  onChanged: (String v) => setState(() => _language = v),
                ),
              ),
              ZxRow(
                leading: const ZxIconTile(ZxIcons.shield),
                title: 'Check links',
                detail: 'Online · Google Safe Browsing',
                trailing: ZxSwitch(
                  value: _switch,
                  semanticLabel: 'Check links',
                  onChanged: (bool v) => setState(() => _switch = v),
                ),
              ),
              ZxRow(
                leading: const ZxIconTile(ZxIcons.folder),
                title: 'Folders',
                chevron: true,
                onTap: () {},
              ),
              ZxRow(
                leading: ZxCheck(value: _check),
                title: 'Studio 5G',
                detail: 'Wi-Fi · WPA2',
                onTap: () => setState(() => _check = !_check),
              ),
            ],
          ),
          const SizedBox(height: 12),
          ZxRow(
            leading: const ZxIconTile(ZxIcons.wifi, tone: ZxTileTone.brand),
            title: 'Wi-Fi network',
            detail: 'Name, password, security',
            chevron: true,
            onTap: () {},
          ),
          _section(context, 'Choices'),
          ZxSegmented<String>(
            segments: const <ZxSegment<String>>[
              ZxSegment<String>('all', 'All'),
              ZxSegment<String>('scanned', 'Scanned'),
              ZxSegment<String>('created', 'Created'),
            ],
            value: _segment,
            onChanged: (String v) => setState(() => _segment = v),
          ),
          const SizedBox(height: 12),
          Wrap(
            spacing: 8,
            runSpacing: 8,
            children: <Widget>[
              for (final (String label, int count) in <(String, int)>[
                ('Links', 42),
                ('Wi-Fi', 3),
                ('Products', 17),
                ('Contacts', 5),
              ])
                ZxChip(
                  label: label,
                  count: count,
                  selected: _chips.contains(label),
                  onTap: () => setState(
                    () => _chips.contains(label)
                        ? _chips.remove(label)
                        : _chips.add(label),
                  ),
                ),
            ],
          ),
          const SizedBox(height: 12),
          const Wrap(
            spacing: 8,
            runSpacing: 8,
            children: <Widget>[
              ZxTag('QR Code'),
              ZxTag('Created', tone: ZxTagTone.made),
              ZxTag('Safe', tone: ZxTagTone.ok),
              ZxTag('Check digit', tone: ZxTagTone.warn),
              ZxTag('Flagged', tone: ZxTagTone.danger),
              ZxRadio(value: true),
              ZxRadio(value: false),
            ],
          ),
          _section(context, 'Fields'),
          const ZxTextField(label: 'Network name', hint: 'Studio 5G'),
          const SizedBox(height: 12),
          const ZxTextField(
            label: 'Payload',
            hint: '4012345678901',
            mono: true,
            error: 'The check digit should be 1',
          ),
          const SizedBox(height: 12),
          const ZxSearchField(hint: 'Search History', clearLabel: 'Clear'),
          const SizedBox(height: 12),
          ZxDropdown<String>(
            semanticLabel: 'Format',
            value: _format,
            items: _formats,
            onChanged: (String v) => setState(() => _format = v),
          ),
          const SizedBox(height: 12),
          ZxDropdown<String>(
            semanticLabel: 'Folder',
            placeholder: 'Choose a folder',
            value: _folder,
            items: <ZxDropdownItem<String>>[
              for (final String f in <String>[
                'Inbox',
                'Work',
                'Home',
                'Travel',
                'Receipts',
                'Tickets',
                'Wi-Fi',
                'Events',
                'Archive',
                'Shared',
              ])
                ZxDropdownItem<String>(f, f, icon: ZxIcons.folder),
            ],
            onChanged: (String v) => setState(() => _folder = v),
          ),
          const SizedBox(height: 12),
          ZxButton(
            label: 'Dropdown in a dialog',
            onPressed: () => showDialog<void>(
              context: context,
              builder: (BuildContext context) => const _DialogWithDropdown(),
            ),
          ),
          _section(context, 'Glass over the camera'),
          const _GlassSample(),
          _section(context, 'Icons'),
          Wrap(
            spacing: 14,
            runSpacing: 14,
            children: <Widget>[
              const ZxMark(),
              for (final ScannerIconData icon in _icons)
                ScannerIcon(icon, color: c.ink),
            ],
          ),
        ],
      ),
    );
  }

  Widget _section(BuildContext context, String title) => Padding(
    padding: const EdgeInsets.only(top: 28),
    child: ZxSectionLabel(title),
  );

  static const List<ScannerIconData> _icons = <ScannerIconData>[
    ZxIcons.scan,
    ZxIcons.history,
    ZxIcons.create,
    ZxIcons.settings,
    ZxIcons.torch,
    ZxIcons.photo,
    ZxIcons.paste,
    ZxIcons.copy,
    ZxIcons.share,
    ZxIcons.open,
    ZxIcons.star,
    ZxIcons.shield,
    ZxIcons.warn,
    ZxIcons.wifi,
    ZxIcons.link,
    ZxIcons.user,
    ZxIcons.phone,
    ZxIcons.mail,
    ZxIcons.calendar,
    ZxIcons.pin,
    ZxIcons.wallet,
    ZxIcons.box,
    ZxIcons.text,
    ZxIcons.binary,
    ZxIcons.area,
    ZxIcons.webcam,
    ZxIcons.upload,
    ZxIcons.download,
    ZxIcons.trash,
    ZxIcons.lock,
    ZxIcons.search,
    ZxIcons.filter,
  ];
}

class _Swatch extends StatelessWidget {
  const _Swatch({required this.name, required this.color});

  final String name;
  final Color color;

  @override
  Widget build(BuildContext context) {
    final ZxTheme zx = ZxTheme.of(context);
    return SizedBox(
      width: 76,
      child: Column(
        children: <Widget>[
          Container(
            height: 40,
            decoration: BoxDecoration(
              color: color,
              borderRadius: BorderRadius.circular(radiusSm),
              border: Border.all(color: zx.colors.line),
            ),
          ),
          const SizedBox(height: 4),
          Text(
            name,
            style: zx.text.mono.copyWith(
              fontSize: 10,
              color: zx.colors.inkMuted,
            ),
          ),
        ],
      ),
    );
  }
}

class _DialogWithDropdown extends StatefulWidget {
  const _DialogWithDropdown();

  @override
  State<_DialogWithDropdown> createState() => _DialogWithDropdownState();
}

class _DialogWithDropdownState extends State<_DialogWithDropdown> {
  String _size = 'M';

  @override
  Widget build(BuildContext context) => AlertDialog(
    title: const Text('Label size'),
    content: SizedBox(
      width: 280,
      child: ZxDropdown<String>(
        semanticLabel: 'Label size',
        value: _size,
        items: const <ZxDropdownItem<String>>[
          ZxDropdownItem<String>('S', 'Small', detail: '38 × 21 mm'),
          ZxDropdownItem<String>('M', 'Medium', detail: '63 × 38 mm'),
          ZxDropdownItem<String>('L', 'Large', detail: '99 × 67 mm'),
          ZxDropdownItem<String>('A4', 'Whole page', detail: '210 × 297 mm'),
        ],
        onChanged: (String v) => setState(() => _size = v),
      ),
    ),
    actions: <Widget>[
      ZxButton(
        label: 'Done',
        kind: ZxButtonKind.primary,
        onPressed: () => Navigator.pop(context),
      ),
    ],
  );
}

/// The glass of the tab bar over a stand-in for the camera.
class _GlassSample extends StatelessWidget {
  const _GlassSample();

  @override
  Widget build(BuildContext context) {
    final ZxTheme zx = ZxTheme.of(context);
    return ClipRRect(
      borderRadius: BorderRadius.circular(radiusXl),
      child: SizedBox(
        height: 180,
        child: BackdropGroup(
          child: Stack(
            children: <Widget>[
              const Positioned.fill(
                child: DecoratedBox(
                  decoration: BoxDecoration(
                    gradient: LinearGradient(
                      colors: <Color>[
                        Color(0xFF3B4A5A),
                        Color(0xFFB08A5A),
                        Color(0xFF2B3440),
                      ],
                    ),
                  ),
                ),
              ),
              const Positioned(
                left: 40,
                top: 30,
                child: Text(
                  'Kaffeehaus',
                  style: TextStyle(
                    fontSize: 44,
                    color: Color(0xFFFFFFFF),
                    fontWeight: FontWeight.w700,
                  ),
                ),
              ),
              Positioned(
                left: 16,
                right: 16,
                bottom: 16,
                height: 64,
                child: ZxGlass(
                  child: Row(
                    children: <Widget>[
                      for (final (ScannerIconData icon, String label, bool on)
                          in <(ScannerIconData, String, bool)>[
                            (ZxIcons.scan, 'Scan', true),
                            (ZxIcons.history, 'History', false),
                            (ZxIcons.create, 'Create', false),
                          ])
                        Expanded(
                          child: Column(
                            mainAxisAlignment: MainAxisAlignment.center,
                            children: <Widget>[
                              ScannerIcon(
                                icon,
                                color: on
                                    ? glassColors(zx).lockInk
                                    : const Color(0x9EFFFFFF),
                              ),
                              Text(
                                label,
                                style: zx.text.tab.copyWith(
                                  color: on
                                      ? glassColors(zx).lockInk
                                      : const Color(0x9EFFFFFF),
                                ),
                              ),
                            ],
                          ),
                        ),
                    ],
                  ),
                ),
              ),
            ],
          ),
        ),
      ),
    );
  }
}
