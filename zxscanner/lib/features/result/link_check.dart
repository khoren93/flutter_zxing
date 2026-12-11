import 'package:flutter/foundation.dart';

import 'punycode.dart';

/// The alphabet a letter of a host belongs to, for the look-alike check.
enum LinkScript { latin, cyrillic, greek, armenian, other }

/// What the offline check of a link says, worst first: the page shows the
/// worst one as its headline (board ZxsResultLink).
enum LinkVerdict {
  /// The address is not the one it seems: look-alike letters, or a name
  /// before `@` that hides the real host.
  deceptive,

  /// It opens without https.
  unencrypted,

  /// A short link: where it leads is not known offline.
  short,

  /// Nothing found.
  safe,
}

/// A letter of another alphabet that passes for a Latin one.
@immutable
final class Lookalike {
  const Lookalike({
    required this.label,
    required this.script,
    this.letter,
    this.latin,
  });

  /// The part of the host it is in, as letters: `аpple`.
  final String label;

  /// The alphabet of [letter], or of the whole [label] when every letter of
  /// it looks Latin.
  final LinkScript script;

  /// The letter, `а`; `null` when the whole [label] is in one alphabet
  /// that only looks Latin (`сосо`).
  final String? letter;

  /// The Latin letter it looks like, `a`, when known.
  final String? latin;
}

/// The offline checks of a link (C2-03): the full address, Punycode and
/// look-alike letters, http, a name before `@`, and known link shorteners.
/// Online checks (where a short link leads, Safe Browsing) are not here: they
/// send the address away and come only when the user turns them on.
@immutable
final class LinkCheck {
  const LinkCheck._({
    required this.url,
    required this.host,
    required this.asciiHost,
    required this.secure,
    required this.shortener,
    required this.userInfo,
    required this.lookalike,
  });

  /// Checks [url], an `http` or `https` address.
  factory LinkCheck.of(Uri url) {
    // Uri keeps letters outside ASCII percent-encoded in the host.
    // A trailing dot names the same host (`bit.ly.`): left out, so the
    // checks below see the name the user knows.
    final String raw = _decode(url.host)
        .toLowerCase()
        .replaceFirst(RegExp(r'\.+$'), '');
    final String host = hostToUnicode(raw);
    final String ascii = hostToAscii(host);
    return LinkCheck._(
      url: url,
      host: host,
      asciiHost: ascii,
      secure: url.scheme == 'https',
      shortener: _isShortener(ascii),
      userInfo: url.userInfo.isEmpty ? null : _decode(url.userInfo),
      lookalike: _lookalike(host),
    );
  }

  /// The address checked.
  final Uri url;

  /// The host in letters, `аpple.com`, without a leading `www.` kept.
  final String host;

  /// The host as the browser opens it, `xn--pple-43d.com`.
  final String asciiHost;

  /// Whether the connection is encrypted (https).
  final bool secure;

  /// Whether the host is a known link shortener.
  final bool shortener;

  /// What stands before `@` in the address: browsers ignore it, so
  /// `https://bank.com@evil.example` opens evil.example. `null` without.
  final String? userInfo;

  /// A letter that only looks Latin, or `null`.
  final Lookalike? lookalike;

  /// Whether the host has letters outside ASCII.
  bool get international => host != asciiHost;

  /// The worst finding.
  LinkVerdict get verdict {
    if (lookalike != null || userInfo != null) {
      return LinkVerdict.deceptive;
    }
    if (!secure) {
      return LinkVerdict.unencrypted;
    }
    if (shortener) {
      return LinkVerdict.short;
    }
    return LinkVerdict.safe;
  }

  /// The host the page shows bold in the address: the Punycode form when
  /// the letters may deceive, so the user sees what really opens.
  String get shownHost =>
      verdict == LinkVerdict.deceptive && international ? asciiHost : host;

