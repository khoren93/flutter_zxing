// fzx_camera: the engine as a frame processor of zx_camera.
//
// zx_camera hands each camera frame, where it is in memory, to the processor
// on a thread of its own (native/zxc_processor.h, a copy of zx_camera's). The
// processor reads the barcodes in a window of the frame and wakes Dart only
// with what it found, and once when the codes are gone.
//
// Messages, from Dart (all little-endian; str = u32 length + UTF-8):
//
//   u32 version = FZX_CAMERA_VERSION, u32 kind, then by kind:
//   1 settings
//     u32 flags, i32 binarizer, i32 max symbols, i32 min line count,
//     i32 character set                    (as fzx_read takes them)
//     u32 mode                             FZX_CAMERA_ONCE | _SAMPLES | _PIXELS
//     f64 left, top, right, bottom         the window, in fractions of the
//                                          picture the preview shows, the
//                                          margin around what the screen
//                                          shows included; 0, 0, 1, 1: all
//     str formats                          as fzx_read takes them
//   2 go on: read again after a find in FZX_CAMERA_ONCE mode
//   3 colors: send the colors of the next frame
//
// Until the first settings, the processor reads every format in the whole
// frame with the flags of EngineReadOptions in Dart. A message it does not know is reported through context->fail.
//
// Results, to Dart:
//
//   u32 version = FZX_CAMERA_VERSION, u32 parts   FZX_CAMERA_HAS_*
//   i64 time (ns), u64 sequence                    of the frame
//   i32 width, height, rotation, mirrored          of the frame
//   i32 x, y, width, height                        the window in its pixels;
//                                                  all 0 if nothing of it is
//                                                  in the frame
//   i32 microseconds of the read                   -1: not read (waiting for
//                                                  "go on", or no window)
//   FZX_CAMERA_HAS_BARCODES: u32 size, then fzx's "barcodes" result (see
//     fzx.cpp), in the pixels of the whole frame
//   FZX_CAMERA_HAS_CUT: i32 x, y, width, height, then width * height bytes:
//     the brightness of the frame around the codes, rows without padding
//   FZX_CAMERA_HAS_COLORS: i32 format (ZXC_FORMAT_I420, _GRAY, _RGBA or
//     _BGRA), width, height, color matrix, full range, then the planes
//     without padding: the frame at most FZX_CAMERA_COLORS_SIDE pixels on its
//     longer side, every n-th pixel
//   FZX_CAMERA_HAS_PIXELS: as FZX_CAMERA_HAS_CUT, of the window read: the
//     brightness the engine read, to record the frame while debugging
//
// When it sends one:
//   - a frame with barcodes;
//   - the first frame read without any after one with them, so that the
//     outlines go out;
//   - in FZX_CAMERA_SAMPLES mode, every frame;
//   - in FZX_CAMERA_PIXELS mode, every frame read, with its window;
//   - the next frame after a "colors" message.
// FZX_CAMERA_ONCE: after a frame with barcodes, which also brings its colors,
// frames are not read until "go on".

#ifndef FZX_CAMERA_H
#define FZX_CAMERA_H

#include "fzx.h"
#include "zxc_processor.h"

#define FZX_CAMERA_VERSION 1

// The longer side of the colors a result brings, at most.
#define FZX_CAMERA_COLORS_SIDE 1280

#ifdef __cplusplus
extern "C" {
#endif

enum {
	FZX_CAMERA_SETTINGS = 1,
	FZX_CAMERA_GO_ON = 2,
	FZX_CAMERA_COLORS = 3,
};

enum {
	FZX_CAMERA_ONCE = 1 << 0,
	FZX_CAMERA_SAMPLES = 1 << 1,
	FZX_CAMERA_PIXELS = 1 << 2,
};

enum {
	FZX_CAMERA_HAS_BARCODES = 1 << 0,
	FZX_CAMERA_HAS_CUT = 1 << 1,
	FZX_CAMERA_HAS_COLORS = 1 << 2,
	FZX_CAMERA_HAS_PIXELS = 1 << 3,
};

// The ABI of zx_camera processors this library was built for:
// ZXC_ABI_VERSION of its copy of zxc_processor.h.
FZX_API int fzx_camera_abi_version(void);

// A new processor, to hand to zx_camera, which destroys it. NULL if memory
// ran out.
FZX_API zxc_processor* fzx_camera_create(void);

#ifdef __cplusplus
}
#endif

#endif
