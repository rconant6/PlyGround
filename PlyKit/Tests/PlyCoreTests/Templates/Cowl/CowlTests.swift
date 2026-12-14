// Step R2's tests (M2): sizing a tube, and the cowl.
import Testing

@testable import PlyCore

@Suite("Cowl") struct CowlTests {
  // MARK: round sizing

  @Test(arguments: [(6, 4, 12), (2, 4, 4), (4, 4, 4), (5, 7, 35), (1, 9, 9)])
  func lcm(a: Int, b: Int, expected: Int) {
    #expect(RoundSizing.lcm(a, b) == expected)
  }

  @Test func castOnIsTheNearestMultipleOfEveryRepeat() {
    let g = worsted.gauge  // 18 sts / 10 cm: 60 cm → 108 ideal
    #expect(RoundSizing.castOn(aroundCm: 60, gauge: g, repeats: [2]) == 108)
    #expect(RoundSizing.castOn(aroundCm: 60, gauge: g, repeats: [6, 4]) == 108)  // 9 × 12
    #expect(RoundSizing.castOn(aroundCm: 60, gauge: g, repeats: [5]) == 110)  // 21.6 → 22 × 5
  }

  @Test(arguments: [[2], [3], [6, 4], [8, 4], [7]])
  func castOnDividesByEveryWidth(widths: [Int]) {
    for cm in stride(from: 30.0, through: 120.0, by: 7.5) {
      let n = RoundSizing.castOn(aroundCm: cm, gauge: worsted.gauge, repeats: widths)
      #expect(widths.allSatisfy { n.isMultiple(of: $0) }, "\(n) sts at \(cm) cm")
    }
  }

  @Test func atLeastOneWholeRepeat() {
    #expect(RoundSizing.castOn(aroundCm: 1, gauge: worsted.gauge, repeats: [24]) == 24)
  }

  // MARK: the cowl

  @Test func standardIsA60By25CowlInTheRound() {
    let s = CowlSpec.standard
    #expect(s.circumferenceCm == 60 && s.heightCm == 25 && s.borderRidges == 3)
    #expect(s.construction == .round)
  }

  @Test func standardPlansAtWorsted() throws {
    // 108 sts around; 25 cm × 2.4 = 60 rounds: 6 + 6 garter, (60 − 12) ÷ 2 = 24 repeats.
    let p = try CowlSpec.standard.plan(body: StitchChart.seed, materials: worsted)
    #expect(p.castOn == 108)
    #expect(p.repeatsAround == 54)
    #expect(p.borderRounds == 6)
    #expect(p.chartHeight == 2)
    #expect(p.repeatsUp == 24)
    #expect(p.totalRounds == 60)
    #expect(close(p.circumferenceCm, 60))
    #expect(close(p.heightCm, 25))
    #if !M4_C4  // M4: moves to YardageTests
      #expect(p.yarn == YarnUse(stitches: 108 * 60, materials: worsted))
    #endif
  }

  @Test func theBorderChangesRoundsNotTheCastOn() throws {
    var s = CowlSpec.standard
    s.borderRidges = 0
    let p = try s.plan(body: StitchChart.seed, materials: worsted)
    #expect(p.castOn == 108)
    #expect(p.borderRounds == 0)
    #expect(p.totalRounds == 60)  // 60 ÷ 2 = 30 repeats
  }

  @Test func anUnevenHeightKeepsItsFraction() throws {
    // 26 cm × 2.4 = 62.4 rounds − 12 = 50.4 ÷ 2 → 25 repeats → 62 rounds = 25.83 cm, not 25.
    var s = CowlSpec.standard
    s.heightCm = 26
    let p = try s.plan(body: StitchChart.seed, materials: worsted)
    #expect(p.totalRounds == 62)
    #expect(close(p.heightCm, 25.83))
  }

  @Test func aWideChartRoundsTheCircumference() throws {
    // 108 ÷ 5 = 21.6 → 22 repeats → 110 sts, 61.1 cm: the schematic shows the gap.
    let p = try CowlSpec.standard.plan(body: StitchChart(width: 5, height: 2), materials: worsted)
    #expect(p.castOn == 110)
    #expect(close(p.circumferenceCm, 61.11))
  }

  @Test func invalidCowlsThrow() {
    func plan(_ change: (inout CowlSpec) -> Void) throws(DesignError) {
      var s = CowlSpec.standard
      change(&s)
      _ = try s.plan(body: StitchChart.seed, materials: worsted)
    }
    #expect(throws: DesignError.invalidSize) { try plan { $0.circumferenceCm = 29 } }
    #expect(throws: DesignError.invalidSize) { try plan { $0.circumferenceCm = 201 } }
    #expect(throws: DesignError.invalidSize) { try plan { $0.heightCm = 4 } }
    #expect(throws: DesignError.invalidSize) { try plan { $0.heightCm = 61 } }
    #expect(throws: DesignError.invalidSize) { try plan { $0.borderRidges = 21 } }
    #expect(throws: DesignError.invalidSize) { try plan { $0.borderRidges = -1 } }
    var bad = worsted
    bad.gauge.stitchesPer10cm = 0
    #expect(throws: DesignError.invalidGauge) {
      try CowlSpec.standard.plan(body: StitchChart.seed, materials: bad)
    }
  }

  // MARK: the cowl as a template (R2 adds the case)

  @Test func theCowlCase() throws {
    #expect(Template.Kind.cowl.name == "Cowl")
    #expect(Template.standard(.cowl) == .cowl(spec: .standard))
    #expect(Template.standard(.cowl).construction == .round)
    let derived = Template.standard(.cowl).derive(
      chart: try StitchChart(width: 2, height: 3),
      materials: worsted,
    )
    #expect(derived.issues.isEmpty)  // an odd height is fine in the round
    #expect(try derived.plan.get().castOn == 108)
  }

  @Test func aCowlDesignRoundTrips() throws {
    var d = Design()
    d.template = .standard(.cowl)
    #expect(try Design(fileData: d.fileData()) == d)
  }
}
