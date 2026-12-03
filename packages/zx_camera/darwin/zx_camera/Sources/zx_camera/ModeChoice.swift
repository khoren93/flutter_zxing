import Foundation

/// A format of a camera, as far as it matters for the choice of one.
struct ModeCandidate: Equatable {
  var width: Int
  var height: Int
  /// Frames per second.
  var rates: [ClosedRange<Double>]
  /// How much it shows, in degrees.
  var fieldOfView: Double = 0
  var isBinned = false
  var isNative = true
}

/// The format to use, and how fast.
struct ModeChoice: Equatable {
  /// Of the candidates.
  var index: Int
  /// Of the rates of the candidate.
  var rateIndex: Int
  var minRate: Double
  var maxRate: Double

  /// The one that is closest to what was asked for: the shape, then the size,
  /// then the rate. Of several, the one with the best picture. Nil if there are
  /// none.
  init?(of candidates: [ModeCandidate], width: Int, height: Int, rate: ClosedRange<Double>) {
    let keys = candidates.indices.filter { !candidates[$0].rates.isEmpty }.map { index in
      (index, ModeChoice.key(candidates[index], width, height, rate))
    }
    guard let (best, _) = keys.min(by: { $0.1.lexicographicallyPrecedes($1.1) }) else {
      return nil
    }
    let rates = candidates[best].rates
    index = best
    rateIndex = rates.indices.min { ModeChoice.miss(rates[$0], rate) < ModeChoice.miss(rates[$1], rate) }!
    let range = rates[rateIndex]
    maxRate = min(max(rate.upperBound, range.lowerBound), range.upperBound)
    minRate = min(max(rate.lowerBound, range.lowerBound), maxRate)
  }

  /// Compared number by number, the smaller the better.
  private static func key(
    _ mode: ModeCandidate, _ width: Int, _ height: Int, _ rate: ClosedRange<Double>
  ) -> [Double] {
    let dx = log(Double(mode.width) / Double(width))
    let dy = log(Double(mode.height) / Double(height))
    let best = mode.rates.min { miss($0, rate) < miss($1, rate) }!
    return [
      abs(dx - dy) < 0.02 ? 0 : 1,
      abs(dx) + abs(dy),
      -Double(mode.width * mode.height),
      miss(best, rate),
      // Fast formats have a worse picture.
      mode.rates.map(\.upperBound).max()!,
      mode.isBinned ? 1 : 0,
      -mode.fieldOfView,
      mode.isNative ? 0 : 1,
    ]
  }

  /// How far rates are from those asked for; the most per second matter more.
  private static func miss(_ range: ClosedRange<Double>, _ rate: ClosedRange<Double>) -> Double {
    func distance(_ value: Double) -> Double {
      // 29.97 and 30.00003 are 30.
      let d = max(range.lowerBound - value, value - range.upperBound, 0)
      return d < 0.1 ? 0 : d
    }
    return distance(rate.upperBound) * 1000 + distance(rate.lowerBound)
  }
}