  /// The address as the page shows it, in three parts: the scheme and what
  /// stands before the host, the host, and the rest (port, path, query and
  /// fragment, as the code has them).
  (String before, String host, String after) get address {
    final StringBuffer after = StringBuffer();
    if (url.hasPort) {
      after.write(':${url.port}');
    }
    after.write(url.path);
    if (url.hasQuery) {
      after.write('?${url.query}');
    }
    if (url.hasFragment) {
      after.write('#${url.fragment}');
    }
    final String user = userInfo == null ? '' : '$userInfo@';
    return ('${url.scheme}://$user', shownHost, after.toString());
  }

  static String _decode(String text) {
    try {
      return Uri.decodeComponent(text);
    } on ArgumentError {
      return text;
    }
  }

  /// Hosts that only forward to another address.
  static const Set<String> shorteners = <String>{
    'bit.ly',
    'bitly.com',
    'bit.do',
    'buff.ly',
    'clck.ru',
    'cutt.ly',
    'goo.gl',
    'is.gd',
    'lnkd.in',
    'ow.ly',
    'qrco.de',
    'rb.gy',
    'rebrand.ly',
    's.id',
    'shorturl.at',
    'surl.li',
    't.co',
    't.ly',
    'tiny.cc',
    'tinyurl.com',
    'trib.al',
    'u.to',
    'v.gd',
    'vk.cc',
  };

  static bool _isShortener(String host) =>
      shorteners.contains(host.replaceFirst(RegExp(r'^www\.'), ''));

  /// Letters of other alphabets that look like Latin ones, as hosts write
  /// them (lower case).
  static const Map<String, String> _looksLatin = <String, String>{
    // Cyrillic.
    'а': 'a', 'с': 'c', 'ԁ': 'd', 'е': 'e', 'һ': 'h', 'і': 'i', 'ј': 'j', //
    'к': 'k', 'ӏ': 'l', 'о': 'o', 'р': 'p', 'ԛ': 'q', 'ѕ': 's', 'у': 'y', //
    'х': 'x', 'ԝ': 'w', 'ь': 'b', //
    // Greek.
    'α': 'a', 'ε': 'e', 'ι': 'i', 'κ': 'k', 'ν': 'v', 'ο': 'o', 'ρ': 'p', //
    'τ': 't', 'υ': 'u', 'χ': 'x', //
    // Armenian.
    'ա': 'w', 'հ': 'h', 'ո': 'n', 'ս': 'u', 'ց': 'g', 'օ': 'o', 'զ': 'q', //
  };

  static LinkScript? _scriptOf(int c) {
    if ((c >= 0x61 && c <= 0x7A) ||
        (c >= 0x41 && c <= 0x5A) ||
        (c >= 0xC0 && c <= 0x24F && c != 0xD7 && c != 0xF7) ||
        (c >= 0x1E00 && c <= 0x1EFF)) {
      return LinkScript.latin;
    }
    if (c >= 0x400 && c <= 0x52F) {
      return LinkScript.cyrillic;
    }
    if (c >= 0x370 && c <= 0x3FF) {
      return LinkScript.greek;
    }
    if (c >= 0x530 && c <= 0x58F) {
      return LinkScript.armenian;
    }
    // Digits and hyphens belong to every alphabet.
    if ((c >= 0x30 && c <= 0x39) || c == 0x2D || c == 0x5F) {
      return null;
    }
    return LinkScript.other;
  }

  /// Latin letters that pass for plain ones, as browsers warn of them: a
  /// host otherwise in plain letters that has one is not what it seems.
  static const Map<String, String> _latinLookalikes = <String, String>{
    'ı': 'i', 'ȷ': 'j', 'ĸ': 'k', 'ł': 'l', 'ŀ': 'l', 'ø': 'o', 'đ': 'd', //
    'ħ': 'h', 'ƅ': 'b', 'ɡ': 'g', 'ꞵ': 'b', //
  };

  /// Top-level domains whose languages write these letters: there they
  /// are words, not disguises.
  static const Set<String> _latinLookalikeHomes = <String>{
    'tr', 'az', 'pl', 'no', 'dk', 'hr', 'mt', 'vn', //
  };

