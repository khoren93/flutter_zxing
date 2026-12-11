import 'package:flutter_zxing/scanner.dart' show LinkService;
import 'package:go_router/go_router.dart';
import 'package:material_ui/material_ui.dart';

import '../../app/routes.dart';
import 'create_form_page.dart';
import 'create_kinds.dart';
import 'kinds_page.dart';

/// The pages under the Create tab, relative to it.
List<RouteBase> createRoutes() => <RouteBase>[
  GoRoute(
    path: createKindsPath.substring(AppSection.create.path.length + 1),
    builder: (BuildContext context, GoRouterState state) => const KindsPage(),
  ),
  GoRoute(
    path: 'new/:kind',
    builder: (BuildContext context, GoRouterState state) {
      final CreateKind kind =
          CreateKind.values.asNameMap()[state.pathParameters['kind']] ??
          CreateKind.text;
      return CreateFormPage(
        key: ValueKey<String>(state.uri.toString()),
        kind: kind,
        service: LinkService.values
            .asNameMap()[state.uri.queryParameters['service']],
        from: state.uri.queryParameters['from'],
      );
    },
  ),
];
