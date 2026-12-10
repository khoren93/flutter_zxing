// fzx: the C ABI of the flutter_zxing engine, shared by every platform.
//
// The same source is compiled to a native library (called through dart:ffi)
// and to WebAssembly (called from a Web Worker). Every call returns its result
// as one flat little-endian buffer instead of dozens of getter calls, because
// crossing the Dart/JS boundary is expensive and FFI calls are not free
// either. One Dart parser reads the buffer on all platforms
// (lib/src/engine/result_codec.dart); the layout is described in fzx.cpp.
//
// A context is not thread-safe. Create one per isolate / worker.
//
// Bump FZX_ABI_VERSION on every change of a signature or of the result
// layout: the Dart side refuses to work with a library of another version,
// which catches a stale WebAssembly asset or a stale native build.

#ifndef FZX_H
#define FZX_H

#include <stdint.h>

// A build may define FZX_KEEP as nothing to export only what it lists
// (the zx_camera processor on the web).
#ifndef FZX_KEEP
#ifdef __EMSCRIPTEN__
#include <emscripten/emscripten.h>
#define FZX_KEEP EMSCRIPTEN_KEEPALIVE
#else
#define FZX_KEEP
#endif
#endif

#ifdef _WIN32
#define FZX_API __declspec(dllexport)
#else
#define FZX_API __attribute__((visibility("default"))) FZX_KEEP
#endif

#define FZX_ABI_VERSION 4

// fzx_read_file refuses images over this many pixels, or wider or taller
// than FZX_MAX_IMAGE_SIDE, with FZX_ERR_IMAGE and a message that starts with
// "Image too large": a small file can declare a huge image (a decompression
// bomb). zxing-cpp itself reads at most 65535 pixels a side.
#define FZX_MAX_IMAGE_PIXELS 128000000
#define FZX_MAX_IMAGE_SIDE 65535

