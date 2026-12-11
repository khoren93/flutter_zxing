import 'dart:typed_data';

// Raw LZMA1, as PAY by square uses it: no stream header, the size of the
// data known beforehand, lc=3, lp=0, pb=2 and a dictionary of 128 KiB.
//
// The decoder follows the reference decoder of the LZMA SDK (LzmaSpec.cpp,
// public domain) and reads what any LZMA1 encoder writes. The encoder is
// small rather than strong: literals and greedy matches only. Payment codes
// are a few hundred bytes, where a better match search would save a few
// characters at most.
//
// Values are kept below 2^32 and masked after shifts, so that the code works
// the same with the 64-bit integers of the VM and the doubles of the web.

const int _mask32 = 0xFFFFFFFF;
const int _top = 0x1000000;
const int _bitModelTotal = 0x800;
const int _moveBits = 5;
const int _probInit = _bitModelTotal >> 1;
const int _states = 12;
const int _posStatesMax = 16;
const int _matchMinLength = 2;
const int _matchMaxLength = 273;
const int _endPosModelIndex = 14;
const int _fullDistances = 1 << (_endPosModelIndex >> 1);
const int _alignBits = 4;
const int _lengthToPosStates = 4;

/// How far back the encoder looks for a match: payment codes are far
/// shorter, and the search stays linear in the size of the data.
const int _searchWindow = 4096;

/// The literal, match and distance coding parameters of an LZMA1 stream.
class LzmaProperties {
  /// Creates the properties; PAY by square uses the defaults.
  const LzmaProperties({this.lc = 3, this.lp = 0, this.pb = 2});

  /// Literal context bits: high bits of the previous byte.
  final int lc;

  /// Literal position bits.
  final int lp;

  /// Position bits.
  final int pb;
}

/// The probabilities both sides model, in the order of the reference
/// decoder.
class _Model {
  _Model(LzmaProperties p) : literals = _probs(0x300 << (p.lc + p.lp));

  final Uint16List literals;
  final Uint16List isMatch = _probs(_states << 4);
  final Uint16List isRep = _probs(_states);
  final Uint16List isRepG0 = _probs(_states);
  final Uint16List isRepG1 = _probs(_states);
  final Uint16List isRepG2 = _probs(_states);
  final Uint16List isRep0Long = _probs(_states << 4);
  final List<Uint16List> posSlot = <Uint16List>[
    for (int i = 0; i < _lengthToPosStates; i++) _probs(1 << 6),
  ];
  final Uint16List posSpecial = _probs(1 + _fullDistances - _endPosModelIndex);
  final Uint16List align = _probs(1 << _alignBits);
  final _LengthModel length = _LengthModel();
  final _LengthModel repLength = _LengthModel();

  static Uint16List _probs(int n) => Uint16List(n)..fillRange(0, n, _probInit);
}

class _LengthModel {
  final Uint16List choice = _Model._probs(2);
  final List<Uint16List> low = <Uint16List>[
    for (int i = 0; i < _posStatesMax; i++) _Model._probs(1 << 3),
  ];
  final List<Uint16List> mid = <Uint16List>[
    for (int i = 0; i < _posStatesMax; i++) _Model._probs(1 << 3),
  ];
  final Uint16List high = _Model._probs(1 << 8);
}

int _nextState(int state, {required int kind}) => switch (kind) {
  0 => state < 4 ? 0 : (state < 10 ? state - 3 : state - 6), // literal
  1 => state < 7 ? 7 : 10, // match
  2 => state < 7 ? 8 : 11, // rep match
  _ => state < 7 ? 9 : 11, // short rep
};

// --- Decoding ----------------------------------------------------------------------

class _RangeDecoder {
  _RangeDecoder(this._input) {
    if (_next() != 0) {
      throw const FormatException('Not an LZMA stream');
    }
    for (int i = 0; i < 4; i++) {
      _code = ((_code << 8) | _next()) & _mask32;
    }
    if (_code == _range) {
      throw const FormatException('Corrupt LZMA stream');
    }
  }

  final List<int> _input;
  int _pos = 0;
  int _range = _mask32;
  int _code = 0;

  int _next() {
    if (_pos >= _input.length) {
      throw const FormatException('LZMA stream ends too early');
    }
    return _input[_pos++];
  }

