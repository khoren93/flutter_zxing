import 'package:flutter/foundation.dart';
import 'package:flutter_zxing/scanner.dart' show LinkService;

import '../features/create/create_kinds.dart';
import 'routes.dart';

/// The scheme of the app's links from outside: widgets, Shortcuts, Spotlight,
/// launcher shortcuts, the Quick Settings tile, notifications and other apps.
/// `zxscanner://history?q=wifi` opens History searching for "wifi".
const String linkScheme = 'zxscanner';

/// The same links in a browser, where a page can only own `web+` schemes.
const String webLinkScheme = 'web+zxscanner';

/// What a runner opens once files were shared to the app or opened with it:
/// the shared page takes them from the runner and reads them.
const String sharedLink = '$linkScheme://shared';

/// The web app's way in for a link: `/open?link=<link>` (the protocol
/// handler of the manifest) or `/open/<link without the scheme>` (its
/// shortcuts), such as `/open/scan/photo`.
const String openLinkPath = '/open';

/// What a link asks for once Scan shows.
enum EntryAction {
  /// Pick photos and read them.
  photos,

  /// Pick files and read them.
  files,

  /// Read the clipboard.
  paste,

  /// Select an area of the screen and read it, where the system can.
  screenArea,
}

/// Where a link from outside leads.
@immutable
final class EntryTarget {
  const EntryTarget(this.location, {this.push, this.action, this.search});

  /// Every link that is not in the table: Scan.
  static const EntryTarget home = EntryTarget(scanLocation);

  /// The section the link lands on.
  final String location;

  /// A page opened over [location], so Back leads to its section.
  final String? push;

  /// What to do once Scan shows.
  final EntryAction? action;

  /// The words History searches for.
  final String? search;

  @override
  bool operator ==(Object other) =>
      other is EntryTarget &&
      other.location == location &&
      other.push == push &&
      other.action == action &&
      other.search == search;

  @override
  int get hashCode => Object.hash(location, push, action, search);

  @override
  String toString() =>
      'EntryTarget($location, push: $push, action: $action, '
      'search: $search)';
}

/// The Scan section, where unknown links go.
const String scanLocation = '/scan';

/// Whether [uri], as the router sees it, is a link from outside rather than
/// one of the app's own routes.
bool isEntryLink(Uri uri) =>
    uri.isScheme(linkScheme) ||
    uri.isScheme(webLinkScheme) ||
    (!uri.hasScheme &&
        (uri.path == openLinkPath || uri.path.startsWith('$openLinkPath/')));

