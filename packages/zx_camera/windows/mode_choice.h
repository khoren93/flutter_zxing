#ifndef ZX_CAMERA_MODE_CHOICE_H_
#define ZX_CAMERA_MODE_CHOICE_H_

#include <cstddef>
#include <optional>
#include <vector>

namespace zx_camera {

/// Frames per second, from `min` to `max`.
struct RateRange {
  double min;
  double max;
};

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