  /// Alphabets that mix with Latin in real names: Chinese, Japanese and
  /// Korean, as browsers allow.
  static bool _mixesWithLatin(int c) =>
      (c >= 0x3040 && c <= 0x30FF) || // Hiragana, Katakana
      (c >= 0x3400 && c <= 0x4DBF) || // Han extension A
      (c >= 0x4E00 && c <= 0x9FFF) || // Han
      (c >= 0xAC00 && c <= 0xD7AF) || // Hangul syllables
      (c >= 0x1100 && c <= 0x11FF) || // Hangul jamo
      (c >= 0x3130 && c <= 0x318F); // Hangul compatibility jamo

  /// Alphabets with letters that pass for Latin ones.
  static const Set<LinkScript> _confusable = <LinkScript>{
    LinkScript.cyrillic,
    LinkScript.greek,
    LinkScript.armenian,
  };

  static Lookalike? _lookalike(String host) {
    final List<String> labels = host.split('.');
    final bool home = _latinLookalikeHomes.contains(labels.last);
    for (final String label in labels) {
      // Plain letters with one that only passes for a plain one: `gıthub`.
      if (!home) {
        for (final int c in label.runes) {
          final String letter = String.fromCharCode(c);
          final String? latin = _latinLookalikes[letter];
          if (latin == null) {
            continue;
          }
          final bool restPlain = label.runes.every(
            (int r) =>
                r < 0x80 ||
                _latinLookalikes.containsKey(String.fromCharCode(r)),
          );
          if (restPlain) {
            return Lookalike(
              label: label,
              script: LinkScript.other,
              letter: letter,
              latin: latin,
            );
          }
        }
      }
      final Set<LinkScript> scripts = <LinkScript>{
        for (final int c in label.runes) ?_scriptOf(c),
      };
      final Set<LinkScript> others = scripts.intersection(_confusable);
      final bool latin = scripts.contains(LinkScript.latin);
      // Latin mixed with any alphabet but Chinese, Japanese and Korean:
      // browsers show such names in Punycode, as they deceive.
      if (latin && scripts.contains(LinkScript.other)) {
        for (final int c in label.runes) {
          if (_scriptOf(c) == LinkScript.other && !_mixesWithLatin(c)) {
            return Lookalike(
              label: label,
              script: LinkScript.other,
              letter: String.fromCharCode(c),
            );
          }
        }
      }
      if ((latin && others.isNotEmpty) || others.length > 1) {
        // Latin mixed with an alphabet that looks like it, or two such
        // alphabets: name the first letter that is not of the main one,
        // preferring one that looks Latin.
        final LinkScript main = latin ? LinkScript.latin : _first(label);
        Lookalike? any;
        for (final int c in label.runes) {
          final LinkScript? s = _scriptOf(c);
          if (s == null || s == main || !_confusable.contains(s)) {
            continue;
          }
          final String letter = String.fromCharCode(c);
          final Lookalike found = Lookalike(
            label: label,
            script: s,
            letter: letter,
            latin: _looksLatin[letter],
          );
          if (found.latin != null) {
            return found;
          }
          any ??= found;
        }
        return any;
      }
      if (!latin && others.length == 1 && scripts.length == 1) {
        // One alphabet whose every letter passes for Latin: `сосо.com`.
        final bool allLookLatin = label.runes.every(
          (int c) =>
              _scriptOf(c) == null ||
              _looksLatin.containsKey(String.fromCharCode(c)),
        );
        if (allLookLatin) {
          return Lookalike(label: label, script: others.single);
        }
      }
    }
    return null;
  }

  /// The alphabet of the first letter of [label] that has one.
  static LinkScript _first(String label) {
    for (final int c in label.runes) {
      if (_scriptOf(c) case final LinkScript s) {
        return s;
      }
    }
    return LinkScript.other;
  }
}
