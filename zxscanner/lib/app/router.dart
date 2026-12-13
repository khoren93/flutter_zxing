import 'package:flutter/foundation.dart';
import 'package:flutter_riverpod/flutter_riverpod.dart';
import 'package:go_router/go_router.dart';
import 'package:material_ui/material_ui.dart';

import '../features/create/create_page.dart';
import '../features/create/create_routes.dart';
import '../features/create/my_code_page.dart';
import '../features/history/folders_page.dart';
import '../features/history/history_lock.dart';
import '../features/history/history_page.dart';
import '../features/import/import_page.dart';
import '../features/import/shared_page.dart';
import '../features/onboarding/onboarding_page.dart';
import '../features/result/batch_page.dart';
import '../features/result/result_page.dart';
import '../features/scan/caller_scan_page.dart';
import '../features/scan/scan_page.dart';
import '../features/scan/webcam_page.dart';
import '../features/settings/about_page.dart';
import '../features/settings/components_page.dart';
import '../features/settings/formats_page.dart';
import '../features/settings/online_page.dart';
import '../features/settings/privacy_page.dart';
import '../features/settings/settings_page.dart';
import '../features/settings/sync_page.dart';
import '../features/settings/whats_new_page.dart';
import '../features/transfer/transfer_page.dart';
import 'entry_host.dart';
import 'entry_links.dart';
import 'preferences.dart';
import 'routes.dart';
import 'shell.dart';

/// The pages another app opens that do not wait for the first-run pages:
/// its scan, and the reading of what it shared.
const Set<String> _beforeWelcome = <String>{
  callerScanPath,
  sharedPath,
  importPath,
};

