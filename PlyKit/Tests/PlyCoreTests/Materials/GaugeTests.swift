// Step P2's tests.
import Testing

@testable import PlyCore

@Suite("Gauge") struct GaugeTests {
  @Test func swatchOver10cmIsTheCounts() throws {
    let g = try Gauge(swatchStitches: 22, swatchRows: 30, widthCm: 10, heightCm: 10)
    #expect(close(g.stitchesPer10cm, 22))
    #expect(close(g.rowsPer10cm, 30))
  }

  @Test func swatchOver4InchesScalesTo10cm() throws {
    let fourInches = 4 * Measure.cmPerInch  // 10.16 cm
    let g = try Gauge(
      swatchStitches: 18,
      swatchRows: 24,
      widthCm: fourInches,
      heightCm: fourInches,
    )
    #expect(close(g.stitchesPer10cm, 17.72))
    #expect(close(g.rowsPer10cm, 23.62))
  }

  static let badSwatches: [(Double, Double, Double, Double)] = [
    (0, 30, 10, 10), (22, 0, 10, 10), (22, 30, 0, 10), (22, 30, 10, 0),
    (-5, 30, 10, 10), (.nan, 30, 10, 10), (22, 30, .infinity, 10),
  ]

  @Test(arguments: badSwatches)
  func swatchRejects(_ sts: Double, _ rows: Double, _ w: Double, _ h: Double) {
    #expect(throws: DesignError.invalidGauge) {
      try Gauge(swatchStitches: sts, swatchRows: rows, widthCm: w, heightCm: h)
    }
  }

  @Test func validateAcceptsUpTo100() throws {
    try Gauge(stitchesPer10cm: 18, rowsPer10cm: 24).validate()
    try Gauge(stitchesPer10cm: 100, rowsPer10cm: 100).validate()
  }

  static let badGauges: [(Double, Double)] = [
    (0, 24), (18, 0), (100.5, 24), (18, -1), (.nan, 24),
  ]

  @Test(arguments: badGauges)
  func validateRejects(_ sts: Double, _ rows: Double) {
    #expect(throws: DesignError.invalidGauge) {
      try Gauge(stitchesPer10cm: sts, rowsPer10cm: rows).validate()
    }
  }

  @Test func cmToStitchesAndRowsAndBack() {
    let g = Gauge(stitchesPer10cm: 22, rowsPer10cm: 30)
    #expect(close(g.stitches(forCm: 20), 44))
    #expect(close(g.rows(forCm: 10), 30))
    #expect(close(g.widthCm(ofStitches: 44), 20))
    #expect(close(g.heightCm(ofRows: 30), 10))
  }

  @Test(arguments: [10.0, 20.0, 45.0])
  func widthRoundTripsWithinOneStitch(_ cm: Double) {
    let g = Gauge(stitchesPer10cm: 18, rowsPer10cm: 24)
    let sts = Int(g.stitches(forCm: cm))
    #expect(close(g.widthCm(ofStitches: sts), cm, within: g.stitchWidthCm))
  }

  @Test func stitchWidthIsCmPerStitch() {
    #expect(close(Gauge(stitchesPer10cm: 20, rowsPer10cm: 28).stitchWidthCm, 0.5))
  }

  @Test func metersPinsTheYardageFormula() {
    // stitches × stitch width × loopFactor ÷ 100 × yardageBuffer
    let g = Gauge(stitchesPer10cm: 18, rowsPer10cm: 24)
    #expect(close(g.meters(forStitches: 1000), 36.67, within: 0.05))
    #expect(g.meters(forStitches: 0) == 0)
  }

  @Test func metersGrowLinearly() {
    let g = Gauge(stitchesPer10cm: 18, rowsPer10cm: 24)
    #expect(close(g.meters(forStitches: 2000), 2 * g.meters(forStitches: 1000)))
  }
}