#ifdef __cplusplus
extern "C" {
#endif

typedef struct fzx_ctx fzx_ctx;

// Reader option flags (`flags` of fzx_read / fzx_read_file).
enum {
	FZX_TRY_HARDER = 1 << 0,
	FZX_TRY_ROTATE = 1 << 1,
	FZX_TRY_INVERT = 1 << 2,
	FZX_TRY_DOWNSCALE = 1 << 3,
	FZX_IS_PURE = 1 << 4,
	FZX_RETURN_ERRORS = 1 << 5,
	FZX_VALIDATE_OPTIONAL_CHECKSUM = 1 << 6,
	// Read RGBA, BGRA and image files as zxing-cpp does, without alpha: the
	// 3.x API. Otherwise pixels that are not opaque are put on white.
	FZX_IGNORE_ALPHA = 1 << 7,
	// Bits 8-11: zxing-cpp TextMode + 1 for the barcode text; 0 is the
	// default, TextMode::HRI. The corpus tests use TextMode::Plain to compare
	// with zxing-cpp's expected results the way its own blackbox tests do.
	FZX_TEXT_MODE_SHIFT = 8,
	FZX_TEXT_MODE_MASK = 0xF << 8,
	// Bits 12-13: EAN-2/EAN-5 add-on symbols, zxing-cpp EanAddOnSymbol
	// (0 ignore, 1 read, 2 require).
	FZX_EAN_ADD_ON_SHIFT = 12,
	FZX_EAN_ADD_ON_MASK = 0x3 << 12,
	// Bits 14-15: zxing-cpp downscaleFactor - 1 (1: 2, 2: 3, 3: 4); 0 is the
	// default. Bits 16-27: downscaleThreshold in pixels; 0 is the default.
	// For the example's diagnostics page, not part of the public API.
	FZX_DOWNSCALE_FACTOR_SHIFT = 14,
	FZX_DOWNSCALE_FACTOR_MASK = 0x3 << 14,
	FZX_DOWNSCALE_THRESHOLD_SHIFT = 16,
	FZX_DOWNSCALE_THRESHOLD_MASK = 0xFFF << 16,
	// zxing-cpp tryDenoise: also read 2D codes after a morphological closing.
	FZX_TRY_DENOISE = 1 << 28,
};

// Binarizers, in zxing-cpp's order.
enum {
	FZX_BINARIZER_LOCAL_AVERAGE = 0,
	FZX_BINARIZER_GLOBAL_HISTOGRAM = 1,
	FZX_BINARIZER_FIXED_THRESHOLD = 2,
	FZX_BINARIZER_BOOL_CAST = 3,
};

// Pixel layouts accepted by fzx_read.
enum {
	FZX_PIX_LUM = 0,
	FZX_PIX_RGB = 1,
	FZX_PIX_RGBA = 2,
	FZX_PIX_BGRA = 3,
};

// Error codes. Every call that can fail returns one of these (< 0), and
// fzx_error() describes the failure.
enum {
	FZX_ERR_ARGUMENT = -1, // invalid argument (unknown format name, bad pixel geometry...)
	FZX_ERR_IMAGE = -2,    // fzx_read_file: the bytes are not an image stb_image can decode
	FZX_ERR_WRITE = -3,    // fzx_write: the data cannot be encoded in the requested format
	FZX_ERR_NO_WRITER = -4, // fzx_write: this build has no writer (the reader-only WebAssembly module)
	FZX_ERR_INTERNAL = -5, // anything else
};

FZX_API int fzx_abi_version(void);

// The zxing-cpp version, e.g. "3.2.1".
FZX_API const char* fzx_version(void);

// Whether this build can create barcodes (1) or only read them (0).
FZX_API int fzx_has_writer(void);

FZX_API fzx_ctx* fzx_new(void);
FZX_API void fzx_free(fzx_ctx* ctx);

// A buffer owned by the context, at least `size` bytes (and never NULL for a
// `size` of 0), reused across calls. Callers write pixels or file bytes here
// to avoid an allocation per frame. NULL if the allocation failed.
FZX_API uint8_t* fzx_input(fzx_ctx* ctx, int size);

// Reader options, passed with every call so that one context can serve
// readers with different settings:
//   formats         comma separated zxing-cpp format names ("QRCode,EAN13");
//                   NULL or "" means all formats. The parsed list is cached,
//                   so passing the same string again costs a strcmp.
//   flags           FZX_TRY_* / FZX_IS_PURE / ... bits
//   binarizer       FZX_BINARIZER_*
//   max_symbols     stop after this many barcodes; 0 means no limit.
//                   1 stops at the first barcode, which on large photos is
//                   often ten times faster than an exhaustive search.
//   min_line_count  linear barcodes: scan lines that must agree (>= 1)
//   character_set   zxing-cpp CharacterSet of barcodes that declare none;
//                   0 (Unknown) lets zxing-cpp guess

// Decodes raw pixels: `size` bytes at `data`, at least what the geometry
// needs (FZX_ERR_ARGUMENT otherwise). `row_stride` <= 0 means tightly packed
// rows. `crop_w`/`crop_h` <= 0 means the whole image. Positions in the result
// are in the coordinates of the full (uncropped) image. The alpha of RGBA and
// BGRA pixels is straight (not premultiplied); pixels that are not opaque
// are put on white, so a transparent background reads as light.
// Returns the number of barcodes (result layout "barcodes"), or an FZX_ERR_*.
FZX_API int fzx_read(fzx_ctx* ctx, const uint8_t* data, int size, int width, int height, int row_stride,
					 int pix_format, int crop_l, int crop_t, int crop_w, int crop_h, const char* formats,
					 uint32_t flags, int binarizer, int max_symbols, int min_line_count, int character_set);

// Decodes an encoded image (JPEG, PNG, GIF, BMP via stb_image) at full
// resolution, without lossy pre-scaling: zxing-cpp's tryDownscale handles
// big images. Transparent pixels are put on white. Images larger than
// FZX_MAX_IMAGE_PIXELS / FZX_MAX_IMAGE_SIDE are refused before decoding.
// Returns the number of barcodes or an FZX_ERR_*.
FZX_API int fzx_read_file(fzx_ctx* ctx, const uint8_t* data, int size, const char* formats, uint32_t flags,
						  int binarizer, int max_symbols, int min_line_count, int character_set);

// Joins the parts of a structured append sequence the way zxing-cpp's
// MergeStructuredAppendSequence does: each part keeps the encodings its
// segments were read with, and an encoding of one part carries over to the
// next. `data` holds the parts in sequence order, each as
//   u32 length, bytes
// where the bytes are the part's "merge" field of the "barcodes" layout.
// `character_set` as for fzx_read. Result layout "merged". Returns 0 or an
// FZX_ERR_*.
FZX_API int fzx_merge(fzx_ctx* ctx, const uint8_t* data, int size, int character_set);

// Encodes `data` into a barcode symbol (result layout "symbol").
//   binary   0: `data` is UTF-8 text, 1: raw bytes (byte mode)
//   format   a writable zxing-cpp format name ("QRCode")
//   options  zxing-cpp creator options ("ecLevel=H, version=4, gs1"), may be NULL
// Returns 0 or an FZX_ERR_*.
FZX_API int fzx_write(fzx_ctx* ctx, const uint8_t* data, int size, int binary, const char* format,
					  const char* options);

// Result of the last successful call. Valid until the next call on the same context.
FZX_API const uint8_t* fzx_result(fzx_ctx* ctx);
FZX_API int fzx_result_size(fzx_ctx* ctx);

// Message of the last failed call, "" if there was none.
FZX_API const char* fzx_error(fzx_ctx* ctx);

#ifdef __cplusplus
}
#endif

#endif
