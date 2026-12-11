import 'dart:async';
import 'dart:convert';
import 'dart:typed_data';

import 'package:flutter_test/flutter_test.dart';
import 'package:zxscanner/app/code_labels.dart';
import 'package:zxscanner/app/widget_feed.dart';
import 'package:zxscanner/data/db/database.dart';
import 'package:zxscanner/data/history.dart';
import 'package:zxscanner/data/library.dart';
import 'package:zxscanner/platform/home_widgets.dart';

import '../data/support.dart';
import '../support/fake_system_surfaces.dart';

class _Labels implements CodeLabels {
  const _Labels([this.prefix = '']);

  final String prefix;

  @override
  String kind(String kind) => '$prefix$kind';

  @override
  String format(String format) => format.toUpperCase();
}

/// Widgets whose sends wait for [release], to catch overlapping sends.
class _SlowWidgets extends FakeHomeWidgets {
  Completer<void> release = Completer<void>();
  int running = 0;
  int most = 0;

  @override
  Future<void> update(WidgetSnapshot snapshot) async {
    running++;
    most = running > most ? running : most;
    await release.future;
    running--;
    await super.update(snapshot);
  }
}

/// Lets the database's streams, the feed's timer and its sends run.
Future<void> settle() => Future<void>.delayed(const Duration(milliseconds: 50));

