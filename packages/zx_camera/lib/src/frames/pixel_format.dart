/// The layout of pixels in memory. More may be added, as cameras come to
/// deliver them: handle those you do not know with `_`.
enum ZxPixelFormat {
  /// 8 bits of brightness per pixel. The brightness of a camera frame is its
  /// first plane, so this costs nothing to read.
  gray,

  /// YUV 4:2:0 in three planes, Y, U and V, with any strides. Only frames come
  /// in it; [nv12], [nv21] and [i420] are special cases of it.
  yuv420,

  /// YUV 4:2:0: Y, then interleaved U and V. Apple platforms.
  nv12,

  /// YUV 4:2:0: Y, then interleaved V and U. Most Android devices.
  nv21,

  /// YUV 4:2:0: Y, U and V one after the other.
  i420,

  /// 3 bytes per pixel: red, green, blue. Only converted images come in it.
  rgb,

  /// 4 bytes per pixel: red, green, blue, alpha.
  rgba,

  /// 4 bytes per pixel: blue, green, red, alpha.
  bgra,
}

/// How YUV values become colors. More may be added: handle those you do not
/// know with `_`.
enum ZxColorMatrix {
  /// ITU-R BT.601.
  bt601,

  /// ITU-R BT.709.
  bt709,

  /// ITU-R BT.2020.
  bt2020,
}
