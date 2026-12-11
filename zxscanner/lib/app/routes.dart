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

/// Where the web app lands after a share to it; it reads what was shared.
const String sharedPath = '/scan/shared';

/// The folders and tags of History.
const String historyFoldersPath = '/history/folders';

/// Settings, opened from every section.
const String settingsPath = '/settings';

/// Settings › Codes to read.
const String settingsFormatsPath = '/settings/formats';

/// Settings › Online features.
const String settingsOnlinePath = '/settings/online';

/// Settings › Privacy.
const String settingsPrivacyPath = '/settings/privacy';

/// Settings › About.
const String settingsAboutPath = '/settings/about';

/// The first-run pages, shown once.
const String welcomePath = '/welcome';

/// The result page of one code, wherever it was opened from.
String resultPath(String id) => '/result/$id';

/// The technical details of one code.
String resultDetailsPath(String id) => '/result/$id/details';

/// The codes of a batch: a folder of History as one result.
String batchPath(String folderId) => '/batch/$folderId';

/// Every component on one page; debug builds only.
const String componentsPath = '/debug/components';