  void _normalize() {
    if (_range < _top) {
      _range = (_range << 8) & _mask32;
      _code = ((_code << 8) | _next()) & _mask32;
    }
  }

  int bit(Uint16List probs, int i) {
    final int prob = probs[i];
    final int bound = (_range >>> 11) * prob;
    final int result;
    if (_code < bound) {
      probs[i] = prob + ((_bitModelTotal - prob) >> _moveBits);
      _range = bound;
      result = 0;
    } else {
      probs[i] = prob - (prob >> _moveBits);
      _code -= bound;
      _range -= bound;
      result = 1;
    }
    _normalize();
    return result;
  }

  int directBits(int count) {
    int result = 0;
    for (int i = 0; i < count; i++) {
      _range >>>= 1;
      int b = 0;
      if (_code >= _range) {
        _code -= _range;
        b = 1;
      }
      result = result * 2 + b;
      _normalize();
    }
    return result;
  }

  int tree(Uint16List probs, int bits, [int offset = 0]) {
    int m = 1;
    for (int i = 0; i < bits; i++) {
      m = (m << 1) | bit(probs, offset + m);
    }
    return m - (1 << bits);
  }

  int reverseTree(Uint16List probs, int bits, [int offset = 0]) {
    int m = 1;
    int symbol = 0;
    for (int i = 0; i < bits; i++) {
      final int b = bit(probs, offset + m);
      m = (m << 1) | b;
      symbol |= b << i;
    }
    return symbol;
  }

  int length(_LengthModel model, int posState) {
    if (bit(model.choice, 0) == 0) {
      return tree(model.low[posState], 3);
    }
    if (bit(model.choice, 1) == 0) {
      return 8 + tree(model.mid[posState], 3);
    }
    return 16 + tree(model.high, 8);
  }
}

/// Decodes the raw LZMA1 stream [input] into [size] bytes.
///
/// Stops after [size] bytes, so a stream with or without an end marker
/// reads; one that ends early, refers to data before its start or has an
/// end marker before [size] bytes throws a [FormatException].
Uint8List lzmaDecode(
  List<int> input,
  int size, {
  LzmaProperties properties = const LzmaProperties(),
}) {
  final Uint8List out = Uint8List(size);
  if (size == 0) {
    return out;
  }
  final _RangeDecoder rc = _RangeDecoder(input);
  final _Model m = _Model(properties);
  final int pbMask = (1 << properties.pb) - 1;
  final int lpMask = (1 << properties.lp) - 1;
  final int lc = properties.lc;
  int state = 0;
  int rep0 = 0;
  int rep1 = 0;
  int rep2 = 0;
  int rep3 = 0;
  int pos = 0;
  while (pos < size) {
    final int posState = pos & pbMask;
    if (rc.bit(m.isMatch, (state << 4) + posState) == 0) {
      final int previous = pos > 0 ? out[pos - 1] : 0;
      final int base =
          0x300 * (((pos & lpMask) << lc) + (previous >> (8 - lc)));
      int symbol = 1;
      if (state >= 7) {
        int matchByte = out[pos - rep0 - 1];
        do {
          final int matchBit = (matchByte >> 7) & 1;
          matchByte = (matchByte << 1) & 0xFF;
          final int b = rc.bit(
            m.literals,
            base + ((1 + matchBit) << 8) + symbol,
          );
          symbol = (symbol << 1) | b;
          if (matchBit != b) {
            break;
          }
        } while (symbol < 0x100);
      }
      while (symbol < 0x100) {
        symbol = (symbol << 1) | rc.bit(m.literals, base + symbol);
      }
      out[pos++] = symbol - 0x100;
      state = _nextState(state, kind: 0);
      continue;
    }
    int length;
    if (rc.bit(m.isRep, state) != 0) {
      if (pos == 0) {
        throw const FormatException('Corrupt LZMA stream');
      }
      if (rc.bit(m.isRepG0, state) == 0) {
        if (rc.bit(m.isRep0Long, (state << 4) + posState) == 0) {
          state = _nextState(state, kind: 3);
          out[pos] = out[pos - rep0 - 1];
          pos++;
          continue;
        }
      } else {
        final int distance;
        if (rc.bit(m.isRepG1, state) == 0) {
          distance = rep1;
        } else {
          if (rc.bit(m.isRepG2, state) == 0) {
            distance = rep2;
          } else {
            distance = rep3;
            rep3 = rep2;
          }
          rep2 = rep1;
        }
        rep1 = rep0;
        rep0 = distance;
      }
      length = rc.length(m.repLength, posState);
      state = _nextState(state, kind: 2);
    } else {
      rep3 = rep2;
      rep2 = rep1;
      rep1 = rep0;
      length = rc.length(m.length, posState);
      state = _nextState(state, kind: 1);
      rep0 = _decodeDistance(rc, m, length);
      if (rep0 == _mask32) {
        throw const FormatException('LZMA stream ends too early');
      }
    }
    if (rep0 >= pos) {
      throw const FormatException('Corrupt LZMA stream');
    }
    length += _matchMinLength;
    if (length > size - pos) {
      throw const FormatException('LZMA stream longer than its size');
    }
    for (int i = 0; i < length; i++) {
      out[pos] = out[pos - rep0 - 1];
      pos++;
    }
  }
  return out;
}

