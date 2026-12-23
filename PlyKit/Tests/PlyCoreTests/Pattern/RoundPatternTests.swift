// Step R4's tests (M2): written rounds, spreads and crowns. Exact strings: when the knitter
// changes the wording, change it here first.
import Testing

@testable import PlyCore

@Suite("Round patterns") struct RoundPatternTests {
  static let join =
    "Join to work in the round, being careful not to twist; place marker for beginning of round."

  // MARK: one round

  @Test func everyRoundReadsRightToLeftOnTheRightSide() {
    // Row 1 of the seed chart is [purl, knit]: flat it's a WS row (k1, p1 swapped);
    // in the round it's read right to left as it is.
    #expect(
      PatternWriter.row(0, of: StitchChart.seed, label: 7, edgeStitches: 0, construction: .round)
        == "Rnd 7: *p1, k1; rep from * around."
    )
    #expect(
      PatternWriter.row(1, of: StitchChart.seed, label: 8, edgeStitches: 0, construction: .round)
        == "Rnd 8: *k1, p1; rep from * around."
    )
  }

  @Test func laceIsNeverWorkedAsItsWSOpposite() throws {
    let lace = try StitchChart(rows: [[.k2tog, .yo, .knit, .yo, .ssk]])
    #expect(
      PatternWriter.row(0, of: lace, label: 2, edgeStitches: 0, construction: .round)
        == "Rnd 2: *ssk, yo, k1, yo, k2tog; rep from * around."
    )
  }

  @Test func garterInTheRoundAlternates() {
    #expect(
      PatternWriter.garterRounds(1, 6)
        == "Rnds 1–6: alternate knit and purl rounds, starting with knit."
    )
  }

  // MARK: spreading evenly

  @Test func spreadWording() throws {
    func words(_ from: Int, _ to: Int, _ c: Construction) throws -> String {
      PatternWriter.spread(try EvenSpread(from: from, to: to, construction: c))
    }
    #expect(try words(100, 90, .round) == "*k8, k2tog; rep from * around")
    #expect(try words(90, 100, .round) == "*k9, m1; rep from * around")
    #expect(try words(100, 50, .flat) == "*k2tog; rep from * to end")
    #expect(try words(100, 90, .flat) == "k4, k2tog, [k8, k2tog] 9 times, k4")
    #expect(
      try words(100, 93, .round)
        == "[k12, k2tog] 3 times, k13, k2tog, [k12, k2tog] 2 times, k13, k2tog"
    )
    #expect(try words(40, 40, .round) == "k40")
  }

  // MARK: the cowl

  @Test func standardCowl() throws {
    let spec = CowlSpec.standard
    let plan = try spec.plan(body: StitchChart.seed, materials: worsted)
    #expect(
      PatternWriter.cowl(spec: spec, plan: plan, chart: StitchChart.seed).map(\.text) == [
        "Cast on 108 sts.",
        Self.join,
        "Rnds 1–6: alternate knit and purl rounds, starting with knit.",
        "Rnd 7: *p1, k1; rep from * around.",
        "Rnd 8: *k1, p1; rep from * around.",
        "Repeat rnds 7–8 23 more times.",
        "Rnds 55–60: alternate knit and purl rounds, starting with knit.",
        "Bind off loosely.",
      ]
    )
  }

  // MARK: the hat

  @Test func standardHat() throws {
    let spec = HatSpec.standard
    let plan = try spec.plan(body: StitchChart.seed, materials: worsted)
    #expect(
      PatternWriter.hat(spec: spec, plan: plan, chart: StitchChart.seed).map(\.text) == [
        "Cast on 92 sts.",
        Self.join,
        "Rnds 1–12: *k2, p2; rep from * around.",
        "Rnd 13: *p1, k1; rep from * around.",
        "Rnd 14: *k1, p1; rep from * around.",
        "Repeat rnds 13–14 8 more times.",
        "Rnd 31: *k21, k2tog; rep from * around — 88 sts.",
        "Rnd 32: *k9, k2tog; rep from * around — 80 sts.",
        "Rnd 33: knit.",
        "Rnd 34: *k8, k2tog; rep from * around — 72 sts.",
        "Rnd 35: knit.",
        "Rnd 36: *k7, k2tog; rep from * around — 64 sts.",
        "Rnd 37: knit.",
        "Rnd 38: *k6, k2tog; rep from * around — 56 sts.",
        "Rnd 39: knit.",
        "Rnd 40: *k5, k2tog; rep from * around — 48 sts.",
        "Rnd 41: knit.",
        "Rnd 42: *k4, k2tog; rep from * around — 40 sts.",
        "Rnd 43: knit.",
        "Rnd 44: *k3, k2tog; rep from * around — 32 sts.",
        "Rnd 45: knit.",
        "Rnd 46: *k2, k2tog; rep from * around — 24 sts.",
        "Rnd 47: knit.",
        "Rnd 48: *k1, k2tog; rep from * around — 16 sts.",
        "Rnd 49: knit.",
        "Rnd 50: *k2tog; rep from * around — 8 sts.",
        "Cut yarn, leaving a 15 cm (6 in) tail. Thread it through the remaining 8 sts and pull tight.",
      ]
    )
  }

  @Test func aCrownWithoutSetupStartsDecreasing() throws {
    var spec = HatSpec.standard
    spec.headCm = 59.3  // 96 sts: 12 per section, no setup round
    let plan = try spec.plan(body: StitchChart.seed, materials: worsted)
    let crown = PatternWriter.crownLines(plan.crown, firstRound: 31).map(\.text)
    #expect(crown.first == "Rnd 31: *k10, k2tog; rep from * around — 88 sts.")
    #expect(crown.count == plan.crown.rounds + 1)  // one line per round, plus the finishing line
  }

  @Test func aHatWithoutABrimStartsWithTheChart() throws {
    var spec = HatSpec.standard
    spec.brimCm = 0
    let plan = try spec.plan(body: StitchChart.seed, materials: worsted)
    let lines = PatternWriter.hat(spec: spec, plan: plan, chart: StitchChart.seed).map(\.text)
    #expect(lines[2] == "Rnd 1: *p1, k1; rep from * around.")
  }

  @Test func theTailIs15cm() {
    #expect(PatternWriter.tailCm == 15)
  }

  // MARK: through the template

  @Test func templatesWriteTheirOwnPatterns() throws {
    let cowl = Template.standard(.cowl).derive(chart: StitchChart.seed, materials: worsted)
    #expect(cowl.pattern.first == "Cast on 108 sts.")
    #expect(cowl.pattern.last == "Bind off loosely.")
    let hat = Template.standard(.hat).derive(chart: StitchChart.seed, materials: worsted)
    #expect(hat.pattern.count == 27)
  }
}
