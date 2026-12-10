// The engine's processor on zx_camera's core, for ThreadSanitizer: a camera
// thread submits frames, with and without a code, in three formats, while
// this thread sends settings, "go on" and "colors" and takes the results,
// some of them with the window's pixels.
// Usage: fzx_camera_test <an image with a QR code>
#include "fzx_camera.h"

extern "C" {
#include "zxc.h"
}

#define STB_IMAGE_IMPLEMENTATION
#define STB_IMAGE_STATIC
#include "stb_image.h"

#include <atomic>
#include <cstdio>
#include <cstring>
#include <random>
#include <string>
#include <thread>
#include <vector>

namespace {

int failures = 0;

#define CHECK(condition)                                                                                               \
	do {                                                                                                               \
		if (!(condition)) {                                                                                            \
			std::fprintf(stderr, "%s:%d: %s\n", __FILE__, __LINE__, #condition);                                     \
			failures++;                                                                                                \
		}                                                                                                              \
	} while (0)

bool post(int64_t, void*)
{
	return true;
}

// A frame of the image in one of three formats, or blank.
struct Picture
{
	int32_t width, height, format;
	std::vector<uint8_t> bytes;

	zxc_frame frame() const
	{
		zxc_frame f{};
		f.format = format;
		f.width = width;
		f.height = height;
		f.color_matrix = ZXC_MATRIX_BT601;
		f.full_range = 1;
		const bool rgb = format == ZXC_FORMAT_RGBA;
		f.plane_count = format == ZXC_FORMAT_NV12 ? 3 : 1;
		f.planes[0] = {bytes.data(), width, height, width * (rgb ? 4 : 1), rgb ? 4 : 1};
		if (format == ZXC_FORMAT_NV12) {
			const uint8_t* uv = bytes.data() + width * height;
			const int32_t cw = (width + 1) / 2, ch = (height + 1) / 2;
			f.planes[1] = {uv, cw, ch, cw * 2, 2};
			f.planes[2] = {uv + 1, cw, ch, cw * 2, 2};
		}
		return f;
	}
};

Picture picture(const std::vector<uint8_t>& gray, int32_t width, int32_t height, int32_t format)
{
	Picture p{width, height, format, {}};
	const size_t n = gray.size();
	switch (format) {
	case ZXC_FORMAT_GRAY:
		p.bytes = gray;
		break;
	case ZXC_FORMAT_NV12:
		p.bytes = gray;
		p.bytes.resize(n + static_cast<size_t>((width + 1) / 2) * 2 * static_cast<size_t>((height + 1) / 2), 128);
		break;
	default:
		p.bytes.resize(n * 4);
		for (size_t i = 0; i < n; i++) {
			p.bytes[i * 4] = p.bytes[i * 4 + 1] = p.bytes[i * 4 + 2] = gray[i];
			p.bytes[i * 4 + 3] = 255;
		}
	}
	return p;
}

std::vector<uint8_t> message(uint32_t kind, uint32_t mode = 0, double right = 1, const char* formats = "")
{
	std::vector<uint8_t> m;
	auto put = [&](const void* v, size_t n) {
		const auto* b = static_cast<const uint8_t*>(v);
		m.insert(m.end(), b, b + n);
	};
	const uint32_t version = FZX_CAMERA_VERSION;
	put(&version, 4);
	put(&kind, 4);
	if (kind != FZX_CAMERA_SETTINGS)
		return m;
	const uint32_t flags = FZX_TRY_HARDER | FZX_TRY_ROTATE;
	const int32_t ints[4] = {FZX_BINARIZER_LOCAL_AVERAGE, 0, 2, 0};
	const double window[4] = {0, 0, right, 1};
	const uint32_t length = static_cast<uint32_t>(std::strlen(formats));
	put(&flags, 4);
	put(ints, sizeof ints);
	put(&mode, 4);
	put(window, sizeof window);
	put(&length, 4);
	put(formats, length);
	return m;
}

} // namespace

int main(int argc, char** argv)
{
	if (argc != 2) {
		std::fprintf(stderr, "usage: fzx_camera_test <image with a QR code>\n");
		return 2;
	}
	int width = 0, height = 0, channels = 0;
	stbi_uc* loaded = stbi_load(argv[1], &width, &height, &channels, 1);
	if (!loaded) {
		std::fprintf(stderr, "cannot read %s\n", argv[1]);
		return 2;
	}
	const std::vector<uint8_t> gray(loaded, loaded + width * height);
	stbi_image_free(loaded);
	std::vector<Picture> pictures;
	for (int32_t format : {ZXC_FORMAT_GRAY, ZXC_FORMAT_NV12, ZXC_FORMAT_RGBA}) {
		pictures.push_back(picture(gray, width, height, format));
		pictures.push_back(picture(std::vector<uint8_t>(gray.size(), 255), width, height, format));
	}

	CHECK(fzx_camera_abi_version() == ZXC_ABI_VERSION);
	int found = 0, results = 0, withPixels = 0;
	for (int round = 0; round < 6; round++) {
		zxc_camera* camera = zxc_camera_create(post);
		zxc_session* session = zxc_session_create(camera);
		zxc_task* task = zxc_task_create(camera, 1);
		CHECK(zxc_task_run(task, fzx_camera_create()) == ZXC_OK);

		std::atomic<bool> over{false};
		std::thread frames([&] {
			std::minstd_rand random(static_cast<unsigned>(round) + 1);
			zxc_session_start(session, 2);
			for (uint64_t i = 0; !over.load(); i++) {
				zxc_frame frame = pictures[random() % pictures.size()].frame();
				frame.rotation = static_cast<int32_t>(random() % 4) * 90;
				frame.mirrored = static_cast<int32_t>(random() % 2);
				zxc_session_submit_copy(session, &frame);
				std::this_thread::sleep_for(std::chrono::microseconds(random() % 3000));
			}
			zxc_session_end(session);
		});

		std::minstd_rand random(static_cast<unsigned>(round) + 100);
		const char* formats[] = {"", "QRCode", "DataMatrix", "QRCode,EAN13"};
		for (int step = 0; step < 1500; step++) {
			std::vector<uint8_t> m;
			switch (random() % 6) {
			case 0:
				m = message(FZX_CAMERA_SETTINGS, static_cast<uint32_t>(random() % 8),
							0.3 + static_cast<double>(random() % 8) / 10, formats[random() % 4]);
				break;
			case 1:
				m = message(FZX_CAMERA_GO_ON);
				break;
			case 2:
				m = message(FZX_CAMERA_COLORS);
				break;
			default:
				break;
			}
			if (!m.empty())
				CHECK(zxc_task_send(task, m.data(), m.size()));
			zxc_result result;
			for (;;) {
				const int32_t took = zxc_task_take_result(task, &result);
				if (took == ZXC_TOOK_ERROR) {
					std::fprintf(stderr, "error: %.*s\n", static_cast<int>(result.size),
								 reinterpret_cast<const char*>(result.data));
					failures++;
				} else if (took != ZXC_TOOK_RESULT) {
					break;
				} else {
					results++;
					uint32_t head[2];
					CHECK(result.size >= 60);
					std::memcpy(head, result.data, sizeof head);
					CHECK(head[0] == FZX_CAMERA_VERSION);
					int32_t size[2];
					std::memcpy(size, result.data + 24, sizeof size);
					CHECK(size[0] == width && size[1] == height);
					if (head[1] & FZX_CAMERA_HAS_BARCODES)
						found++;
					if (head[1] == FZX_CAMERA_HAS_PIXELS) {
						// Alone: the window, then its brightness.
						int32_t window[4], pixels[4];
						std::memcpy(window, result.data + 40, sizeof window);
						std::memcpy(pixels, result.data + 60, sizeof pixels);
						CHECK(std::memcmp(window, pixels, sizeof window) == 0);
						CHECK(result.size == 76 + static_cast<size_t>(window[2]) * static_cast<size_t>(window[3]));
						withPixels++;
					}
				}
				zxc_free(result.data);
			}
			std::this_thread::sleep_for(std::chrono::microseconds(random() % 2000));
		}
		over = true;
		frames.join();
		zxc_task_release(task);
		zxc_camera_release(camera);
	}
	std::printf("%d results, %d with codes, %d with pixels alone\n", results, found, withPixels);
	CHECK(found > 0);
	CHECK(withPixels > 0);
	CHECK(results > found);
	if (failures == 0)
		std::puts("ok");
	return failures == 0 ? 0 : 1;
}