/// Where the link [uri] leads. Anything this table does not know, or with
/// an id that cannot be one, opens Scan: a link never breaks the app.
///
/// | Link                                  | Opens                          |
/// |---------------------------------------|--------------------------------|
/// | `zxscanner://scan`                    | Scan                           |
/// | `zxscanner://scan/photo`              | Scan, then the photo picker    |
/// | `zxscanner://scan/files`              | Scan, then the file picker     |
/// | `zxscanner://scan/paste`              | Scan, reading the clipboard    |
/// | `zxscanner://scan/area`               | Scan, selecting a screen area  |
/// | `zxscanner://scan/webcam`             | the webcam                     |
/// | `zxscanner://shared`                  | reads what was shared, if any  |
/// | `zxscanner://history[?q=words]`       | History, searching for words   |
/// | `zxscanner://history/folders`         | the folders of History         |
/// | `zxscanner://create`                  | Create                         |
/// | `zxscanner://create/kinds`            | every kind of code             |
/// | `zxscanner://create/<kind>[?service=]`| the form of a kind, e.g. `wifi`|
/// | `zxscanner://create/app`              | a link to an app or service    |
/// | `zxscanner://mine`                    | Create, where My codes are     |
/// | `zxscanner://mine/<id>`               | one of My codes, full screen   |
/// | `zxscanner://result/<id>[/details]`   | a code of History              |
/// | `zxscanner://batch/<folderId>`        | a saved batch                  |
/// | `zxscanner://settings[/<page>]`       | Settings, or formats, online,  |
/// |                                       | privacy or about               |
EntryTarget entryTarget(Uri uri) {
  final Uri? link = _linkOf(uri);
  if (link == null) {
    return EntryTarget.home;
  }
  final List<String> parts;
  try {
    parts = <String>[
      if (link.host.isNotEmpty) link.host,
      ...link.pathSegments.where((String s) => s.isNotEmpty),
    ];
  } on FormatException {
    return EntryTarget.home;
  }
  final List<String> words = <String>[
    for (final String part in parts) part.toLowerCase(),
  ];
  final Map<String, String> query = _query(link);
  return switch (words) {
    [] || ['scan'] => EntryTarget.home,
    ['scan', 'photo' || 'photos'] => const EntryTarget(
      scanLocation,
      action: EntryAction.photos,
    ),
    ['scan', 'files' || 'file'] => const EntryTarget(
      scanLocation,
      action: EntryAction.files,
    ),
    ['scan', 'paste' || 'clipboard'] => const EntryTarget(
      scanLocation,
      action: EntryAction.paste,
    ),
    ['scan', 'area' || 'screen'] => const EntryTarget(
      scanLocation,
      action: EntryAction.screenArea,
    ),
    ['scan', 'webcam'] => const EntryTarget(scanLocation, push: webcamPath),
    ['shared'] => const EntryTarget(sharedPath),
    ['history'] => EntryTarget(
      AppSection.history.path,
      search: _search(query['q']),
    ),
    ['history', 'folders'] => const EntryTarget(historyFoldersPath),
    ['create'] || ['mine'] => EntryTarget(AppSection.create.path),
    ['create', 'kinds'] => const EntryTarget(createKindsPath),
    ['create', 'app'] => EntryTarget(createAppPath),
    ['create', final String kind] => switch (_kind(kind)) {
      final CreateKind k => EntryTarget(
        createFormPath(k.name, service: _service(query['service'])?.name),
      ),
      null => EntryTarget.home,
    },
    ['mine', _] when _isId(parts[1]) => EntryTarget(
      AppSection.create.path,
      push: myCodePath(parts[1]),
    ),
    ['result', _] when _isId(parts[1]) => EntryTarget(
      AppSection.history.path,
      push: resultPath(parts[1], fromHistory: true),
    ),
    ['result', _, 'details'] when _isId(parts[1]) => EntryTarget(
      AppSection.history.path,
      push: resultDetailsPath(parts[1], fromHistory: true),
    ),
    ['batch', _] when _isId(parts[1]) => EntryTarget(
      AppSection.history.path,
      push: batchPath(parts[1], fromHistory: true),
    ),
    ['settings'] => const EntryTarget(scanLocation, push: settingsPath),
    ['settings', final String page] => switch (_settingsPages[page]) {
      final String path => EntryTarget(scanLocation, push: path),
      null => EntryTarget.home,
    },
    _ => EntryTarget.home,
  };
}

/// The link [uri] carries, with the scheme taken off or not.
Uri? _linkOf(Uri uri) {
  if (uri.isScheme(linkScheme) || uri.isScheme(webLinkScheme)) {
    return uri;
  }
  if (uri.hasScheme) {
    return null;
  }
  if (uri.path == openLinkPath) {
    final String? link = _query(uri)['link'];
    final Uri? inner = link == null ? null : Uri.tryParse(link.trim());
    if (inner == null ||
        !(inner.isScheme(linkScheme) || inner.isScheme(webLinkScheme))) {
      return null;
    }
    return inner;
  }
  if (uri.path.startsWith('$openLinkPath/')) {
    return Uri(
      path: uri.path.substring(openLinkPath.length),
      query: uri.hasQuery ? uri.query : null,
    );
  }
  return null;
}

/// The query of [uri]; none where it cannot be read.
Map<String, String> _query(Uri uri) {
  try {
    return uri.queryParameters;
  } on FormatException {
    return const <String, String>{};
  }
}

/// The words to search for; none for blank ones. Long ones are cut.
String? _search(String? text) {
  final String words = (text ?? '').trim();
  if (words.isEmpty) {
    return null;
  }
  return words.length > _maxSearch ? words.substring(0, _maxSearch) : words;
}

const int _maxSearch = 200;

/// The kind of code named [name], in any case, with or without dashes:
/// `wifi`, `wifi-dpp`, `wifiDpp`.
CreateKind? _kind(String name) {
  final String key = _key(name);
  for (final CreateKind kind in CreateKind.values) {
    if (_key(kind.name) == key) {
      return kind;
    }
  }
  return null;
}

/// The link service named [name], as [_kind] reads names.
LinkService? _service(String? name) {
  if (name == null) {
    return null;
  }
  final String key = _key(name);
  for (final LinkService service in LinkService.values) {
    if (_key(service.name) == key) {
      return service;
    }
  }
  return null;
}

String _key(String name) => name.replaceAll(RegExp('[-_]'), '').toLowerCase();

/// Whether [id] can be the id of a row: letters, digits, `-` and `_`.
bool _isId(String id) => _id.hasMatch(id);

final RegExp _id = RegExp(r'^[A-Za-z0-9_-]{1,64}$');

const Map<String, String> _settingsPages = <String, String>{
  'formats': settingsFormatsPath,
  'online': settingsOnlinePath,
  'privacy': settingsPrivacyPath,
  'about': settingsAboutPath,
};
