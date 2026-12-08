#ifndef ZX_CAMERA_MODE_CHOICE_H_
#define ZX_CAMERA_MODE_CHOICE_H_

#include <cstddef>
#include <cstdint>
#include <optional>
#include <utility>
#include <vector>

namespace zx_camera {

/// Frames per second, from `min` to `max`.
struct RateRange {
  double min;
  double max;
};

/// A format of a camera: a pixel format of V4L2 at one size, with the rates it
/// has there. Those of PipeWire are told as the same pixel formats.
struct Format {
  uint32_t pixel_format;
  int width;
  int height;
  std::vector<RateRange> rates;
  /// As in ModeCandidate.
  int work;
};

/// What a sensible camera would do with sizes it gives as a range: the usual
/// ones within it.
std::vector<std::pair<int, int>> UsualSizesWithin(int min_width, int min_height,
                                                  int max_width, int max_height,
                                                  int step_width,
                                                  int step_height);

/// A format of a camera, as far as it matters for the choice of one.
struct ModeCandidate {
  int width;
  int height;
  std::vector<RateRange> rates;
  /// How much work its frames take before they are NV12: 0 for none, 1 for a
  /// conversion, 2 for decoding. Less is better.
  int work = 0;
};

/// The format to use, and how fast.
struct ModeChoice {
  /// Of the candidates.
  size_t index;
  /// Of the rates of the candidate.
  size_t rate_index;
  double min_rate;
  double max_rate;
};

/// The one that is closest to what was asked for: the shape, then the size,
/// then the rate. Of several, the one with the least work. None if there are
/// no candidates with rates. As on the other platforms.
std::optional<ModeChoice> ChooseMode(
    const std::vector<ModeCandidate>& candidates, int width, int height,
    double min_rate, double max_rate);

}  // namespace zx_camera

#endif  // ZX_CAMERA_MODE_CHOICE_H_
