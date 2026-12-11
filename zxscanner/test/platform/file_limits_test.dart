import 'dart:typed_data';

import 'package:flutter_test/flutter_test.dart';
import 'package:zxscanner/features/import/import_models.dart';
import 'package:zxscanner/platform/file_limits.dart';

void main() {
  test('the limits: 50 MB for pictures and PDFs, 32 MB for data', () {
    expect(FileLimit.picture.bytes, 50 * 1024 * 1024);
    expect(FileLimit.data.bytes, 32 * 1024 * 1024);
    expect(FileLimit.data.allows(FileLimit.data.bytes), isTrue);
    expect(FileLimit.data.allows(FileLimit.data.bytes + 1), isFalse);
  });

  test('a file known to be larger is not read at all', () async {
    int reads = 0;
    await expectLater(
      readWithin(
        FileLimit.data,
        name: 'backup.json',
        size: FileLimit.data.bytes + 1,
        read: () async {
          reads++;
          return Uint8List(0);
        },
      ),
      throwsA(
        isA<FileTooLarge>()
            .having((FileTooLarge e) => e.name, 'name', 'backup.json')
            .having((FileTooLarge e) => e.limit, 'limit', FileLimit.data),
      ),
    );
    expect(reads, 0);
  });

  test('a file of no known size is checked once read', () async {
    final Uint8List big = Uint8List(FileLimit.data.bytes + 1);
    await expectLater(
      readWithin(
        FileLimit.data,
        name: 'list.csv',
        size: null,
        read: () async => big,
      ),
      throwsA(isA<FileTooLarge>()),
    );
    final Uint8List small = Uint8List(10);
    expect(
      await readWithin(
        FileLimit.data,
        name: 'list.csv',
        size: null,
        read: () async => small,
      ),
      same(small),
    );
  });

  test('a picture too large to read comes marked, unread', () async {
    final ImportFile? big = await importFileWithin(
      name: 'scan.pdf',
      kind: ImportKind.pdf,
      size: FileLimit.picture.bytes + 1,
      read: () async => throw StateError('read'),
    );
    expect(big?.tooLarge, isTrue);
    expect(big?.bytes, isNull);
    expect(big?.kind, ImportKind.pdf);

    final ImportFile? photo = await importFileWithin(
      name: 'photo.jpg',
      kind: ImportKind.image,
      size: 3,
      read: () async => Uint8List(3),
    );
    expect(photo?.tooLarge, isFalse);
    expect(photo?.bytes, hasLength(3));

    expect(
      await importFileWithin(
        name: 'gone.png',
        kind: ImportKind.image,
        size: null,
        read: () async => null,
      ),
      isNull,
    );
  });
}
