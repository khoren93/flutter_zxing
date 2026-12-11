// fzx_camera: the engine as a frame processor of zx_camera. See fzx_camera.h.
//
// zx_camera calls message() and process() on one thread, one at a time: the
// settings need no lock.

#include "fzx_camera.h"

#include "fzx_internal.h"

#include <algorithm>
#include <chrono>
#include <cmath>
#include <cstring>
#include <new>
#include <stdexcept>
#include <string>
#include <vector>

namespace {

// Frames in a row the engine may fail on before the processor gives up, as
// the scanner did (_maxEngineFailures in scanner_controller.dart).
constexpr int kMaxFailures = 3;

// Until the first settings: those of EngineReadOptions in Dart.
struct Settings
{
	uint32_t flags = FZX_TRY_HARDER | FZX_TRY_ROTATE | FZX_TRY_INVERT | FZX_TRY_DOWNSCALE;
	int32_t binarizer = FZX_BINARIZER_LOCAL_AVERAGE;
	int32_t maxSymbols = 0;
	int32_t minLineCount = 2;
	int32_t characterSet = 0;
	uint32_t mode = 0;
	double left = 0, top = 0, right = 1, bottom = 1;
	std::string formats;
};

// zx_camera holds a pointer to the zxc_processor part.
struct Camera : zxc_processor
{
	fzx_ctx* ctx = nullptr;
	Settings settings;
	// FZX_CAMERA_ONCE: found, not to read until "go on".
	bool waiting = false;
	// The last frame read had barcodes.
	bool hadBarcodes = false;
	// A "colors" message asks for those of the next frame.
	bool wantsColors = false;
	// Frames in a row the engine failed on.
	int failures = 0;
	std::vector<uint8_t> out;
	// The brightness of a frame whose pixels are not next to each other.
	std::vector<uint8_t> lum;
};

Camera* of(zxc_processor* self)
{
	return static_cast<Camera*>(self);
}

// Little-endian values out of a message, which may be cut short.
struct Reader
{
	const uint8_t* p;
	const uint8_t* end;

	void need(size_t n) const
	{
		if (static_cast<size_t>(end - p) < n)
			throw std::invalid_argument("the message is cut short");
	}
	uint32_t u32()
	{
		need(4);
		uint32_t v;
		std::memcpy(&v, p, 4);
		p += 4;
		return v;
	}
	int32_t i32() { return static_cast<int32_t>(u32()); }
	double f64()
	{
		need(8);
		double v;
		std::memcpy(&v, p, 8);
		p += 8;
		return v;
	}
	std::string str()
	{
		const uint32_t n = u32();
		need(n);
		std::string v(reinterpret_cast<const char*>(p), n);
		p += n;
		return v;
	}
};

struct Writer
{
	std::vector<uint8_t>& b;

