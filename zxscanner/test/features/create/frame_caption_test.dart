import 'package:flutter_test/flutter_test.dart';
import 'package:flutter_zxing/rendering.dart';
import 'package:zxscanner/data/db/database.dart';
import 'package:zxscanner/features/create/code_design.dart';
import 'package:zxscanner/features/create/create_data.dart';
import 'package:zxscanner/features/create/create_draft.dart';
import 'package:zxscanner/features/create/create_kinds.dart';
import 'package:zxscanner/features/create/frame_caption.dart';

/// The caption a form of [kind] with [values] suggests.
String? _caption(CreateKind kind, Map<String, String> values) {
  CreateDraft d = CreateDraft.start(kind);
  for (final MapEntry<String, String> e in values.entries) {
    d = d.withValue(e.key, e.value);
  }
  return suggestedCaption(d);
}

String? _service(String service, String value) => _caption(
  CreateKind.link,
  <String, String>{'linkTo': 'service', 'service': service, 'value': value},
);

CodeRow _made(String design, {String kind = 'url'}) => CodeRow(
  id: 'c',
  createdAt: DateTime.utc(2026, 12, 12),
  updatedAt: DateTime.utc(2026, 12, 12),
  origin: CodeOrigin.created,
  format: 'qrCode',
  payload: 'https://t.me/durov',
  kind: kind,
  title: 't.me',
  favourite: false,
  design: design,
);

void main() {
  group('the caption a form suggests', () {
    test('a handle with @, from a name or a whole link', () {
      expect(_service('telegram', 'durov'), '@DUROV');
      expect(_service('telegram', '@durov'), '@DUROV');
      expect(_service('telegram', 'https://t.me/durov'), '@DUROV');
      expect(_service('instagram', 'nasa'), '@NASA');
      expect(_service('x', 'https://x.com/FlutterDev'), '@FLUTTERDEV');
      expect(
        _service('tikTok', 'https://www.tiktok.com/@khaby.lame'),
        '@KHABY.LAME',
      );
      expect(_service('linkedIn', 'https://www.linkedin.com/in/ada/'), '@ADA');
      expect(_service('reddit', 'r/FlutterDev'), 'r/FlutterDev');
      expect(_service('telegram', ''), isNull);
    });

    test('a number, a network, a host, a name', () {
      expect(_service('whatsApp', '+374 91 234567'), '+374 91 234567');
      expect(_service('discord', 'flutter'), 'flutter');
      expect(
        _caption(CreateKind.link, <String, String>{
          'url': 'https://www.flutter.dev/docs/get-started/install',
        }),
        'flutter.dev',
      );
      expect(
        _caption(CreateKind.wifi, <String, String>{'ssid': 'Studio 5G'}),
        'Studio 5G',
      );
      expect(
        _caption(CreateKind.contact, <String, String>{'name': 'Lilit'}),
        'Lilit',
      );
      expect(
        _caption(CreateKind.contact, <String, String>{
          'organization': 'Ararat',
        }),
        'Ararat',
      );
      expect(
        _caption(CreateKind.phone, <String, String>{
          'number': '91 234567',
          'numberCountry': 'AM',
        }),
        '+374 91 234567',
      );
      expect(_caption(CreateKind.text, <String, String>{'text': 'hi'}), isNull);
    });

    test('a long text is cut at a word', () {
      final String? c = _caption(CreateKind.event, <String, String>{
        'summary': 'The yearly meeting of the friends of the old town library',
      });
      expect(c, endsWith('…'));
      expect(c!.length, lessThanOrEqualTo(49));
    });
  });

  group('the caption follows the form', () {
    const CodeDesign card = CodeDesign(frame: FrameDesign(below: '@durov'));

    test("while it is the form's", () {
      expect(
        followCaption(card, before: '@durov', now: '@pavel').frame!.below,
        '@pavel',
      );
    });

    test('a sample gives way to the form', () {
      expect(
        followCaption(
          const CodeDesign(frame: FrameDesign(below: '@your_name')),
          before: null,
          now: '@durov',
          samples: <String>{'@your_name'},
        ).frame!.below,
        '@durov',
      );
    });

    test("text of one's own stays", () {
      expect(
        followCaption(
          const CodeDesign(frame: FrameDesign(below: 'Pavel D.')),
          before: '@durov',
          now: '@pavel',
        ).frame!.below,
        'Pavel D.',
      );
    });

    test('nothing to say: the sample comes back', () {
      expect(
        followCaption(
          card,
          before: '@durov',
          now: null,
          fallback: '@your_name',
        ).frame!.below,
        '@your_name',
      );
    });

    test('no card, no change', () {
      expect(
        followCaption(const CodeDesign(), before: '@a', now: '@b'),
        const CodeDesign(),
      );
    });
  });

  group('error correction of a design', () {
    test('kept in the JSON; designs without it are Auto', () {
      const CodeDesign high = CodeDesign(errorCorrection: ErrorCorrection.high);
      expect(high.toJson()['ecc'], 'high');
      expect(CodeDesign.fromJson(high.toJson()), high);
      expect(const CodeDesign().toJson().containsKey('ecc'), isFalse);
      expect(
        CodeDesign.fromJson(const <String, Object?>{}).errorCorrection,
        isNull,
      );
    });

    test('a level too little for the logo is Auto', () {
      const CodeDesign low = CodeDesign(
        errorCorrection: ErrorCorrection.low,
        logo: LogoDesign(sign: LogoSign.wifi),
      );
      expect(low.errorCorrectionFor(BarcodeFormat.qrCode), isNull);
      expect(
        low
            .copyWith(errorCorrection: () => ErrorCorrection.high)
            .errorCorrectionFor(BarcodeFormat.qrCode),
        ErrorCorrection.high,
      );
    });

    test('a made code is drawn again with it; EPC keeps M', () {
      const CodeDesign q = CodeDesign(
        errorCorrection: ErrorCorrection.quartile,
      );
      expect(
        specOfRow(_made(q.encode()))!.errorCorrection,
        ErrorCorrection.quartile,
      );
      expect(
        specOfRow(_made(const CodeDesign().encode()))!.errorCorrection,
        isNull,
      );
      final String sepa = const SavedDesign(
        style: q,
        kind: CreateKind.sepa,
      ).encode();
      expect(
        specOfRow(_made(sepa, kind: 'payment'))!.errorCorrection,
        ErrorCorrection.medium,
      );
      expect(fixedErrorCorrection(CreateKind.swiss), ErrorCorrection.medium);
      expect(fixedErrorCorrection(CreateKind.link), isNull);
    });
  });
}
