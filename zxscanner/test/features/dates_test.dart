import 'package:flutter_test/flutter_test.dart';
import 'package:material_ui/material_ui.dart';
import 'package:zxscanner/features/history/history_state.dart';
import 'package:zxscanner/features/result/result_view.dart';
import 'package:zxscanner/l10n/app_localizations.dart';

/// What [text] gives in an English app, the clock as the system has it.
Future<String> _in(
  WidgetTester tester,
  String Function(BuildContext context) text, {
  required bool h24,
}) async {
  late String said;
  await tester.pumpWidget(
    MediaQuery(
      data: MediaQueryData(alwaysUse24HourFormat: h24),
      child: MaterialApp(
        locale: const Locale('en'),
        supportedLocales: AppLocalizations.supportedLocales,
        localizationsDelegates: const <LocalizationsDelegate<Object?>>[
          AppLocalizations.delegate,
          ...GlobalMaterialLocalizations.delegates,
        ],
        home: Builder(
          builder: (BuildContext context) {
            said = text(context);
            return const SizedBox();
          },
        ),
      ),
    ),
  );
  return said;
}

void main() {
  final DateTime now = DateTime(2026, 12, 12, 18);
  final DateTime at = DateTime(2026, 12, 12, 14, 22);

  testWidgets('a code read today shows its time as the system writes it', (
    WidgetTester tester,
  ) async {
    String when(BuildContext context) => resultWhen(context, at, now: now);
    expect(await _in(tester, when, h24: true), 'Today, 14:22');
    expect(await _in(tester, when, h24: false), 'Today, 2:22 PM');
  });

  testWidgets('a batch is named by its date and time', (
    WidgetTester tester,
  ) async {
    String stamp(BuildContext context) => dateTimeStamp(context, at);
    expect(await _in(tester, stamp, h24: true), 'Sat, Dec 12, 14:22');
    expect(await _in(tester, stamp, h24: false), 'Sat, Dec 12, 2:22 PM');
  });
}
