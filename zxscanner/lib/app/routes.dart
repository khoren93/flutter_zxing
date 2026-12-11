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

/// Settings, opened from every section.
const String settingsPath = '/settings';

/// The result page of one code, wherever it was opened from.
String resultPath(String id) => '/result/$id';

/// One of My codes full screen, by its code's id.
String myCodePath(String id) => '/mine/$id';

/// Every component on one page; debug builds only.
const String componentsPath = '/debug/components';

/// Every kind a code can be made of.
const String createKindsPath = '/create/kinds';

/// The form of a kind of code, by the name of its `CreateKind`; a link may
/// name the service it opens, an edit the made code it starts from.
String createFormPath(String kind, {String? service, String? from}) {
  final Map<String, String> query = <String, String>{
    'service': ?service,
    'from': ?from,
  };
  return Uri(
    path: '/create/new/$kind',
    queryParameters: query.isEmpty ? null : query,
  ).toString();
}
