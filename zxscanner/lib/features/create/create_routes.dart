import 'package:flutter_zxing/scanner.dart' show BarcodeFormat, LinkService;
import 'package:go_router/go_router.dart';
import 'package:material_ui/material_ui.dart';

import '../../app/routes.dart';
import 'create_form_page.dart';
import 'create_kinds.dart';
import 'kinds_page.dart';
import 'labels/label_sheet_page.dart';
import 'labels/many_codes_page.dart';
import 'labels/paper_page.dart';

/// The pages under the Create tab, relative to it.
List<RouteBase> createRoutes() => <RouteBase>[
  GoRoute(
    path: createKindsPath.substring(AppSection.create.path.length + 1),
    builder: (BuildContext context, GoRouterState state) => const KindsPage(),
  ),
  GoRoute(path: 'new/:kind', builder: createFormOf),
  GoRoute(
    path: 'many',
    builder: (BuildContext context, GoRouterState state) =>
        const ManyCodesPage(),
    routes: <RouteBase>[
      GoRoute(
        path: 'sheet',
        builder: (BuildContext context, GoRouterState state) =>
            const LabelSheetPage(),
        routes: <RouteBase>[
          GoRoute(
            path: 'paper',
            builder: (BuildContext context, GoRouterState state) =>
                const PaperPage(),
            routes: <RouteBase>[
              GoRoute(
                path: 'new',
                builder: (BuildContext context, GoRouterState state) =>
                    const CustomPaperPage(),
              ),
            ],
          ),
        ],
      ),
    ],
  ),
];

/// The form of a kind of code, from its route: under the Create tab, or
/// over a code's page for Edit a copy.
Widget createFormOf(BuildContext context, GoRouterState state) {
  final CreateKind kind =
      CreateKind.values.asNameMap()[state.pathParameters['kind']] ??
      CreateKind.text;
  return CreateFormPage(
    key: ValueKey<String>(state.uri.toString()),
    kind: kind,
    service: LinkService.values
        .asNameMap()[state.uri.queryParameters['service']],
    from: state.uri.queryParameters['from'],
    app: state.uri.queryParameters['to'] == 'app',
    scan: state.uri.queryParameters['scan'],
    format: BarcodeFormat.values
        .asNameMap()[state.uri.queryParameters['format']],
    data: state.extra is String ? state.extra! as String : null,
  );
}