int _decodeDistance(_RangeDecoder rc, _Model m, int length) {
  final int lengthState = length < _lengthToPosStates - 1
      ? length
      : _lengthToPosStates - 1;
  final int slot = rc.tree(m.posSlot[lengthState], 6);
  if (slot < 4) {
    return slot;
  }
  final int directBits = (slot >> 1) - 1;
  int distance = (2 | (slot & 1)) * (1 << directBits);
  if (slot < _endPosModelIndex) {
    distance += rc.reverseTree(m.posSpecial, directBits, distance - slot);
  } else {
    distance += rc.directBits(directBits - _alignBits) * (1 << _alignBits);
    distance += rc.reverseTree(m.align, _alignBits);
  }
  return distance;
}

// --- Encoding ----------------------------------------------------------------------

class _RangeEncoder {
  final BytesBuilder out = BytesBuilder(copy: false);

  // Up to 2^33: plain arithmetic, no bit operations, so that the web keeps
  // the carry.
  int _low = 0;
  int _range = _mask32;
  int _cache = 0;
  int _cacheSize = 1;

  void _shiftLow() {
    if (_low < 0xFF000000 || _low >= 0x100000000) {
      final int carry = _low >= 0x100000000 ? 1 : 0;
      int temp = _cache;
      do {
        out.addByte((temp + carry) & 0xFF);
        temp = 0xFF;
      } while (--_cacheSize != 0);
      _cache = (_low ~/ 0x1000000) & 0xFF;
    }
    _cacheSize++;
    _low = (_low % 0x1000000) * 256;
  }

  void bit(Uint16List probs, int i, int b) {
    final int prob = probs[i];
    final int bound = (_range >>> 11) * prob;
    if (b == 0) {
      _range = bound;
      probs[i] = prob + ((_bitModelTotal - prob) >> _moveBits);
    } else {
      _low += bound;
      _range -= bound;
      probs[i] = prob - (prob >> _moveBits);
    }
    while (_range < _top) {
      _range = (_range << 8) & _mask32;
      _shiftLow();
    }
  }

  void directBits(int value, int count) {
    for (int i = count - 1; i >= 0; i--) {
      _range >>>= 1;
      if ((value >> i) & 1 == 1) {
        _low += _range;
      }
      while (_range < _top) {
        _range = (_range << 8) & _mask32;
        _shiftLow();
      }
    }
  }

  void tree(Uint16List probs, int bits, int symbol, [int offset = 0]) {
    int m = 1;
    for (int i = bits - 1; i >= 0; i--) {
      final int b = (symbol >> i) & 1;
      bit(probs, offset + m, b);
      m = (m << 1) | b;
    }
  }

  void reverseTree(Uint16List probs, int bits, int symbol, [int offset = 0]) {
    int m = 1;
    for (int i = 0; i < bits; i++) {
      final int b = (symbol >> i) & 1;
      bit(probs, offset + m, b);
      m = (m << 1) | b;
    }
  }

  void length(_LengthModel model, int length, int posState) {
    if (length < 8) {
      bit(model.choice, 0, 0);
      tree(model.low[posState], 3, length);
    } else if (length < 16) {
      bit(model.choice, 0, 1);
      bit(model.choice, 1, 0);
      tree(model.mid[posState], 3, length - 8);
    } else {
      bit(model.choice, 0, 1);
      bit(model.choice, 1, 1);
      tree(model.high, 8, length - 16);
    }
  }

