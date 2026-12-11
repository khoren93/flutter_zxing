import 'dart:convert';
import 'dart:typed_data';

import 'package:crypto/crypto.dart';
import 'package:flutter_riverpod/flutter_riverpod.dart';
import 'package:flutter_riverpod/misc.dart' show Override;
import 'package:flutter_test/flutter_test.dart';
import 'package:flutter_zxing/rendering.dart';
import 'package:http/http.dart' as http;
import 'package:http/testing.dart';
import 'package:zxscanner/data/pdf_font.dart';
import 'package:zxscanner/platform/pdf_font.dart';

import '../support/fake_pdf_font.dart';

final Uri _manifest = Uri.parse(
  'https://khoren.dev/flutter_zxing/fonts/pdf-font.json',
);

/// The manifest of [font] under the name [file].
Map<String, Object?> _entry(
  Uint8List font, {
  String file = 'zxscanner-pdf-v1.ttf',
  int? size,
  String? sha,
}) => <String, Object?>{
  'version': 1,
  'font': <String, Object?>{
    'file': file,
    'size': size ?? font.length,
    'sha256': sha ?? sha256.convert(font).toString(),
  },
};

/// The site: the manifest [manifest] and the file [font] next to it;
/// anything else is a 404. Every request is kept in [asked].
MockClient _site(
  Object manifest,
  Uint8List font, {
  List<http.Request>? asked,
}) => MockClient((http.Request r) async {
  asked?.add(r);
  if (r.url == _manifest) {
    return http.Response.bytes(utf8.encode(jsonEncode(manifest)), 200);
  }
  if (r.url == _manifest.resolve('zxscanner-pdf-v1.ttf')) {
    return http.Response.bytes(font, 200);
  }
  return http.Response('', 404);
});

void main() {
  final Uint8List font = testPdfFont();

  group('HttpPdfFontSource', () {
    test('the manifest, then the font it names, checked', () async {
      final List<http.Request> asked = <http.Request>[];
      final Uint8List got = await HttpPdfFontSource(
        client: _site(_entry(font), font, asked: asked),
      ).download();
      expect(got, font);
      expect(asked.map((http.Request r) => r.url.toString()), <String>[
        'https://khoren.dev/flutter_zxing/fonts/pdf-font.json',
        'https://khoren.dev/flutter_zxing/fonts/zxscanner-pdf-v1.ttf',
      ]);
      // Nothing about the user: the app's name, no query, no body.
      for (final http.Request r in asked) {
        expect(r.method, 'GET');
        expect(r.url.hasQuery, isFalse);
        expect(r.body, isEmpty);
        expect(r.headers.keys, <String>['User-Agent']);
        expect(
          r.headers['User-Agent'],
          'ZXScanner/2.0 (+https://github.com/khoren93/flutter_zxing)',
        );
      }
    });

    Future<void> refused(
      Object manifest, {
      Uint8List? served,
      http.Client? client,
    }) => expectLater(
      HttpPdfFontSource(client: client ?? _site(manifest, served ?? font))
          .download(),
      throwsA(isA<PdfFontUnavailable>()),
    );

    test('a file that does not match the manifest is refused', () async {
      await refused(_entry(font, sha: '0' * 64));
      await refused(_entry(font, size: font.length + 1));
      // The manifest's SHA-256, but not a font.
      final Uint8List junk = Uint8List.fromList(utf8.encode('<html>'));
      await refused(_entry(junk), served: junk);
    });

    test('a manifest without a plain file name is refused', () async {
      await refused(_entry(font, file: '../zxscanner-pdf-v1.ttf'));
      await refused(_entry(font, file: 'https://example.com/x.ttf'));
      await refused(_entry(font, file: 'font.exe'));
      await refused(<String, Object?>{'version': 1});
      await refused(<Object?>[]);
      await refused(_entry(font, size: HttpPdfFontSource.maxSize + 1));
    });

    test('no network or an error from the site', () async {
      await refused(
        _entry(font),
        client: MockClient((http.Request r) async {
          throw http.ClientException('offline');
        }),
      );
      await refused(
        _entry(font),
        client: MockClient((http.Request r) async => http.Response('', 503)),
      );
      await refused(
        _entry(font),
        client: MockClient(
          (http.Request r) async => http.Response('not json', 200),
        ),
      );
    });
  });

  group('pdfFontProvider', () {
    ProviderContainer container(PdfFontStore store, PdfFontSource source) =>
        ProviderContainer.test(
          overrides: <Override>[
            pdfFontStoreProvider.overrideWithValue(store),
            pdfFontSourceProvider.overrideWithValue(source),
          ],
        );

    test('none until downloaded; kept, used again, deleted', () async {
      final MemoryPdfFontStore store = MemoryPdfFontStore();
      final FakePdfFontSource source = FakePdfFontSource(font: font);
      final ProviderContainer c = container(store, source);
      expect((await c.read(pdfFontProvider.future)).font, isNull);

      final PdfFont got = await c.read(pdfFontProvider.notifier).download();
      expect(got.canShow('Штрихкод'), isTrue);
      expect(store.font, font);
      expect(c.read(pdfFontProvider).value!.size, font.length);
      await c.read(pdfFontProvider.notifier).download();
      expect(source.downloads, 1);

      // Read from the store on the next launch.
      final ProviderContainer next = container(store, source);
      expect((await next.read(pdfFontProvider.future)).font, isNotNull);

      await next.read(pdfFontProvider.notifier).delete();
      expect(store.font, isNull);
      expect(next.read(pdfFontProvider).value!.font, isNull);
    });

    test('a failed download leaves no font', () async {
      final ProviderContainer c = container(
        MemoryPdfFontStore(),
        FakePdfFontSource(),
      );
      await expectLater(
        c.read(pdfFontProvider.notifier).download(),
        throwsA(isA<PdfFontUnavailable>()),
      );
      final PdfFontState state = c.read(pdfFontProvider).value!;
      expect(state.font, isNull);
      expect(state.downloading, isFalse);
    });

    test('a stored file that is not a font is deleted', () async {
      final MemoryPdfFontStore store = MemoryPdfFontStore(
        Uint8List.fromList(<int>[1, 2, 3]),
      );
      final ProviderContainer c = container(store, FakePdfFontSource());
      expect((await c.read(pdfFontProvider.future)).font, isNull);
      expect(store.font, isNull);
    });
  });
}
