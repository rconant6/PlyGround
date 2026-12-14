// Step P9's tests: the measurement facts and every unit conversion the app shows.
import Testing

@testable import PlyCore

@Suite("Measure") struct MeasureTests {
  // MARK: the facts

  @Test func constantsAreTheDefinitions() {
    // The 1959 international inch and yard: exact, not measured.
    #expect(Measure.cmPerInch == 2.54)
    #expect(Measure.metersPerYard == 0.9144)
    #expect(Measure.metricGaugeSpanCm == 10)
    #expect(Measure.imperialGaugeSpanInches == 4)
  }

  @Test func theImperialSpanIsAHairWider() {
    // 4 in = 10.16 cm against 10 cm, so a 4 in square holds 1.6% more stitches.
    #expect(close(Measure.imperialSpanPerMetricSpan, 1.016, within: 1e-12))
  }

  // MARK: metric shows what's stored

  static let samples: [Double] = [0, 1, 17.72, 20, 150, 200]

  @Test(arguments: samples)
  func metricChangesNothing(_ v: Double) {
    let u = Units.metric
    #expect(u.show(v) == v && u.store(v) == v)
    #expect(u.showGauge(v) == v && u.storeGauge(v) == v)
    #expect(u.showYarn(v) == v && u.storeYarn(v) == v)
  }

  // MARK: imperial round-trips

  @Test(arguments: samples)
  func imperialRoundTrips(_ v: Double) {
    // What the app relies on: show then store (and store then show) gives the value back.
    let u = Units.imperial
    #expect(close(u.store(u.show(v)), v, within: 1e-9))
    #expect(close(u.show(u.store(v)), v, within: 1e-9))
    #expect(close(u.storeGauge(u.showGauge(v)), v, within: 1e-9))
    #expect(close(u.showGauge(u.storeGauge(v)), v, within: 1e-9))
    #expect(close(u.storeYarn(u.showYarn(v)), v, within: 1e-9))
    #expect(close(u.showYarn(u.storeYarn(v)), v, within: 1e-9))
  }

  @Test func imperialConvertsLengths() {
    #expect(close(Units.imperial.show(2.54), 1, within: 1e-12))
    #expect(close(Units.imperial.store(4), 10.16, within: 1e-12))
    #expect(close(Units.imperial.show(150), 59.06))  // a 150 cm scarf is about 59 in
  }

  // MARK: the knitting checks

  @Test func imperialBallBandGaugeStoresAsPer10cm() throws {
    // A US label says "18 sts = 4 in". Stored per 10 cm that is 17.72, the same number
    // GaugeTests.swatchOver4InchesScalesTo10cm gets from an 18-stitch, 4-inch swatch.
    #expect(close(Units.imperial.storeGauge(18), 17.72))
    let fourInches = 4 * Measure.cmPerInch
    let swatch = try Gauge(
      swatchStitches: 18,
      swatchRows: 24,
      widthCm: fourInches,
      heightCm: fourInches,
    )
    #expect(close(Units.imperial.storeGauge(18), swatch.stitchesPer10cm, within: 1e-9))
  }

  @Test func yarnShowsInYards() {
    // A 200 m skein is about 218.7 yd on a US label.
    #expect(close(Units.imperial.showYarn(200), 218.72))
    #expect(close(Units.imperial.storeYarn(220), 201.17))
  }

  // MARK: labels and saved names

  @Test func labels() {
    #expect(Units.metric.lengthLabel == "cm" && Units.imperial.lengthLabel == "in")
    #expect(Units.metric.gaugeSpan == "10 cm" && Units.imperial.gaugeSpan == "4 in")
    #expect(Units.metric.yarnLabel == "m" && Units.imperial.yarnLabel == "yd")
  }

  @Test func savedNamesAreStable() {
    // The app saves the choice by raw value; renaming a case would reset it.
    #expect(Units.metric.rawValue == "metric" && Units.imperial.rawValue == "imperial")
    #expect(Units(rawValue: "imperial") == .imperial)
    #expect(Units.allCases == [.metric, .imperial])
  }
}
