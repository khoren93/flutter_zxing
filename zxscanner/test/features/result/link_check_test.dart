import 'package:flutter_test/flutter_test.dart';
import 'package:zxscanner/features/result/link_check.dart';
import 'package:zxscanner/features/result/punycode.dart';

LinkCheck check(String url) => LinkCheck.of(Uri.parse(url));

void main() {
  group('Punycode', () {
    const Map<String, String> pairs = <String, String>{
      'аpple': 'xn--pple-43d',
      'münchen': 'xn--mnchen-3ya',
      'bücher': 'xn--bcher-kva',
      'пример': 'xn--e1afmkfd',
      'испытание': 'xn--80akhbyknj4f',
      '例え': 'xn--r8jz45g',
      'pub': 'pub',
    };

    test('encodes labels as browsers do', () {
      pairs.forEach((String letters, String ace) {
        expect(encodeLabel(letters), ace, reason: letters);
      });
    });

    test('decodes them back', () {
      pairs.forEach((String letters, String ace) {
        expect(decodeLabel(ace), letters, reason: ace);
      });
    });

    test('rejects what is not Punycode', () {
      expect(decodeLabel('xn--a€'), isNull);
      expect(decodeLabel('xn--99999999999999'), isNull);
    });

    test('whole hosts', () {
      expect(hostToAscii('аpple.com'), 'xn--pple-43d.com');
      expect(hostToUnicode('xn--e1afmkfd.xn--p1ai'), 'пример.рф');
    });
  });

  group('a link', () {
    test('on https with plain letters looks safe', () {
      final LinkCheck c = check('https://pub.dev/packages/flutter_zxing');
      expect(c.verdict, LinkVerdict.safe);
      expect(c.secure, isTrue);
      expect(c.international, isFalse);
      expect(c.address, ('https://', 'pub.dev', '/packages/flutter_zxing'));
    });

    test('on http is not encrypted', () {
      final LinkCheck c = check('http://wifi-portal.cafe/login');
      expect(c.verdict, LinkVerdict.unencrypted);
      expect(c.secure, isFalse);
    });

    for (final String url in <String>[
      'https://bit.ly/3xZq9Ka',
      'https://www.tinyurl.com/abc',
      'https://t.co/x',
      'https://qrco.de/bcd',
    ]) {
      test('$url is a short link', () {
        expect(check(url).verdict, LinkVerdict.short);
      });
    }

    test('a host that only ends like a shortener is not one', () {
      expect(check('https://notbit.ly/x').shortener, isFalse);
    });

    test('a short link on http says http first', () {
      expect(check('http://bit.ly/x').verdict, LinkVerdict.unencrypted);
    });

    test('with a Cyrillic letter among Latin ones deceives', () {
      final LinkCheck c = check('https://аpple.com/id/sign-in');
      expect(c.verdict, LinkVerdict.deceptive);
      expect(c.host, 'аpple.com');
      expect(c.asciiHost, 'xn--pple-43d.com');
      expect(c.lookalike!.letter, 'а');
      expect(c.lookalike!.latin, 'a');
      expect(c.lookalike!.script, LinkScript.cyrillic);
      expect(c.address, ('https://', 'xn--pple-43d.com', '/id/sign-in'));
    });

    test('written in Punycode is read as letters and still deceives', () {
      final LinkCheck c = check('https://xn--pple-43d.com/');
      expect(c.host, 'аpple.com');
      expect(c.verdict, LinkVerdict.deceptive);
    });

    test('with a Greek omicron deceives', () {
      final LinkCheck c = check('https://gοogle.com');
      expect(c.lookalike!.script, LinkScript.greek);
      expect(c.lookalike!.latin, 'o');
    });

    test('in Cyrillic letters that all look Latin deceives', () {
      final LinkCheck c = check('https://сосо.com');
      expect(c.verdict, LinkVerdict.deceptive);
      expect(c.lookalike!.letter, isNull);
      expect(c.lookalike!.label, 'сосо');
    });

    test('in one alphabet of its own is fine', () {
      for (final String url in <String>[
        'https://пример.рф/',
        'https://münchen.de/',
        'https://例え.jp/',
        'https://հայաստան.am/',
      ]) {
        final LinkCheck c = check(url);
        expect(c.lookalike, isNull, reason: url);
        expect(c.international, isTrue, reason: url);
        expect(c.verdict, LinkVerdict.safe, reason: url);
        expect(c.address.$2, c.host, reason: 'letters shown: $url');
      }
    });

    test('Latin with Chinese is not a look-alike', () {
      expect(check('https://qq中国.com').lookalike, isNull);
    });

    test('with a name before @ hides its real host', () {
      final LinkCheck c = check('https://paypal.com@evil.example/login');
      expect(c.verdict, LinkVerdict.deceptive);
      expect(c.userInfo, 'paypal.com');
      expect(c.host, 'evil.example');
      expect(c.address.$1, 'https://paypal.com@');
    });

    test('keeps the port, query and fragment in the address', () {
      final LinkCheck c = check('https://example.com:8443/a?b=c#d');
      expect(c.address, ('https://', 'example.com', ':8443/a?b=c#d'));
    });
  });

  group('gaps a review found', () {
    test('a trailing dot does not hide a shortener', () {
      expect(check('https://bit.ly./x').shortener, isTrue);
      expect(check('https://bit.ly./x').verdict, LinkVerdict.short);
    });

    test('a plain name with one letter that only passes for plain', () {
      final LinkCheck c = check('https://gıthub.com/');
      expect(c.verdict, LinkVerdict.deceptive);
      expect(c.lookalike?.letter, 'ı');
      expect(c.lookalike?.latin, 'i');
    });

    test('those letters are words where their languages are written', () {
      expect(check('https://ıspanak.com.tr/').verdict, LinkVerdict.safe);
      expect(check('https://łódź.pl/').verdict, LinkVerdict.safe);
    });

    test('Latin mixed with another alphabet, but not CJK', () {
      // Cherokee Ꮃ (U+13B3) next to Latin.
      expect(check('https://pay\u13B3al.com/').verdict, LinkVerdict.deceptive);
      expect(check('https://東京tokyo.jp/').verdict, LinkVerdict.safe);
    });
  });
}
