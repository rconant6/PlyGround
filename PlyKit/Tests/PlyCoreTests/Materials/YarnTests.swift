// Step P3's tests.
import Foundation
import Testing

@testable import PlyCore

@Suite("Yarn") struct YarnTests {
  @Test func cycNumbersRunZeroToSeven() {
    #expect(YarnWeight.allCases.map(\.cycNumber) == Array(0...7))
    #expect(YarnWeight.worsted.cycNumber == 4)
  }

  @Test(arguments: YarnWeight.allCases)
  func typicalGaugeIsValid(_ w: YarnWeight) throws {
    try w.typicalGauge.validate()
  }

  @Test func stitchGaugeFallsFromLaceToJumbo() {
    let sts = YarnWeight.allCases.map(\.typicalGauge.stitchesPer10cm)
    #expect(zip(sts, sts.dropFirst()).allSatisfy { $0 > $1 })
  }

  @Test(arguments: YarnWeight.allCases)
  func rowsAreStitchesTimesFourThirds(_ w: YarnWeight) {
    let g = w.typicalGauge
    #expect(close(g.rowsPer10cm, g.stitchesPer10cm * 4 / 3))
  }

  @Test func tableMatchesTheStagePage() {
    // To confirm with the knitter; change here and on the page together.
    #expect(YarnWeight.lace.typicalGauge.stitchesPer10cm == 36.5)
    #expect(YarnWeight.worsted.typicalGauge.stitchesPer10cm == 18)
    #expect(YarnWeight.worsted.typicalGauge.rowsPer10cm == 24)
    #expect(YarnWeight.bulky.typicalGauge.stitchesPer10cm == 13.5)
    #expect(YarnWeight.jumbo.typicalGauge.stitchesPer10cm == 6)
    #expect(YarnWeight.worsted.needlesMm == 4.5...5.5)
  }

  @Test func needleMinimumsRise() {
    let mins = YarnWeight.allCases.map(\.needlesMm.lowerBound)
    #expect(zip(mins, mins.dropFirst()).allSatisfy { $0 < $1 })
    #expect(YarnWeight.allCases.allSatisfy { $0.needlesMm.lowerBound < $0.needlesMm.upperBound })
  }

  @Test func namesAreForPeople() {
    #expect(YarnWeight.superBulky.name == "Super bulky")
    #expect(YarnWeight.dk.name == "DK")
  }

  @Test func skeinsRoundUp() {
    let y = Yarn(weight: .worsted, metersPerSkein: 200)
    #expect(y.skeins(forMeters: 0) == 0)
    #expect(y.skeins(forMeters: 1) == 1)
    #expect(y.skeins(forMeters: 400) == 2)
    #expect(y.skeins(forMeters: 401) == 3)
  }

  @Test func validateWantsMetersPerSkeinUpTo5000() throws {
    try Yarn(weight: .dk, metersPerSkein: 200).validate()
    try Yarn(weight: .dk, metersPerSkein: 5000).validate()
    for bad in [0, -1, 5001, Double.nan] {
      #expect(throws: DesignError.invalidYarn) {
        try Yarn(weight: .dk, metersPerSkein: bad).validate()
      }
    }
  }

  @Test func weightsSaveAsTheirNames() throws {
    let data = try JSONEncoder().encode(YarnWeight.superBulky)
    #expect(String(decoding: data, as: UTF8.self) == "\"superBulky\"")
  }
}
