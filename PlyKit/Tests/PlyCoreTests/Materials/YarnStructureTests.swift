// Step C1's tests (M4.5): a yarn's thickness from wraps per inch, fibers, twist, and the yarn's build.
// The worked examples are on the M4.5 page, C1. The WPI table, 3 plies and the 30° ply angle are
// to confirm with the knitter: change them here and on the page together.
import Foundation
import Testing

@testable import PlyCore

#if M45_C1
  @Suite("YarnStructure") struct YarnStructureTests {
    // MARK: thickness

    @Test func worstedIsNineWrapsAndAboutTwoPointEightMillimeters() {
      #expect(YarnWeight.worsted.wrapsPerInch == 9)
      #expect(close(YarnWeight.worsted.diameterMm, 2.822, within: 0.001))  // 25.4 / 9
    }

    @Test func wrapsMatchTheStagePage() {
      let wpi: [YarnWeight: Double] = [
        .lace: 22, .fingering: 16, .sport: 13, .dk: 11,
        .worsted: 9, .bulky: 7, .superBulky: 5.5, .jumbo: 4,
      ]
      for w in YarnWeight.allCases { #expect(w.wrapsPerInch == wpi[w], "\(w)") }
    }

    @Test(arguments: YarnWeight.allCases)
    func diameterIsOneWrapsWidth(_ w: YarnWeight) {
      #expect(close(w.diameterMm, 25.4 / w.wrapsPerInch, within: 1e-9))
    }

    @Test func diameterGrowsFromLaceToJumbo() {
      let d = YarnWeight.allCases.map(\.diameterMm)
      #expect(zip(d, d.dropFirst()).allSatisfy { $0 < $1 })
    }

    // MARK: the standard build

    @Test func standardWorstedIsThreePliesPliedS() {
      let y = YarnStructure.standard(.worsted)
      #expect(y.fiber == .wool)
      #expect(y.plies == 3)
      #expect(y.plyTwist == .s)
      #expect(y.diameterMm == YarnWeight.worsted.diameterMm)
      // A 30° helix on a 0.2822 cm strand: tan 30° / (π × 0.2822) ≈ 0.651 turns per cm.
      #expect(
        close(y.twistPerCm, tan(30 * Double.pi / 180) / (Double.pi * 0.28222), within: 0.001)
      )
      #expect(close(y.twistPerCm, 0.651, within: 0.001))
    }

    @Test func standardKeepsTheFiberItsGiven() {
      #expect(YarnStructure.standard(.dk, fiber: .silk).fiber == .silk)
    }

    @Test func aThinnerWeightHasMoreTwist() {
      let t = YarnWeight.allCases.map { YarnStructure.standard($0).twistPerCm }
      #expect(zip(t, t.dropFirst()).allSatisfy { $0 > $1 })
    }

    // MARK: twist

    @Test func singlesTwistTheOtherWay() {
      #expect(YarnStructure.standard(.worsted).singlesTwist == .z)
      var y = YarnStructure.standard(.worsted)
      y.plyTwist = .z
      #expect(y.singlesTwist == .s)
    }

    @Test func twistSigns() {
      #expect(Twist.z.sign == 1)
      #expect(Twist.s.sign == -1)
      #expect(Twist.s.opposite == .z && Twist.z.opposite == .s)
    }

    // MARK: validate

    @Test(arguments: YarnWeight.allCases, Fiber.allCases)
    func everyStandardBuildValidates(_ w: YarnWeight, _ f: Fiber) throws {
      try YarnStructure.standard(w, fiber: f).validate()
    }

    @Test(arguments: [0, 9])
    func validateRefusesPlies(_ plies: Int) {
      var y = YarnStructure.standard(.worsted)
      y.plies = plies
      #expect(throws: DesignError.invalidYarn) { try y.validate() }
    }

    @Test func validateRefusesNoTwist() {
      var y = YarnStructure.standard(.worsted)
      y.twistPerCm = 0
      #expect(throws: DesignError.invalidYarn) { try y.validate() }
    }

    @Test func validateRefusesNoThickness() {
      var y = YarnStructure.standard(.worsted)
      y.diameterMm = 0
      #expect(throws: DesignError.invalidYarn) { try y.validate() }
    }

    // MARK: saving

    @Test func roundTripsThroughJSONByName() throws {
      let y = YarnStructure(
        fiber: .mohair,
        plies: 2,
        plyTwist: .z,
        twistPerCm: 1.25,
        diameterMm: 3,
      )
      let data = try JSONEncoder().encode(y)
      #expect(try JSONDecoder().decode(YarnStructure.self, from: data) == y)
      let json = try #require(String(data: data, encoding: .utf8))
      #expect(json.contains("\"mohair\""))
      #expect(json.contains("\"z\""))
    }

    @Test func fiberNames() {
      #expect(Fiber.wool.name == "Wool")
      #expect(Fiber.bamboo.name == "Bamboo (viscose)")
      #expect(Fiber.allCases.count == 7)
    }
  }
#endif
