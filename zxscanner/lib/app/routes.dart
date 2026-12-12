/// The three sections, in the order of the tab bar and the side bar.
enum AppSection {
  scan('/scan'),
  history('/history'),
  create('/create');

  const AppSection(this.path);

  /// The section's route.
  final String path;
}

/// The webcam, opened from the Scan page of a computer or the web.
const String webcamPath = '/scan/webcam';

/// The files being read and the codes found in them.
const String importPath = '/scan/import';

/// Where the app lands after a share to it or an "Open with"; it reads what
/// was shared.
const String sharedPath = '/scan/shared';

/// The folders and tags of History.
const String historyFoldersPath = '/history/folders';

/// Export and import of History: [import] opens on Import, [scope] picks
/// the codes to export (`shown` or `selected`; the selected ids go along
/// as the route's extra); [folder] exports the codes of one folder, a
/// batch.
String historyTransferPath({
  bool import = false,
  String? scope,
  String? folder,
}) {
  final Map<String, String> query = <String, String>{
    if (import) 'mode': 'import',
    'scope': ?scope,
    'folder': ?folder,
  };
  return Uri(
    path: '/history/export',
    queryParameters: query.isEmpty ? null : query,
  ).toString();
}

/// Settings, opened from every section.
const String settingsPath = '/settings';

/// Settings › Codes to read.
const String settingsFormatsPath = '/settings/formats';

/// Settings › Online features.
const String settingsOnlinePath = '/settings/online';

/// Settings › Privacy.
const String settingsPrivacyPath = '/settings/privacy';

/// Settings › Sync.
const String settingsSyncPath = '/settings/sync';

/// Settings › About.
const String settingsAboutPath = '/settings/about';

/// Settings › About › What's new in 2.0.
const String settingsWhatsNewPath = '/settings/whats-new';

/// The scanner another app started ZXScanner for (Android's `SCAN`
/// intent): the first code goes back to that app.
const String callerScanPath = '/caller/scan';

/// The first-run pages, shown once.
const String welcomePath = '/welcome';

/// The result page of one code, wherever it was opened from; one opened
/// from History locks with it.
String resultPath(String id, {bool fromHistory = false}) =>
    _from('/result/$id', fromHistory: fromHistory);

/// The technical details of one code; locks with History when opened from
/// it.
String resultDetailsPath(String id, {bool fromHistory = false}) =>
    _from('/result/$id/details', fromHistory: fromHistory);

/// The query that marks a page opened from History.
const String fromHistoryQuery = 'from';

String _from(String path, {required bool fromHistory}) =>
    fromHistory ? '$path?$fromHistoryQuery=history' : path;

/// Whether the page at [uri] was opened from History.
bool openedFromHistory(Uri uri) =>
    uri.queryParameters[fromHistoryQuery] == 'history';

/// The codes of a batch: a folder of History as one result; locks with
/// History when opened from it or from outside.
String batchPath(String folderId, {bool fromHistory = false}) =>
    _from('/batch/$folderId', fromHistory: fromHistory);

/// One of My codes full screen, by its code's id.
String myCodePath(String id) => '/mine/$id';

/// Every component on one page; debug builds only.
const String componentsPath = '/debug/components';

/// Every kind a code can be made of.
const String createKindsPath = '/create/kinds';

/// Many codes at once: numbered, a list or a CSV file.
const String createManyPath = '/create/many';

/// The codes of Many codes on a sheet of labels.
const String labelSheetPath = '/create/many/sheet';

/// The catalogue of label paper.
const String labelPaperPath = '/create/many/sheet/paper';

/// The user's own label paper, measured.
const String labelPaperNewPath = '/create/many/sheet/paper/new';

/// The form of a kind of code, by the name of its `CreateKind`; a link may
/// name the service it opens, an edit the made code it starts from. [app]
/// opens a link to an app or service, its service still to pick. [scan]
/// is a code of History a new code is copied from ("Edit a copy"). [format]
/// names the `BarcodeFormat` the form starts with, when the kind has it.
/// (Text the form starts with goes as the route's `extra`, out of the
/// address: it may be a password.) [overPage] opens it over a page outside
/// the sections, which their shell cannot be pushed over: see
/// [formOverPage].
String createFormPath(
  String kind, {
  String? service,
  String? from,
  String? format,
  bool app = false,
  String? scan,
  bool overPage = false,
}) {
  final Map<String, String> query = <String, String>{
    if (app) 'to': 'app',
    'service': ?service,
    'from': ?from,
    'scan': ?scan,
    'format': ?format,
  };
  return Uri(
    path: '${overPage ? _overPageForm : '/create/new/'}$kind',
    queryParameters: query.isEmpty ? null : query,
  ).toString();
}

/// The form of a link to an app or service: the App card of Create.
String get createAppPath => createFormPath('link', app: true);

/// The form of a new code copied from [scan], a code of History ("Edit a
/// copy"): over the page it is opened from, so Back goes back there.
String createCopyPath(String kind, String scan) =>
    createFormPath(kind, scan: scan, overPage: true);

const String _overPageForm = '/copy/';

/// Whether the form at [uri] is over a page outside the sections (Edit a
/// copy over a code's page): the forms it opens go over it too.
bool formOverPage(Uri uri) => uri.path.startsWith(_overPageForm);

/// Whether the page at [uri] is the form of a code: the phone's tab bar
/// steps aside for it, and notices keep clear of its buttons.
bool hidesTabBar(Uri uri) =>
    uri.path.startsWith('/create/new/') || formOverPage(uri);