  Uint8List finish() {
    for (int i = 0; i < 5; i++) {
      _shiftLow();
    }
    return out.takeBytes();
  }
}

/// The longest earlier copy of the bytes at [pos], as (length, distance - 1);
/// length 0 when there is none worth a match.
(int, int) _longestMatch(List<int> data, int pos) {
  final int limit = data.length - pos < _matchMaxLength
      ? data.length - pos
      : _matchMaxLength;
  int bestLength = 0;
  int bestDistance = 0;
  final int first = pos > _searchWindow ? pos - _searchWindow : 0;
  for (int from = pos - 1; from >= first; from--) {
    int n = 0;
    while (n < limit && data[from + n] == data[pos + n]) {
      n++;
    }
    if (n > bestLength) {
      bestLength = n;
      bestDistance = pos - from - 1;
      if (n == limit) {
        break;
      }
    }
  }
  // Two bytes cost more as a match than as literals, three far away too.
  if (bestLength < 3 || (bestLength == 3 && bestDistance >= 0x80)) {
    return (0, 0);
  }
  return (bestLength, bestDistance);
}

int _slotOf(int distance) {
  if (distance < 4) {
    return distance;
  }
  final int top = distance.bitLength - 1;
  return (top << 1) | ((distance >> (top - 1)) & 1);
}

/// Encodes [data] as a raw LZMA1 stream without an end marker: the reader
/// needs the size of [data], which PAY by square stores next to it.
///
/// Literals and greedy matches, searched through all of [data]: meant for
/// payloads of a few kilobytes at most.
Uint8List lzmaEncode(
  List<int> data, {
  LzmaProperties properties = const LzmaProperties(),
}) {
  final _RangeEncoder rc = _RangeEncoder();
  final _Model m = _Model(properties);
  final int pbMask = (1 << properties.pb) - 1;
  final int lpMask = (1 << properties.lp) - 1;
  final int lc = properties.lc;
  int state = 0;
  int rep0 = 0;
  int pos = 0;
  while (pos < data.length) {
    final int posState = pos & pbMask;
    final (int length, int distance) = _longestMatch(data, pos);
    if (length == 0) {
      rc.bit(m.isMatch, (state << 4) + posState, 0);
      final int previous = pos > 0 ? data[pos - 1] : 0;
      final int base =
          0x300 * (((pos & lpMask) << lc) + (previous >> (8 - lc)));
      final int byte = data[pos];
      int symbol = 1;
      bool matched = state >= 7;
      final int matchByte = matched ? data[pos - rep0 - 1] : 0;
      for (int i = 7; i >= 0; i--) {
        final int b = (byte >> i) & 1;
        if (matched) {
          final int matchBit = (matchByte >> i) & 1;
          rc.bit(m.literals, base + ((1 + matchBit) << 8) + symbol, b);
          matched = matchBit == b;
        } else {
          rc.bit(m.literals, base + symbol, b);
        }
        symbol = (symbol << 1) | b;
      }
      state = _nextState(state, kind: 0);
      pos++;
      continue;
    }
    rc.bit(m.isMatch, (state << 4) + posState, 1);
    rc.bit(m.isRep, state, 0);
    final int lengthCode = length - _matchMinLength;
    rc.length(m.length, lengthCode, posState);
    state = _nextState(state, kind: 1);
    final int lengthState = lengthCode < _lengthToPosStates - 1
        ? lengthCode
        : _lengthToPosStates - 1;
    final int slot = _slotOf(distance);
    rc.tree(m.posSlot[lengthState], 6, slot);
    if (slot >= 4) {
      final int directBits = (slot >> 1) - 1;
      final int base = (2 | (slot & 1)) << directBits;
      final int reduced = distance - base;
      if (slot < _endPosModelIndex) {
        rc.reverseTree(m.posSpecial, directBits, reduced, base - slot);
      } else {
        rc.directBits(reduced >> _alignBits, directBits - _alignBits);
        rc.reverseTree(m.align, _alignBits, reduced & ((1 << _alignBits) - 1));
      }
    }
    rep0 = distance;
    pos += length;
  }
  return rc.finish();
}
