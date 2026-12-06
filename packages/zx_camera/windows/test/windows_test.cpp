// The choice of a mode, and the pictures of Media Foundation as the core gets
// them.
#include <cstdint>
#include <cstdlib>
#include <vector>

#include "check.h"
#include "mode_choice.h"
#include "nv12.h"

using namespace zx_camera;

namespace {

ModeCandidate Mode(int width, int height, double min, double max,
                   int work = 0) {
  return ModeCandidate{width, height, {RateRange{min, max}}, work};
}

size_t Chosen(const std::vector<ModeCandidate>& modes, int width, int height,
              double rate) {
  return ChooseMode(modes, width, height, rate, rate)->index;
}

void TheShapeGoesBeforeTheSize() {
  const std::vector<ModeCandidate> modes = {Mode(1920, 1440, 30, 30),
                                            Mode(1280, 720, 30, 30),
                                            Mode(640, 480, 30, 30)};
  CHECK(Chosen(modes, 1920, 1080, 30) == 1);
  CHECK(Chosen(modes, 800, 600, 30) == 2);
}

void TheRateGoesBeforeTheWork() {
  // As webcams have it: raw frames are slow at large sizes, JPEG is not.
  const std::vector<ModeCandidate> modes = {
      Mode(1920, 1080, 5, 5, 1), Mode(1920, 1080, 30, 30, 2),
      Mode(640, 480, 30, 30, 1), Mode(640, 480, 30, 30, 2)};
  CHECK(Chosen(modes, 1920, 1080, 30) == 1);
  CHECK(Chosen(modes, 1920, 1080, 5) == 0);
  CHECK(Chosen(modes, 640, 480, 30) == 2);
}

void Rates() {
  const std::vector<ModeCandidate> modes = {Mode(1280, 720, 7.5, 30)};
  const auto range = ChooseMode(modes, 1280, 720, 10, 24);
  CHECK(range->min_rate == 10 && range->max_rate == 24);
  const auto beyond = ChooseMode(modes, 1280, 720, 60, 60);
  CHECK(beyond->min_rate == 30 && beyond->max_rate == 30);
  // 29.97 is 30.
  const std::vector<ModeCandidate> ntsc = {Mode(640, 480, 15, 15),
                                           Mode(640, 480, 29.97, 29.97)};
  CHECK(Chosen(ntsc, 640, 480, 30) == 1);
}

void NoChoice() {
  CHECK(!ChooseMode({}, 640, 480, 30, 30));
  CHECK(!ChooseMode({ModeCandidate{640, 480, {}, 0}}, 640, 480, 30, 30));
  CHECK(!ChooseMode({Mode(640, 480, 30, 30)}, 0, 480, 30, 30));
}

/// A buffer of 4 × 4 NV12 whose rows lie from the bottom up: memory has the
/// chroma first, then the luma, each with its bottom row first.
void RowsFromTheBottomUp() {
  const int64_t pitch = 8;
  std::vector<uint8_t> memory(pitch * 6, 0);
  // Luma row r of the picture holds 10 * r + x; chroma row r 100 + 10 * r + x.
  const int luma_bottom = 2 * 8, chroma_bottom = 0;
  for (int r = 0; r < 4; r++) {
    for (int x = 0; x < 4; x++) {
      memory[luma_bottom + (3 - r) * pitch + x] =
          static_cast<uint8_t>(10 * r + x);
    }
  }
  for (int r = 0; r < 2; r++) {
    for (int x = 0; x < 4; x++) {
      memory[chroma_bottom + (1 - r) * pitch + x] =
          static_cast<uint8_t>(100 + 10 * r + x);
    }
  }
  // Media Foundation gives the top row, and a negative pitch.
  const uint8_t* top = memory.data() + luma_bottom + 3 * pitch;
  const Nv12 picture = LocateNv12(top, -pitch, 4, 0, 0, 4, 4);
  CHECK(picture.chroma == memory.data() + pitch);
  CHECK(LiesWithin(picture, memory.data(), memory.size()));
  CHECK(!LiesWithin(picture, memory.data() + 1, memory.size() - 1));

  uint8_t* block = nullptr;
  Nv12 upright;
  CHECK(CopyUpright(picture, &block, &upright));
  CHECK(upright.stride == 4);
  for (int r = 0; r < 4; r++) {
    for (int x = 0; x < 4; x++) CHECK(upright.luma[r * 4 + x] == 10 * r + x);
  }
  for (int r = 0; r < 2; r++) {
    for (int x = 0; x < 4; x++) {
      CHECK(upright.chroma[r * 4 + x] == 100 + 10 * r + x);
    }
  }

  zxc_frame frame = {};
  DescribeFrame(upright, &frame);
  CHECK(frame.format == ZXC_FORMAT_NV12 && frame.plane_count == 3);
  CHECK(frame.planes[0].row_stride == 4 && frame.planes[1].pixel_stride == 2);
  CHECK(frame.planes[2].data == frame.planes[1].data + 1);
  CHECK(frame.planes[1].width == 2 && frame.planes[1].height == 2);
  std::free(block);
}

/// A picture that is part of a larger buffer, as an aperture says.
void ApertureAndPadding() {
  const int64_t pitch = 16;
  std::vector<uint8_t> memory(pitch * 12, 0);
  const Nv12 picture = LocateNv12(memory.data(), pitch, 8, 2, 2, 6, 6);
  CHECK(picture.luma == memory.data() + 2 * pitch + 2);
  CHECK(picture.chroma == memory.data() + 8 * pitch + pitch + 2);
  CHECK(LiesWithin(picture, memory.data(), memory.size()));
  // A buffer too short for its chroma.
  CHECK(!LiesWithin(picture, memory.data(), pitch * 10));
  // Rows shorter than the picture.
  const Nv12 narrow = LocateNv12(memory.data(), 4, 8, 0, 0, 6, 6);
  CHECK(!LiesWithin(narrow, memory.data(), memory.size()));
}

}  // namespace

int main() {
  TheShapeGoesBeforeTheSize();
  TheRateGoesBeforeTheWork();
  Rates();
  NoChoice();
  RowsFromTheBottomUp();
  ApertureAndPadding();
  return finish();
}