/// The app's routes. Each section keeps its own stack when another is open.
final Provider<GoRouter> routerProvider = Provider<GoRouter>((Ref ref) {
  final GoRouter router = GoRouter(
    initialLocation: AppSection.scan.path,
    // A start link that is not an address at all starts on Scan.
    overridePlatformDefaultLocation:
        Uri.tryParse(
          WidgetsBinding.instance.platformDispatcher.defaultRouteName,
        ) ==
        null,
    redirect: (BuildContext context, GoRouterState state) {
      final bool onboarded = ref.read(onboardedProvider);
      // A link from outside (`zxscanner://…`) lands on its section; the
      // page over it and what it asks for follow once it shows (EntryHost).
      if (isEntryLink(state.uri)) {
        final EntryTarget target = entryTarget(state.uri);
        if (onboarded) {
          ref.read(entryInboxProvider).leave(target);
        }
        return target.location;
      }
      // The first-run pages come first, once; they are never a way back.
      // Another app's scan does not wait for them, nor what another app
      // shared: it is read first, and the pages come on the way on.
      final bool welcome = state.matchedLocation == welcomePath;
      if (!onboarded &&
          !welcome &&
          !_beforeWelcome.contains(state.matchedLocation)) {
        return welcomePath;
      }
      if (onboarded && welcome) {
        return AppSection.scan.path;
      }
      // An address the app does not have opens Scan.
      if (state.topRoute == null) {
        return AppSection.scan.path;
      }
      return null;
    },
    routes: <RouteBase>[
      GoRoute(
        path: welcomePath,
        builder: (BuildContext context, GoRouterState state) =>
            const OnboardingPage(),
      ),
      StatefulShellRoute.indexedStack(
        builder: (
          BuildContext context,
          GoRouterState state,
          StatefulNavigationShell shell,
        ) => AppShell(shell: shell),
        branches: <StatefulShellBranch>[
          for (final AppSection section in AppSection.values)
            StatefulShellBranch(
              routes: <RouteBase>[
                GoRoute(
                  path: section.path,
                  builder: (BuildContext context, GoRouterState state) =>
                      _sectionPage(section),
                  routes: <RouteBase>[
                    if (section == AppSection.history)
                      GoRoute(
                        path: historyFoldersPath.substring(
                          section.path.length + 1,
                        ),
                        builder: (BuildContext context, GoRouterState state) =>
                            const HistoryLockGate(child: FoldersPage()),
                      ),
                    if (section == AppSection.create) ...createRoutes(),
                    if (section == AppSection.scan) ...<RouteBase>[
                      GoRoute(
                        path: webcamPath.substring(section.path.length + 1),
                        builder: (BuildContext context, GoRouterState state) =>
                            const WebcamPage(),
                      ),
                      GoRoute(
                        path: importPath.substring(section.path.length + 1),
                        builder: (BuildContext context, GoRouterState state) =>
                            const ImportPage(),
                      ),
                      GoRoute(
                        path: sharedPath.substring(section.path.length + 1),
                        builder: (BuildContext context, GoRouterState state) =>
                            const SharedPage(),
                      ),
                    ],
                  ],
                ),
              ],
            ),
        ],
      ),
      GoRoute(
        path: resultPath(':id'),
        builder: (BuildContext context, GoRouterState state) =>
            _overHistory(state, ResultPage(id: state.pathParameters['id']!)),
        routes: <RouteBase>[
          GoRoute(
            path: 'details',
            builder: (BuildContext context, GoRouterState state) =>
                _overHistory(
                  state,
                  ResultDetailsPage(id: state.pathParameters['id']!),
                ),
          ),
        ],
      ),
      // Over the sections, so the sections' drop target does not take the
      // files dropped to import. Behind the lock wherever it is opened
      // from: it writes all of History into a file.
      GoRoute(
        path: Uri.parse(historyTransferPath()).path,
        builder: (BuildContext context, GoRouterState state) => HistoryLockGate(
          page: true,
          child: TransferPage(
            import: state.uri.queryParameters['mode'] == 'import',
            scope: ExportScope.values
                .asNameMap()[state.uri.queryParameters['scope']],
            folderId: state.uri.queryParameters['folder'],
            selected: switch (state.extra) {
              final List<String> ids => ids,
              _ => const <String>[],
            },
          ),
        ),
      ),
      GoRoute(
        path: batchPath(':id'),
        builder: (BuildContext context, GoRouterState state) => _overHistory(
          state,
          BatchPage(folderId: state.pathParameters['id']!),
        ),
      ),
      // Edit a copy, and the forms it opens: over the code's page, Back
      // goes back to it.
      GoRoute(path: '/copy/:kind', builder: createFormOf),
      GoRoute(
        path: myCodePath(':id'),
        builder: (BuildContext context, GoRouterState state) =>
            MyCodePage(id: state.pathParameters['id']!),
      ),
      GoRoute(
        path: callerScanPath,
        builder: (BuildContext context, GoRouterState state) =>
            const CallerScanPage(),
      ),
      GoRoute(
        path: settingsPath,
        builder: (BuildContext context, GoRouterState state) =>
            const SettingsPage(),
        routes: <RouteBase>[
          for (final (String path, Widget page) in <(String, Widget)>[
            (settingsFormatsPath, const FormatsPage()),
            (settingsOnlinePath, const OnlinePage()),
            (settingsPrivacyPath, const PrivacyPage()),
            (settingsSyncPath, const SyncPage()),
            (settingsAboutPath, const AboutPage()),
            (settingsWhatsNewPath, const WhatsNewPage()),
          ])
            GoRoute(
              path: path.substring(settingsPath.length + 1),
              builder: (BuildContext context, GoRouterState state) => page,
            ),
        ],
      ),
      if (kDebugMode)
        GoRoute(
          path: componentsPath,
          builder: (BuildContext context, GoRouterState state) =>
              const ComponentsPage(),
        ),
    ],
  );
  ref.onDispose(router.dispose);
  return router;
});

Widget _sectionPage(AppSection section) => switch (section) {
  AppSection.scan => const ScanPage(),
  AppSection.history => const HistoryLockGate(child: HistoryPage()),
  AppSection.create => const CreatePage(),
};

/// Whether the sections are on top in [router]: a page of a section can
/// be pushed over them. Over a page outside them (Settings, a result) it
/// cannot, for the sections' shell is under that page: go there instead.
bool sectionsOnTop(GoRouter router) =>
    router.routerDelegate.currentConfiguration.matches.lastOrNull
        is ShellRouteMatch;

/// [page] behind the History lock when it was opened from History.
Widget _overHistory(GoRouterState state, Widget page) =>
    openedFromHistory(state.uri)
    ? HistoryLockGate(page: true, child: page)
    : page;
