import Testing

@testable import zx_camera

struct ModeChoiceTests {
  private func mode(
    _ width: Int, _ height: Int, _ rates: ClosedRange<Double>..., binned: Bool = false,
    native: Bool = true
  ) -> ModeCandidate {
    ModeCandidate(width: width, height: height, rates: rates, isBinned: binned, isNative: native)
  }

  private func choose(
    _ modes: [ModeCandidate], _ width: Int, _ height: Int, _ rate: ClosedRange<Double> = 30...30
  ) -> ModeChoice? {
    ModeChoice(of: modes, width: width, height: height, rate: rate)
  }

  @Test func sameShapeGoesBeforeSize() {
    let modes = [mode(1920, 1440, 1...30), mode(1280, 720, 1...30), mode(640, 480, 1...30)]
    #expect(choose(modes, 1920, 1080)?.index == 1)
    #expect(choose(modes, 800, 600)?.index == 2)
    #expect(choose(modes, 3840, 2160)?.index == 1)
  }

  @Test func anotherShapeIfThereIsNoOther() {
    #expect(choose([mode(640, 480, 1...30), mode(1600, 1200, 1...30)], 1280, 720)?.index == 1)
  }

  @Test func sizeGoesBeforeRate() {
    let modes = [mode(1280, 720, 1...60), mode(1920, 1080, 1...30)]
    let choice = choose(modes, 1920, 1080, 60...60)
    #expect(choice?.index == 1)
    #expect(choice?.maxRate == 30 && choice?.minRate == 30)
  }

  @Test func theSlowestThatIsFastEnough() {
    let modes = [mode(1920, 1080, 1...240, binned: true), mode(1920, 1080, 1...60), mode(1920, 1080, 1...30)]
    #expect(choose(modes, 1920, 1080)?.index == 2)
    #expect(choose(modes, 1920, 1080, 60...60)?.index == 1)
    #expect(choose(modes, 1920, 1080, 30...120)?.index == 0)
  }

  @Test func theNativeFormat() {
    let modes = [mode(1920, 1080, 1...30, native: false), mode(1920, 1080, 1...30)]
    #expect(choose(modes, 1920, 1080)?.index == 1)
  }

  @Test func rangesAndDiscreteRates() {
    let webcam = [mode(1280, 720, 15...15, 30.00003...30.00003)]
    let choice = choose(webcam, 1280, 720)
    #expect(choice?.rateIndex == 1)
    #expect(choice?.maxRate == 30.00003)
    let range = choose([mode(1280, 720, 1...60)], 1280, 720, 10...30)
    #expect(range?.minRate == 10 && range?.maxRate == 30)
  }

  @Test func nothing() {
    #expect(choose([], 1280, 720) == nil)
    #expect(choose([mode(1280, 720)], 1280, 720) == nil)
  }
}
