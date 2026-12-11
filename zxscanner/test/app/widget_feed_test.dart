import 'dart:convert';
import 'dart:typed_data';

import 'package:flutter_test/flutter_test.dart';
import 'package:zxscanner/app/widget_feed.dart';
import 'package:zxscanner/data/db/database.dart';
import 'package:zxscanner/data/history.dart';
import 'package:zxscanner/data/library.dart';
import 'package:zxscanner/platform/system_widgets.dart';

import '../data/support.dart';
import '../support/fake_system_surfaces.dart';

Future<void> settle() => Future<void>.delayed(const Duration(milliseconds: 50));

void main() {
  late AppDatabase db;
  late HistoryRepository history;
  late LibraryRepository library;
  late FakeSystemWidgets widgets;
  late List<String> drawn;
  late WidgetFeed feed;

  setUp(() {
    db = testDatabase();
    history = HistoryRepository(db);
    library = LibraryRepository(db);
    widgets = FakeSystemWidgets();
    drawn = <String>[];
    feed = WidgetFeed(
      library: library,
      widgets: widgets,
      picture: (CodeRow row) async {
        drawn.add(row.id);
        return Uint8List.fromList(utf8.encode(row.payload));
      },
    );
  });

  tearDown(() async {
    feed.dispose();
    await db.close();
  });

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

  test('gives the widgets My codes, the first two drawn', () async {
    final CodeRow a = await mine('Studio 5G', 'WIFI:S:Studio 5G;;');
    final CodeRow b = await mine('My card', 'BEGIN:VCARD', kind: 'contact');
    final CodeRow c = await mine('Site', 'https://khoren.dev', kind: 'url');
    await feed.setOn(true);
    await settle();

    final WidgetShelf shelf = widgets.shown!;
    expect(shelf.favourite!.id, a.id);
    expect(shelf.mine.map((WidgetCode w) => w.id), <String>[a.id, b.id, c.id]);
    expect(drawn, <String>[a.id, b.id]);
    expect(shelf.pictures.keys, <String>['${a.id}.png', '${b.id}.png']);

    final Map<String, Object?> json =
        jsonDecode(shelf.toJson()) as Map<String, Object?>;
    final Map<String, Object?> favourite =
        json['favourite']! as Map<String, Object?>;
    expect(favourite['title'], 'Studio 5G');
    expect(favourite['format'], 'qrCode');
    expect(favourite['text'], 'WIFI:S:Studio 5G;;');
    expect(favourite['picture'], '${a.id}.png');
    final List<Object?> list = json['mine']! as List<Object?>;
    expect(list, hasLength(3));
    // Only the favourite carries what a code holds.
    expect((list[1]! as Map<String, Object?>).containsKey('text'), isFalse);
    expect((list[2]! as Map<String, Object?>).containsKey('picture'), isFalse);
  });

  test('writes again only when My codes change', () async {
    final CodeRow a = await mine('Studio 5G', 'WIFI:S:Studio 5G;;');
    await feed.setOn(true);
    await settle();
    expect(widgets.shelves, hasLength(1));

    // A scan touches History but not My codes.
    await history.add(
      const NewCode(origin: CodeOrigin.camera, format: 'qrCode', payload: 'x'),
    );
    await settle();
    expect(widgets.shelves, hasLength(1));

    await history.edit(a.id, title: 'Office');
    await settle();
    expect(widgets.shelves, hasLength(2));
    expect(widgets.shown!.favourite!.title, 'Office');
  });

  test('a lock empties the widgets and gives them nothing after', () async {
    await mine('Studio 5G', 'WIFI:S:Studio 5G;;');
    await feed.setOn(true);
    await settle();
    expect(widgets.shown, isNotNull);

    await feed.setOn(false);
    await mine('My card', 'BEGIN:VCARD', kind: 'contact');
    await settle();
    expect(widgets.clears, 1);
    expect(widgets.shown, isNull);
    expect(widgets.shelves, hasLength(1));

    await feed.setOn(true);
    await settle();
    expect(widgets.shown!.mine, hasLength(2));
  });

  test('no My codes give an empty shelf', () async {
    await feed.setOn(true);
    await settle();
    expect(widgets.shown!.favourite, isNull);
    expect(jsonDecode(widgets.shown!.toJson()), <String, Object?>{
      'favourite': null,
      'mine': <Object?>[],
    });
  });
}
