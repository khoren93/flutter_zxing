// Punycode (RFC 3492): how a browser writes a host with letters outside
// ASCII, `аpple.com` as `xn--pple-43d.com`. The link check shows that form,
// because it is the address the browser really opens.

const int _base = 36;
const int _tMin = 1;
const int _tMax = 26;
const int _skew = 38;
const int _damp = 700;
const int _initialBias = 72;
const int _initialN = 128;
const int _maxCodePoint = 0x10FFFF;

/// The ACE prefix of an encoded label.
const String acePrefix = 'xn--';

int _adapt(int delta, int points, {required bool first}) {
  int d = first ? delta ~/ _damp : delta >> 1;
  d += d ~/ points;
  int k = 0;
  while (d > ((_base - _tMin) * _tMax) >> 1) {
    d ~/= _base - _tMin;
    k += _base;
  }
  return k + (_base - _tMin + 1) * d ~/ (d + _skew);
}

int _threshold(int k, int bias) => k <= bias
    ? _tMin
    : k >= bias + _tMax
    ? _tMax
    : k - bias;

String _digit(int d) => String.fromCharCode(d < 26 ? d + 0x61 : d + 0x16);

int? _value(int c) => switch (c) {
  >= 0x30 && <= 0x39 => c - 0x16,
  >= 0x41 && <= 0x5A => c - 0x41,
  >= 0x61 && <= 0x7A => c - 0x61,
  _ => null,
};

/// [label] in Punycode with the `xn--` prefix, or [label] itself when it is
/// ASCII.
String encodeLabel(String label) {
  final List<int> runes = label.runes.toList();
  if (runes.every((int c) => c < 0x80)) {
    return label;
  }
  final StringBuffer out = StringBuffer();
  for (final int c in runes) {
    if (c < 0x80) {
      out.writeCharCode(c);
    }
  }
  final int basic = out.length;
  int handled = basic;
  if (basic > 0) {
    out.write('-');
  }
  int n = _initialN;
  int delta = 0;
  int bias = _initialBias;
  while (handled < runes.length) {
    int m = _maxCodePoint;
    for (final int c in runes) {
      if (c >= n && c < m) {
        m = c;
      }
    }
    delta += (m - n) * (handled + 1);
    n = m;
    for (final int c in runes) {
      if (c < n) {
        delta++;
      }
      if (c == n) {
        int q = delta;
        for (int k = _base; ; k += _base) {
          final int t = _threshold(k, bias);
          if (q < t) {
            break;
          }
          out.write(_digit(t + (q - t) % (_base - t)));
          q = (q - t) ~/ (_base - t);
        }
        out.write(_digit(q));
        bias = _adapt(delta, handled + 1, first: handled == basic);
        delta = 0;
        handled++;
      }
    }
    delta++;
    n++;
  }
  return '$acePrefix$out';
}

/// The letters of an `xn--` [label], or `null` when it is not valid
/// Punycode. A label without the prefix is returned as it is.
String? decodeLabel(String label) {
  if (!label.toLowerCase().startsWith(acePrefix)) {
    return label;
  }
  final String input = label.substring(acePrefix.length);
  final int split = input.lastIndexOf('-');
  final List<int> output = split > 0
      ? input.substring(0, split).runes.toList()
      : <int>[];
  if (output.any((int c) => c >= 0x80)) {
    return null;
  }
  int i = 0;
  int n = _initialN;
  int bias = _initialBias;
  int at = split > 0 ? split + 1 : 0;
  while (at < input.length) {
    final int old = i;
    int w = 1;
    for (int k = _base; ; k += _base) {
      if (at >= input.length) {
        return null;
      }
      final int? digit = _value(input.codeUnitAt(at++));
      if (digit == null) {
        return null;
      }
      i += digit * w;
      if (i > _maxCodePoint * (output.length + 1)) {
        return null;
      }
      final int t = _threshold(k, bias);
      if (digit < t) {
        break;
      }
      w *= _base - t;
    }
    bias = _adapt(i - old, output.length + 1, first: old == 0);
    n += i ~/ (output.length + 1);
    i %= output.length + 1;
    if (n > _maxCodePoint) {
      return null;
    }
    output.insert(i, n);
    i++;
  }
  return String.fromCharCodes(output);
}

/// [host] with every label in Punycode: what the browser opens.
String hostToAscii(String host) =>
    host.split('.').map((String l) => encodeLabel(l.toLowerCase())).join('.');

/// [host] with every `xn--` label in letters; a label that does not decode
/// stays as it is.
String hostToUnicode(String host) =>
    host.split('.').map((String l) => decodeLabel(l) ?? l).join('.');