	void bytes(const void* data, size_t size)
	{
		const auto* from = static_cast<const uint8_t*>(data);
		b.insert(b.end(), from, from + size);
	}
	void u32(uint32_t v) { bytes(&v, 4); }
	void i32(int32_t v) { bytes(&v, 4); }
	void i64(int64_t v) { bytes(&v, 8); }
	void u64(uint64_t v) { bytes(&v, 8); }
};

bool isYuv(int32_t format)
{
	return format >= ZXC_FORMAT_YUV420 && format <= ZXC_FORMAT_I420;
}

// The whole pixels around the codes to cut out: as cutArea of
// lib/src/scanning/snapshot.dart, which the tests compare it with. False if
// they are outside the frame.
bool cutArea(const std::vector<FzxBox>& boxes, int32_t width, int32_t height, int32_t area[4])
{
	if (boxes.empty())
		return false;
	double l = 0, t = 0, r = 0, b = 0;
	bool first = true;
	for (const FzxBox& box : boxes) {
		const double x0 = *std::min_element(box.x, box.x + 4), x1 = *std::max_element(box.x, box.x + 4);
		const double y0 = *std::min_element(box.y, box.y + 4), y1 = *std::max_element(box.y, box.y + 4);
		// A matrix code: a third of its size for the quiet zone. A linear one
		// is known by lines across its bars, anywhere from top to bottom.
		const double reach = std::max(x1 - x0, y1 - y0) * (box.linear ? 0.9 : 0.35);
		if (first) {
			l = x0 - reach, t = y0 - reach, r = x1 + reach, b = y1 + reach;
			first = false;
		} else {
			l = std::min(l, x0 - reach), t = std::min(t, y0 - reach);
			r = std::max(r, x1 + reach), b = std::max(b, y1 + reach);
		}
	}
	l = std::max(l, 0.0), t = std::max(t, 0.0);
	r = std::min(r, static_cast<double>(width)), b = std::min(b, static_cast<double>(height));
	if (r - l < 2 || b - t < 2)
		return false;
	area[0] = static_cast<int32_t>(std::floor(l));
	area[1] = static_cast<int32_t>(std::floor(t));
	area[2] = static_cast<int32_t>(std::ceil(r)) - area[0];
	area[3] = static_cast<int32_t>(std::ceil(b)) - area[1];
	return true;
}

// The brightness of a pixel of the frame.
uint8_t lumAt(const zxc_frame& frame, int32_t x, int32_t y)
{
	const zxc_plane& plane = frame.planes[0];
	const uint8_t* p = plane.data + static_cast<ptrdiff_t>(y) * plane.row_stride
					   + static_cast<ptrdiff_t>(x) * plane.pixel_stride;
	if (frame.format == ZXC_FORMAT_RGBA || frame.format == ZXC_FORMAT_BGRA) {
		const bool bgr = frame.format == ZXC_FORMAT_BGRA;
		const int red = p[bgr ? 2 : 0], green = p[1], blue = p[bgr ? 0 : 2];
		return static_cast<uint8_t>((red * 77 + green * 150 + blue * 29) >> 8);
	}
	return *p;
}

void writeCut(Writer& w, const zxc_frame& frame, const int32_t area[4])
{
	for (int i = 0; i < 4; i++)
		w.i32(area[i]);
	const size_t at = w.b.size();
	w.b.resize(at + static_cast<size_t>(area[2]) * static_cast<size_t>(area[3]));
	uint8_t* to = w.b.data() + at;
	for (int32_t y = 0; y < area[3]; y++)
		for (int32_t x = 0; x < area[2]; x++)
			*to++ = lumAt(frame, area[0] + x, area[1] + y);
}

// Every n-th pixel of the frame, at most FZX_CAMERA_COLORS_SIDE on its longer
// side: YUV as I420, the others as they are.
void writeColors(Writer& w, const zxc_frame& frame)
{
	const int32_t side = std::max(frame.width, frame.height);
	const int32_t n = (side + FZX_CAMERA_COLORS_SIDE - 1) / FZX_CAMERA_COLORS_SIDE;
	const int32_t width = (frame.width + n - 1) / n, height = (frame.height + n - 1) / n;
	const bool yuv = isYuv(frame.format) && frame.plane_count >= 3;
	const bool rgb = frame.format == ZXC_FORMAT_RGBA || frame.format == ZXC_FORMAT_BGRA;
	w.i32(yuv ? ZXC_FORMAT_I420 : rgb ? frame.format : ZXC_FORMAT_GRAY);
	w.i32(width);
	w.i32(height);
	w.i32(frame.color_matrix);
	w.i32(frame.full_range);
	auto plane = [&](const zxc_plane& from, int32_t w2, int32_t h2, int32_t step, int32_t bytes) {
		const size_t at = w.b.size();
		w.b.resize(at + static_cast<size_t>(w2) * static_cast<size_t>(h2) * static_cast<size_t>(bytes));
		uint8_t* to = w.b.data() + at;
		for (int32_t y = 0; y < h2; y++) {
			const int32_t sy = std::min(y * step, from.height - 1);
			const uint8_t* row = from.data + static_cast<ptrdiff_t>(sy) * from.row_stride;
			for (int32_t x = 0; x < w2; x++) {
				const int32_t sx = std::min(x * step, from.width - 1);
				std::memcpy(to, row + static_cast<ptrdiff_t>(sx) * from.pixel_stride, static_cast<size_t>(bytes));
				to += bytes;
			}
		}
	};
	plane(frame.planes[0], width, height, n, rgb ? 4 : 1);
	if (yuv) {
		// A pixel of color for two of brightness each way: the n-th of them.
		const int32_t cw = (width + 1) / 2, ch = (height + 1) / 2;
		plane(frame.planes[1], cw, ch, n, 1);
		plane(frame.planes[2], cw, ch, n, 1);
	}
}

// Reads the barcodes of the window of `frame`: their number, or -1 if there
// is no window. `window` gets its pixels.
int read(Camera* me, const zxc_frame& frame, int32_t window[4], zxc_context* context)
{
	const Settings& s = me->settings;
	zxc_frame part;
	if (!zxc_frame_crop_picture(&frame, s.left, s.top, s.right, s.bottom, &part))
		return -1;
	window[0] = part.crop_x - frame.crop_x;
	window[1] = part.crop_y - frame.crop_y;
	window[2] = part.width;
	window[3] = part.height;

	const zxc_plane& plane = frame.planes[0];
	const bool rgb = frame.format == ZXC_FORMAT_RGBA || frame.format == ZXC_FORMAT_BGRA;
	const int32_t bytes = rgb ? 4 : 1;
	const uint8_t* data = plane.data;
	int32_t stride = plane.row_stride;
	if (plane.pixel_stride != bytes) {
		// Brightness with gaps between the pixels: copied without them.
		me->lum.resize(static_cast<size_t>(frame.width) * static_cast<size_t>(frame.height));
		for (int32_t y = 0; y < frame.height; y++)
			for (int32_t x = 0; x < frame.width; x++)
				me->lum[static_cast<size_t>(y) * static_cast<size_t>(frame.width) + static_cast<size_t>(x)] =
					lumAt(frame, x, y);
		data = me->lum.data();
		stride = frame.width;
	}
	const int64_t size = static_cast<int64_t>(stride) * (frame.height - 1)
						 + static_cast<int64_t>(frame.width) * (data == plane.data ? bytes : 1);
	const int format = data != plane.data ? FZX_PIX_LUM
					   : frame.format == ZXC_FORMAT_RGBA ? FZX_PIX_RGBA
					   : frame.format == ZXC_FORMAT_BGRA ? FZX_PIX_BGRA
														 : FZX_PIX_LUM;
	const int found = fzx_read(me->ctx, data, static_cast<int>(size), frame.width, frame.height, stride, format,
							   window[0], window[1], window[2], window[3], s.formats.c_str(), s.flags, s.binarizer,
							   s.maxSymbols, s.minLineCount, s.characterSet);
	if (found < 0) {
		// A frame the engine fails on is skipped, as the scanner did before
		// zx_camera; only failing again and again stops the processor.
		if (++me->failures >= kMaxFailures)
			context->fail(context, fzx_error(me->ctx));
		return -1;
	}
	me->failures = 0;
	return found;
}

void process(zxc_processor* self, const zxc_frame* frame, zxc_context* context)
{
	Camera* me = of(self);
	try {
		if (frame->format < ZXC_FORMAT_GRAY || frame->format > ZXC_FORMAT_BGRA || frame->width <= 0
			|| frame->height <= 0)
			return;
		int32_t window[4] = {0, 0, 0, 0};
		int found = 0;
		int64_t micros = -1;
		if (!me->waiting) {
			const auto began = std::chrono::steady_clock::now();
			found = read(me, *frame, window, context);
			if (found >= 0)
				micros = std::chrono::duration_cast<std::chrono::microseconds>(std::chrono::steady_clock::now()
																			   - began)
							 .count();
			else
				found = 0;
		}
		const bool wasRead = micros >= 0;
		const bool once = me->settings.mode & FZX_CAMERA_ONCE;
		const bool gone = wasRead && found == 0 && me->hadBarcodes;
		if (wasRead)
			me->hadBarcodes = found > 0;
		const bool colors = me->wantsColors || (found > 0 && once);
		const bool pixels = wasRead && (me->settings.mode & FZX_CAMERA_PIXELS);
		if (found == 0 && !gone && !colors && !pixels && !(me->settings.mode & FZX_CAMERA_SAMPLES))
			return;

		int32_t area[4];
		const bool cut = found > 0 && cutArea(fzx_boxes(me->ctx), frame->width, frame->height, area);
		me->out.clear();
		Writer w{me->out};
		w.u32(FZX_CAMERA_VERSION);
		w.u32((found > 0 ? FZX_CAMERA_HAS_BARCODES : 0) | (cut ? FZX_CAMERA_HAS_CUT : 0)
			  | (colors ? FZX_CAMERA_HAS_COLORS : 0) | (pixels ? FZX_CAMERA_HAS_PIXELS : 0));
		w.i64(frame->time_ns);
		w.u64(frame->sequence);
		w.i32(frame->width);
		w.i32(frame->height);
		w.i32(frame->rotation);
		w.i32(frame->mirrored);
		for (int32_t v : window)
			w.i32(v);
		w.i32(static_cast<int32_t>(std::min<int64_t>(micros, INT32_MAX)));
		if (found > 0) {
			const int size = fzx_result_size(me->ctx);
			w.u32(static_cast<uint32_t>(size));
			w.bytes(fzx_result(me->ctx), static_cast<size_t>(size));
		}
		if (cut)
			writeCut(w, *frame, area);
		if (colors) {
			writeColors(w, *frame);
			me->wantsColors = false;
		}
		if (pixels)
			writeCut(w, *frame, window);
		if (found > 0 && once)
			me->waiting = true;
		context->emit(context, me->out.data(), me->out.size());
	} catch (const std::exception& e) {
		context->fail(context, e.what());
	} catch (...) {
		context->fail(context, "fzx_camera: an unknown error");
	}
}

void message(zxc_processor* self, const void* data, size_t size, zxc_context* context)
{
	Camera* me = of(self);
	try {
		Reader r{static_cast<const uint8_t*>(data), static_cast<const uint8_t*>(data) + size};
		const uint32_t version = r.u32();
		if (version != FZX_CAMERA_VERSION)
			throw std::invalid_argument("a message of version " + std::to_string(version) + ", not "
										+ std::to_string(FZX_CAMERA_VERSION));
		switch (r.u32()) {
		case FZX_CAMERA_SETTINGS: {
			Settings s;
			s.flags = r.u32();
			s.binarizer = r.i32();
			s.maxSymbols = r.i32();
			s.minLineCount = r.i32();
			s.characterSet = r.i32();
			s.mode = r.u32();
			s.left = r.f64();
			s.top = r.f64();
			s.right = r.f64();
			s.bottom = r.f64();
			s.formats = r.str();
			if (!(s.mode & FZX_CAMERA_ONCE))
				me->waiting = false;
			me->settings = std::move(s);
			break;
		}
		case FZX_CAMERA_GO_ON:
			me->waiting = false;
			break;
		case FZX_CAMERA_COLORS:
			me->wantsColors = true;
			break;
		default:
			throw std::invalid_argument("a message of an unknown kind");
		}
	} catch (const std::exception& e) {
		context->fail(context, (std::string("fzx_camera: ") + e.what()).c_str());
	} catch (...) {
		context->fail(context, "fzx_camera: an unknown error");
	}
}

void destroy(zxc_processor* self)
{
	Camera* me = of(self);
	fzx_free(me->ctx);
	delete me;
}

} // namespace

extern "C" {

int fzx_camera_abi_version(void)
{
	return ZXC_ABI_VERSION;
}

zxc_processor* fzx_camera_create(void)
{
	Camera* me = new (std::nothrow) Camera();
	if (!me)
		return nullptr;
	me->ctx = fzx_new();
	if (!me->ctx) {
		delete me;
		return nullptr;
	}
	me->abi_version = ZXC_ABI_VERSION;
	me->struct_size = sizeof(zxc_processor);
	me->destroy = destroy;
	me->process = process;
	me->message = message;
	return me;
}
}
