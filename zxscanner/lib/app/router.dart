import 'package:flutter/foundation.dart';
import 'package:flutter_riverpod/flutter_riverpod.dart';
import 'package:go_router/go_router.dart';
import 'package:material_ui/material_ui.dart';

import '../features/create/create_page.dart';
import '../features/create/create_routes.dart';
import '../features/create/my_code_page.dart';
import '../features/history/folders_page.dart';
import '../features/history/history_page.dart';
import '../features/import/import_page.dart';
import '../features/import/shared_page.dart';
import '../features/onboarding/onboarding_page.dart';
import '../features/result/batch_page.dart';
import '../features/result/result_page.dart';
import '../features/scan/scan_page.dart';
import '../features/scan/webcam_page.dart';
import '../features/settings/about_page.dart';
import '../features/settings/components_page.dart';
import '../features/settings/formats_page.dart';
import '../features/settings/online_page.dart';
import '../features/settings/privacy_page.dart';
import '../features/settings/settings_page.dart';
import '../features/transfer/transfer_page.dart';
import 'preferences.dart';
import 'routes.dart';
import 'shell.dart';

/// The app's routes. Each section keeps its own stack when another is open.
final Provider<GoRouter> routerProvider = Provider<GoRouter>((Ref ref) {
  final GoRouter router = GoRouter(
    initialLocation: AppSection.scan.path,
    // The first-run pages come first, once; they are never a way back.
    redirect: (BuildContext context, GoRouterState state) {
      final bool onboarded = ref.read(onboardedProvider);
      final bool welcome = state.matchedLocation == welcomePath;
      if (!onboarded && !welcome) {
        return welcomePath;
      }
      if (onboarded && welcome) {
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
                            const FoldersPage(),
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
            ResultPage(id: state.pathParameters['id']!),
        routes: <RouteBase>[
          GoRoute(
            path: 'details',
            builder: (BuildContext context, GoRouterState state) =>
                ResultDetailsPage(id: state.pathParameters['id']!),
          ),
        ],
      ),
      // Over the sections, so the sections' drop target does not take the
      // files dropped to import.
      GoRoute(
        path: Uri.parse(historyTransferPath()).path,
        builder: (BuildContext context, GoRouterState state) => TransferPage(
          import: state.uri.queryParameters['mode'] == 'import',
          scope: ExportScope.values
              .asNameMap()[state.uri.queryParameters['scope']],
          selected: switch (state.extra) {
            final List<String> ids => ids,
            _ => const <String>[],
          },
        ),
      ),
      GoRoute(
        path: batchPath(':id'),
        builder: (BuildContext context, GoRouterState state) =>
            BatchPage(folderId: state.pathParameters['id']!),
      ),
      GoRoute(
        path: myCodePath(':id'),
        builder: (BuildContext context, GoRouterState state) =>
            MyCodePage(id: state.pathParameters['id']!),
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
            (settingsAboutPath, const AboutPage()),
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
  AppSection.history => const HistoryPage(),
  AppSection.create => const CreatePage(),
};
