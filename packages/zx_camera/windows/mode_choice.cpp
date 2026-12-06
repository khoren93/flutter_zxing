#include "mode_choice.h"

#include <algorithm>
#include <cmath>

namespace zx_camera {

namespace {

/// How far rates are from those asked for; the most per second matter more.
double Miss(const RateRange& range, double min_rate, double max_rate) {
  const auto distance = [&](double value) {
    // 29.97 and 30.00003 are 30.
    const double d = std::max({range.min - value, value - range.max, 0.0});
    return d < 0.1 ? 0 : d;
  };
  return distance(max_rate) * 1000 + distance(min_rate);
}

size_t BestRate(const std::vector<RateRange>& rates, double min_rate,
                double max_rate) {
  size_t best = 0;
  for (size_t i = 1; i < rates.size(); i++) {
    if (Miss(rates[i], min_rate, max_rate) <
        Miss(rates[best], min_rate, max_rate)) {
      best = i;
    }
  }
  return best;
}

/// Compared number by number, the smaller the better.
std::vector<double> Key(const ModeCandidate& mode, int width, int height,
                        double min_rate, double max_rate) {
  const double dx = std::log(static_cast<double>(mode.width) / width);
  const double dy = std::log(static_cast<double>(mode.height) / height);
  const RateRange& best = mode.rates[BestRate(mode.rates, min_rate, max_rate)];
  double fastest = 0;
  for (const RateRange& range : mode.rates) {
    fastest = std::max(fastest, range.max);
  }
  return {
      std::abs(dx - dy) < 0.02 ? 0.0 : 1.0,
      std::abs(dx) + std::abs(dy),
      -static_cast<double>(mode.width) * mode.height,
      Miss(best, min_rate, max_rate),
      // Fast formats have a worse picture.
      fastest,
      static_cast<double>(mode.work),
  };
}

}  // namespace

std::optional<ModeChoice> ChooseMode(
    const std::vector<ModeCandidate>& candidates, int width, int height,
    double min_rate, double max_rate) {
  if (width <= 0 || height <= 0 || !std::isfinite(min_rate) ||
      !std::isfinite(max_rate)) {
    return std::nullopt;
  }
  min_rate = std::min(min_rate, max_rate);
  std::optional<size_t> best;
  std::vector<double> best_key;
  for (size_t i = 0; i < candidates.size(); i++) {
    const ModeCandidate& mode = candidates[i];
    if (mode.rates.empty() || mode.width <= 0 || mode.height <= 0) continue;
    std::vector<double> key = Key(mode, width, height, min_rate, max_rate);
    if (!best || key < best_key) {
      best = i;
      best_key = std::move(key);
    }
  }
  if (!best) return std::nullopt;
  const std::vector<RateRange>& rates = candidates[*best].rates;
  const size_t rate_index = BestRate(rates, min_rate, max_rate);
  const RateRange& range = rates[rate_index];
  ModeChoice choice;
  choice.index = *best;
  choice.rate_index = rate_index;
  choice.max_rate = std::min(std::max(max_rate, range.min), range.max);
  choice.min_rate = std::min(std::max(min_rate, range.min), choice.max_rate);
  return choice;
}

}  // namespace zx_camera
