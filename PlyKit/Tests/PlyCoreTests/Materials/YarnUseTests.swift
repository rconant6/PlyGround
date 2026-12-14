// M2's tests: YarnUse, the yarn every plan takes, built one way for every template.
import Testing

@testable import PlyCore

@Suite("YarnUse") struct YarnUseTests {
  @Test(arguments: [0, 1, 1000, 15_960, 100_000])
  func matchesGaugeAndYarn(stitches: Int) {
    // YarnUse adds no math of its own: it must agree with Gauge and Yarn for any count.
    let m = testMaterials()
    let y = YarnUse(stitches: stitches, materials: m)
    #expect(y.stitches == stitches)
    #expect(y.meters == m.gauge.meters(forStitches: stitches))
    #expect(y.skeins == m.yarn.skeins(forMeters: y.meters))
  }

  @Test func theM1Scarf() {
    // 15 960 sts at 20/28 gauge = 526.68 m → 3 skeins of 200 m: the scarf's numbers, unchanged.
    let y = YarnUse(stitches: 15_960, materials: testMaterials())
    #expect(close(y.meters, 526.68, within: 0.5))
    #expect(y.skeins == 3)
  }

  @Test func noStitchesNeedNoYarn() {
    let y = YarnUse(stitches: 0, materials: worsted)
    #expect(y.meters == 0)
    #expect(y.skeins == 0)
  }

  @Test func aFinerGaugeTakesMoreYarnForTheSameStitches() {
    // Same stitch count, bulky vs worsted: fatter stitches use more yarn each.
    let bulky = testMaterials(gauge: YarnWeight.bulky.typicalGauge)
    let fine = YarnUse(stitches: 5000, materials: worsted)
    let fat = YarnUse(stitches: 5000, materials: bulky)
    #expect(fat.meters > fine.meters)
  }
}
