// Step R3's tests (M2): the hat and its wedge crown. The worked example is on the M2 page, R3.
import Testing

@testable import PlyCore

@Suite("Hat") struct HatTests {
  @Test func standardIsAnAdultBeanie() {
    let s = HatSpec.standard
    #expect(s.headCm == 56 && s.easePercent == -10)
    #expect(s.heightCm == 21 && s.brimCm == 5)
    #expect(s.rib == .k2p2 && s.crownSections == 8)
    #expect(s.construction == .round)
    #expect(close(s.targetCm, 50.4))  // 56 × 0.90
  }

  // MARK: the worked example: worsted (18 sts, 24 rows per 10 cm), seed chart

  @Test func castOnRoundsToTheChartAndTheRib() throws {
    // 50.4 cm → 90.72 sts; lcm(2, 4) = 4 → 23 × 4 = 92.
    let p = try HatSpec.standard.plan(body: StitchChart.seed, materials: worsted)
    #expect(p.castOn == 92)
    #expect(p.repeatsAround == 46)
    #expect(close(p.circumferenceCm, 51.11))
  }

  @Test func theCrownNeedsASetupRound() throws {
    // 92 isn't a multiple of 8: decrease evenly to 88, then 11 per section.
    let c = try HatSpec.standard.plan(body: StitchChart.seed, materials: worsted).crown
    #expect(c.setup == (try EvenSpread(from: 92, to: 88, construction: .round)))
    #expect(c.sections == 8)
    #expect(c.perSection == 11)
    #expect(c.rounds == 20)  // setup 1 + 10 decrease + 9 plain
    #expect(c.stitchesMade == 960)  // 88 + 8·(10+…+1) + 8·(10+…+2)
    #expect(c.endStitches == 8)
  }

  @Test func theBodyGetsWhatTheBrimAndCrownLeave() throws {
    // brim 12 rnds (5.0 cm); crown 20 rnds (8.33 cm); body 7.67 cm → 18.4 rnds → 9 repeats.
    let p = try HatSpec.standard.plan(body: StitchChart.seed, materials: worsted)
    #expect(p.brimRounds == 12)
    #expect(close(p.crownCm, 8.33))
    #expect(p.chartHeight == 2)
    #expect(p.repeatsUp == 9)
    #expect(p.bodyRounds == 18)
    #expect(p.totalRounds == 50)
    #expect(close(p.heightCm, 20.83))
  }

  #if !M4_C4  // M4: moves to YardageTests, counted from the fabric
    @Test func yarnCountsTheShrinkingCrown() throws {
      // 92 × (12 + 18) + 960 = 3720 sts.
      let p = try HatSpec.standard.plan(body: StitchChart.seed, materials: worsted)
      #expect(p.yarn.stitches == 3720)
      #expect(close(p.yarn.meters, worsted.gauge.meters(forStitches: 3720)))
      #expect(p.yarn.skeins == 1)
    }
  #endif

  // MARK: other crowns

  @Test func aMultipleOfTheSectionsNeedsNoSetup() throws {
    // 59.3 cm head → 53.37 cm → 96.07 sts → 96 = 8 × 12.
    var s = HatSpec.standard
    s.headCm = 59.3
    let p = try s.plan(body: StitchChart.seed, materials: worsted)
    #expect(p.castOn == 96)
    #expect(p.crown.setup == nil)
    #expect(p.crown.perSection == 12)
    #expect(p.crown.rounds == 21)  // 11 decrease + 10 plain
    #expect(p.crown.stitchesMade == 1048)  // 8·(11+…+1) + 8·(11+…+2)
  }

  @Test func noBrimDropsTheRibFromTheRounding() throws {
    var s = HatSpec.standard
    s.brimCm = 0
    let p = try s.plan(body: StitchChart.seed, materials: worsted)
    #expect(p.castOn == 90)  // 90.72 → nearest multiple of 2 only
    #expect(p.brimRounds == 0)
    #expect(p.crown.setup == (try EvenSpread(from: 90, to: 88, construction: .round)))
  }

  @Test func moreSectionsMeanAShorterCrown() throws {
    var s = HatSpec.standard
    s.crownSections = 10  // 92 → 90, 9 per section: 1 + 8 + 7 = 16 rounds
    let p = try s.plan(body: StitchChart.seed, materials: worsted)
    #expect(p.crown.perSection == 9)
    #expect(p.crown.rounds == 16)
  }

  // MARK: hats that can't be knit

  @Test func tooShortForItsCrown() {
    // brim 5 cm + crown 8.33 cm already pass 12 cm.
    var s = HatSpec.standard
    s.heightCm = 12
    #expect(throws: DesignError.invalidShaping) {
      try s.plan(body: StitchChart.seed, materials: worsted)
    }
  }

  @Test func tooFewStitchesForTheSections() {
    // Jumbo (6 sts/10 cm) round a 22.5 cm target: 12 sts → 8 to start → 1 per section.
    var s = HatSpec.standard
    s.headCm = 30
    s.easePercent = -25
    let jumbo = Materials(
      gauge: YarnWeight.jumbo.typicalGauge,
      yarn: Yarn(weight: .jumbo, metersPerSkein: 50),
    )
    #expect(throws: DesignError.invalidShaping) {
      try s.plan(body: StitchChart.seed, materials: jumbo)
    }
  }

  @Test func invalidHatsThrow() {
    func plan(_ change: (inout HatSpec) -> Void) throws(DesignError) {
      var s = HatSpec.standard
      change(&s)
      _ = try s.plan(body: StitchChart.seed, materials: worsted)
    }
    #expect(throws: DesignError.invalidSize) { try plan { $0.headCm = 29 } }
    #expect(throws: DesignError.invalidSize) { try plan { $0.headCm = 71 } }
    #expect(throws: DesignError.invalidSize) { try plan { $0.easePercent = 1 } }
    #expect(throws: DesignError.invalidSize) { try plan { $0.easePercent = -26 } }
    #expect(throws: DesignError.invalidSize) { try plan { $0.heightCm = 9 } }
    #expect(throws: DesignError.invalidSize) { try plan { $0.heightCm = 36 } }
    #expect(throws: DesignError.invalidSize) { try plan { $0.brimCm = -1 } }
    #expect(throws: DesignError.invalidSize) { try plan { $0.brimCm = 16 } }
    #expect(throws: DesignError.invalidSize) { try plan { $0.crownSections = 3 } }
    #expect(throws: DesignError.invalidSize) { try plan { $0.crownSections = 13 } }
    #expect(throws: DesignError.invalidSize) { try plan { $0.rib = Rib(knit: 0, purl: 2) } }
  }

  // MARK: the hat as a template (R3 adds the case)

  @Test func theHatCase() throws {
    #expect(Template.Kind.allCases == [.scarf, .cowl, .hat])
    #expect(Template.Kind.hat.name == "Hat")
    #expect(Template.standard(.hat) == .hat(spec: .standard))
    #expect(Template.standard(.hat).construction == .round)
    let derived = Template.standard(.hat).derive(
      chart: try StitchChart(width: 2, height: 3),
      materials: worsted,
    )
    #expect(derived.issues.isEmpty)
    #expect(try derived.plan.get().castOn == 92)
  }

  @Test func aHatDesignRoundTripsAsHat() throws {
    var d = Design()
    d.template = .standard(.hat)
    let data = try d.fileData()
    #expect(try Design(fileData: data) == d)
    #expect(String(decoding: data, as: UTF8.self).contains("\"hat\" : {\n      \"spec\" : {"))
  }
}
