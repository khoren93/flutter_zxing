import 'package:flutter_riverpod/misc.dart' show Override;
import 'package:flutter_test/flutter_test.dart';
import 'package:zxscanner/features/result/result_code.dart';
import 'package:zxscanner/platform/link_online.dart';

import 'support.dart';

class _Online implements LinkOnline {
  _Online({this.key = true});

  final bool key;
  final List<Uri> resolved = <Uri>[];
  final List<Uri> asked = <Uri>[];
  bool offline = false;
  List<String> threats = <String>[];

  @override
  Future<LinkTarget> resolve(Uri url) async {
    resolved.add(url);
    if (offline) {
      throw const LinkCheckUnavailable();
    }
    return (url: Uri.parse('https://example.org/landing'), hops: 2);
  }

  @override
  bool get canCheckSafeBrowsing => key;

  @override
  Future<SafeBrowsingVerdict> safeBrowsing(Uri url) async {
    asked.add(url);
    return (threats: threats);
  }
}

/// Lets the check answer, then the frames settle.
Future<void> _answer(WidgetTester tester) async {
  for (int i = 0; i < 3; i++) {
    await tester.runAsync(
      () => Future<void>.delayed(const Duration(milliseconds: 20)),
    );
    await tester.pumpAndSettle();
  }
}

Finder _text(String text) => find.text(text, skipOffstage: false);

void main() {
  testWidgets('a short link is followed only after the user says so', (
    WidgetTester tester,
  ) async {
    final _Online online = _Online()..offline = true;
    await pumpResult(
      tester,
      ResultCode.read(code('https://bit.ly/abc')),
      overrides: <Override>[linkOnlineProvider.overrideWithValue(online)],
    );
    expect(_text('Find out where it leads'), findsOneWidget);
    await tapButton(tester, 'Check');
    expect(find.text('Follow short links?'), findsOneWidget);
    await tester.tap(find.text('Not now'));
    await tester.pumpAndSettle();
    expect(online.resolved, isEmpty);

    await tapButton(tester, 'Check');
    await tester.tap(find.text('Turn on'));
    await _answer(tester);
    expect(online.resolved.single, Uri.parse('https://bit.ly/abc'));
    expect(_text('Could not ask now'), findsOneWidget);

    online.offline = false;
    await tapButton(tester, 'Try again');
    await _answer(tester);
    expect(_text('Leads to example.org'), findsOneWidget);
    expect(_text('https://example.org/landing'), findsOneWidget);
  });

  testWidgets('Safe Browsing shows what Google lists', (
    WidgetTester tester,
  ) async {
    final _Online online = _Online()..threats = <String>['SOCIAL_ENGINEERING'];
    await pumpResult(
      tester,
      ResultCode.read(code('https://example.com/')),
      overrides: <Override>[linkOnlineProvider.overrideWithValue(online)],
    );
    await tapButton(tester, 'Check');
    expect(find.text('Check links with Google?'), findsOneWidget);
    await tester.tap(find.text('Turn on'));
    await _answer(tester);
    expect(online.asked.single, Uri.parse('https://example.com/'));
    expect(_text('Google lists it as dangerous'), findsOneWidget);
    expect(_text('phishing'), findsOneWidget);
  });

  testWidgets('without a key Safe Browsing says so and asks nothing', (
    WidgetTester tester,
  ) async {
    final _Online online = _Online(key: false);
    await pumpResult(
      tester,
      ResultCode.read(code('https://example.com/')),
      overrides: <Override>[linkOnlineProvider.overrideWithValue(online)],
    );
    expect(_text('Not set up in this build'), findsOneWidget);
    expect(button('Check'), findsNothing);
    expect(online.asked, isEmpty);
  });
}
