import 'package:flutter_riverpod/flutter_riverpod.dart';
import 'package:material_ui/material_ui.dart';

import 'result_code.dart';
import 'result_view.dart';

/// One code with its actions, whether it was just scanned, opened from
/// History or found in a file (D-04). Wide windows can show the same page
/// beside the History list with [StoredResultView] (`embedded: true`).
class ResultPage extends StatelessWidget {
  const ResultPage({required this.id, super.key});

  /// The code's id in the database.
  final String id;

  @override
  Widget build(BuildContext context) => Scaffold(
    body: SafeArea(bottom: false, child: StoredResultView(id: id)),
  );
}

/// The technical details of the code [id] (board ZxsResultDetails).
class ResultDetailsPage extends ConsumerWidget {
  const ResultDetailsPage({required this.id, super.key});

  final String id;

  @override
  Widget build(BuildContext context, WidgetRef ref) {
    final ResultCode? code = ref.watch(storedResultProvider(id)).value;
    return Scaffold(
      body: SafeArea(
        bottom: false,
        child: code == null
            ? const SizedBox.shrink()
            : ResultDetailsView(code: code),
      ),
    );
  }
}