void main() {
  late AppDatabase db;
  late HistoryRepository history;
  late LibraryRepository library;
  late List<String> drawn;
  WidgetFeed? feed;

  setUp(() {
    db = testDatabase();
    history = HistoryRepository(db);
    library = LibraryRepository(db);
    drawn = <String>[];
  });

  tearDown(() async {
    feed?.dispose();
    feed = null;
    await db.close();
  });

  /// A feed for [widgets]; its pictures are the payload's text.
  WidgetFeed start(FakeHomeWidgets widgets) => feed = WidgetFeed(
    library: library,
    history: history,
    widgets: widgets,
    picture: (CodeRow row) async {
      drawn.add(row.id);
      if (row.payload == 'refused') {
        throw StateError('refused');
      }
      return Uint8List.fromList(utf8.encode(row.payload));
    },
    labels: const _Labels(),
    delay: Duration.zero,
  );

  Future<CodeRow> mine(
    String title,
    String payload, {
    String kind = 'wifi',
  }) async {
    final CodeRow row = await history.add(
      NewCode(
        origin: CodeOrigin.created,
        format: 'qrCode',
        payload: payload,
        kind: kind,
        title: title,
      ),
    );
    await library.addMyCode(row.id);
    return row;
  }

  Future<CodeRow> scan(String payload, {String kind = 'text', String? title}) =>
      history.add(
        NewCode(
          origin: CodeOrigin.camera,
          format: 'qrCode',
          payload: payload,
          kind: kind,
          title: title ?? '',
        ),
      );

  test('My codes and Recent go out in one snapshot, drawn', () async {
    final FakeHomeWidgets widgets = FakeHomeWidgets();
    final CodeRow wifi = await mine('Studio 5G', 'WIFI:S:Studio 5G;;');
    await scan('https://pub.dev', kind: 'url', title: 'pub.dev');
    await scan('https://pub.dev', kind: 'url', title: 'pub.dev');
    await scan('LOT-42');
    start(widgets).setLocked(false);
    await settle();

    final WidgetSnapshot s = widgets.last!;
    expect(s.historyLocked, isFalse);
    final WidgetCode code = s.mine.single;
    expect(code.id, wifi.id);
    expect(code.title, 'Studio 5G');
    expect(code.subtitle, 'wifi');
    expect(code.kind, 'wifi');
    expect(code.format, 'qrCode');
    expect(code.text, 'WIFI:S:Studio 5G;;');
    expect(utf8.decode(code.image!), 'WIFI:S:Studio 5G;;');
    expect(code.time, isNull);

    // Newest first; repeats fold into one entry; no title gives the
    // format's name.
    expect(s.recent.map((WidgetCode c) => c.title), <String>[
      'QRCODE',
      'pub.dev',
      'Studio 5G',
    ]);
    expect(s.recent[1].subtitle, 'url ×2');
    expect(s.recent.every((WidgetCode c) => c.time != null), isTrue);
    expect(s.recent.every((WidgetCode c) => c.image != null), isTrue);
  });

  test('Recent holds the newest of History only, as many as needed', () async {
    final FakeHomeWidgets widgets = FakeHomeWidgets();
    for (int i = 0; i < 6; i++) {
      await scan('code $i');
    }
    start(widgets).setLocked(false);
    await settle();
    expect(widgets.last!.recent.map((WidgetCode c) => c.text), <String>[
      'code 5',
      'code 4',
      'code 3',
      'code 2',
    ]);
  });

  test('iOS needs: the first four of My codes, two drawn, no '
      'History', () async {
    final FakeHomeWidgets widgets = FakeHomeWidgets(
      needs: IosHomeWidgets().needs,
    );
    final List<CodeRow> rows = <CodeRow>[
      for (int i = 0; i < 5; i++) await mine('Code $i', 'payload $i'),
    ];
    start(widgets).setLocked(false);
    await settle();

    final WidgetSnapshot s = widgets.last!;
    expect(
      s.mine.map((WidgetCode c) => c.id),
      rows.take(4).map((CodeRow r) => r.id),
    );
    expect(drawn, <String>[rows[0].id, rows[1].id]);
    expect(s.mine[2].image, isNull);
    expect(s.recent, isEmpty);

    // A scan touches History, which these widgets do not show: nothing
    // new is drawn or read.
    await scan('x');
    await settle();
    expect(drawn, hasLength(2));
    expect(widgets.last!.recent, isEmpty);
  });

  test('a code is drawn once per version', () async {
    final FakeHomeWidgets widgets = FakeHomeWidgets();
    final CodeRow a = await mine('Studio 5G', 'WIFI:S:Studio 5G;;');
    final CodeRow b = await mine('My card', 'BEGIN:VCARD', kind: 'contact');
    start(widgets).setLocked(false);
    await settle();
    expect(drawn, <String>[a.id, b.id]);

    // A scan sends again, but draws only the new code.
    final CodeRow c = await scan('LOT-42');
    await settle();
    expect(drawn, <String>[a.id, b.id, c.id]);

    // An edited code is a new version.
    await history.edit(a.id, title: 'Office');
    await settle();
    expect(drawn, <String>[a.id, b.id, c.id, a.id]);
    expect(widgets.last!.mine.first.title, 'Office');
  });

  test('a code the writer refuses goes out without its picture', () async {
    final FakeHomeWidgets widgets = FakeHomeWidgets();
    await mine('Broken', 'refused', kind: 'text');
    start(widgets).setLocked(false);
    await settle();
    expect(widgets.last!.mine.single.title, 'Broken');
    expect(widgets.last!.mine.single.image, isNull);
  });

  test('the History lock withholds Recent and keeps My codes', () async {
    final FakeHomeWidgets widgets = FakeHomeWidgets();
    await mine('My card', 'BEGIN:VCARD', kind: 'contact');
    await scan('https://pub.dev', kind: 'url');
    final WidgetFeed f = start(widgets)..setLocked(false);
    await settle();
    expect(widgets.last!.recent, hasLength(2));

    f.setLocked(true);
    await settle();
    expect(widgets.last!.historyLocked, isTrue);
    expect(widgets.last!.recent, isEmpty);
    expect(widgets.last!.mine.single.title, 'My card');

    // New scans stay out while it is locked.
    await scan('LOT-42');
    await settle();
    expect(widgets.last!.historyLocked, isTrue);
    expect(widgets.last!.recent, isEmpty);

    f.setLocked(false);
    await settle();
    expect(widgets.last!.historyLocked, isFalse);
    expect(widgets.last!.recent.first.text, 'LOT-42');
  });

  test('starting locked sends My codes and no History', () async {
    final FakeHomeWidgets widgets = FakeHomeWidgets();
    await mine('My card', 'BEGIN:VCARD', kind: 'contact');
    await scan('LOT-42');
    start(widgets).setLocked(true);
    await settle();
    expect(widgets.sent, isNotEmpty);
    for (final WidgetSnapshot s in widgets.sent) {
      expect(s.historyLocked, isTrue);
      expect(s.recent, isEmpty);
      expect(s.mine, hasLength(1));
    }
  });

  test('nothing goes out before the lock is known', () async {
    final FakeHomeWidgets widgets = FakeHomeWidgets();
    await mine('My card', 'BEGIN:VCARD', kind: 'contact');
    start(widgets);
    await settle();
    expect(widgets.sent, isEmpty);
  });

  test('no My codes and no History give an empty snapshot', () async {
    final FakeHomeWidgets widgets = FakeHomeWidgets();
    start(widgets).setLocked(false);
    await settle();
    expect(widgets.last!.mine, isEmpty);
    expect(widgets.last!.recent, isEmpty);
  });

  test('new labels send the kinds again in their language', () async {
    final FakeHomeWidgets widgets = FakeHomeWidgets();
    await mine('Studio 5G', 'WIFI:S:Studio 5G;;');
    final WidgetFeed f = start(widgets)..setLocked(false);
    await settle();
    f.setLabels(const _Labels('kind:'));
    await settle();
    expect(widgets.last!.mine.single.subtitle, 'kind:wifi');
    // The pictures stay as drawn.
    expect(drawn, hasLength(1));
  });

  test('sends one at a time, the last state last', () async {
    final _SlowWidgets widgets = _SlowWidgets();
    await mine('My card', 'BEGIN:VCARD', kind: 'contact');
    await scan('LOT-42');
    final WidgetFeed f = start(widgets)..setLocked(false);
    await settle();
    expect(widgets.running, 1);

    // Changes while a send waits: a scan, then the lock.
    await scan('https://pub.dev', kind: 'url');
    await settle();
    f.setLocked(true);
    await settle();
    expect(widgets.running, 1);

    widgets.release.complete();
    await settle();
    expect(widgets.most, 1);
    expect(widgets.sent.first.historyLocked, isFalse);
    expect(widgets.last!.historyLocked, isTrue);
    expect(widgets.last!.recent, isEmpty);
  });
}
