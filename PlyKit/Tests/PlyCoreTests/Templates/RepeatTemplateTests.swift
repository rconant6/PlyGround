// Step R2's tests (M5): the scarf, cowl and hat follow the chart's repeat box.
// A plain chart (the whole chart as its box) must size, knit and write as before: the existing
// Scarf, Cowl, Hat, PatternWriter and TemplateFabric suites guard that, with chartHeight renamed.
import Testing

@testable import PlyCore

@Suite("Repeat templates") struct RepeatTemplateTests {
  private let k = Stitch.knit
  private let p = Stitch.purl

  /// 6 × 4: a knit set-up row, two box rows "k, p p k k, p", a knit finishing row. Box cols 1..<5, rows 1..<3.
  static func framed() throws -> StitchChart {
    let k = Stitch.knit, p = Stitch.purl
    let row: [Stitch] = [k, p, p, k, k, p]
    return try StitchChart(
      width: 6, height: 4,
      cells: times(6, [k]) + row + row + times(6, [k]),
      box: RepeatBox(cols: 1..<5, rows: 1..<3),
    )
  }

  /// 2 × 4 in the round: set-up "k k", box rows "p k" and "k p", finishing "p p". Box rows 1..<3.
  static func banded() throws -> StitchChart {
    let k = Stitch.knit, p = Stitch.purl
    return try StitchChart(
      width: 2, height: 4,
      cells: [k, k, p, k, k, p, p, p],
      box: RepeatBox(cols: 0..<2, rows: 1..<3),
    )
  }

  // MARK: fabric

  @Test func aChartRowWorksTheEdgesOnce() throws {
    let row = Fabric.chartRow(1, of: try Self.framed(), repeats: 2)
    #expect(stitches(row) == [k] + times(2, [p, p, k, k]) + [p])
  }

  @Test func aPlainChartRowIsUnchanged() {
    let row = Fabric.chartRow(0, of: StitchChart.seed, repeats: 3)
    #expect(stitches(row) == times(3, [k, p]))
  }

  // MARK: scarf

  @Test func theScarfSizesFromTheRepeat() throws {
    // testGauge (20 sts, 28 rows per 10 cm), 19 × 150 cm, 3 edge sts, 3 ridges.
    // Across: 38 sts − 6 garter − 2 chart edges = 30; ÷ 4 = 7.5 → 8 repeats; 1 + 32 + 1 + 6 = 40.
    // Up: 420 rows − 12 border − 1 set-up − 1 finishing = 406; ÷ 2 = 203 passes; 1 + 406 + 1 = 408.
    let p = try testSpec().plan(body: Self.framed(), materials: testMaterials())
    #expect(p.repeatsAcross == 8)
    #expect(p.castOn == 40)
    #expect(p.repeatsUp == 203)
    #expect(p.bodyRows == 408)
    #expect(p.totalRows == 420)
    #expect(close(p.widthCm, 20))
    #expect(close(p.lengthCm, 150))
  }

  @Test func theChartsEdgesComeOutOfTheWidth() throws {
    // 18 cm: 36 sts − 6 garter − 2 chart edges = 28; ÷ 4 = 7 repeats; 1 + 28 + 1 + 6 = 36, the width
    // asked for. Forgetting the chart's edges would give 30 ÷ 4 = 7.5 → 8 repeats and 40 sts.
    var spec = testSpec()
    spec.widthCm = 18
    let p = try spec.plan(body: Self.framed(), materials: testMaterials())
    #expect(p.repeatsAcross == 7)
    #expect(p.castOn == 36)
  }

  @Test func scarfRowsAreBodyRows() throws {
    let p = try testSpec().plan(body: Self.framed(), materials: testMaterials())
    #expect(p.row(at: 5) == .border)
    #expect(p.row(at: 6) == .body(bodyRow: 0))
    #expect(p.row(at: 413) == .body(bodyRow: 407))
    #expect(p.row(at: 414) == .border)
  }

  @Test func theScarfFabricWorksSetupBoxAndFinishing() throws {
    let spec = testSpec()
    let c = try Self.framed()
    let plan = try spec.plan(body: c, materials: testMaterials())
    let f = spec.fabric(plan: plan, chart: c, gauge: testGauge)
    #expect(f.rows.count == 420)
    #expect(f.rows.allSatisfy { $0.count == 40 })
    // Row 6: the set-up row, RS, all knit. Row 7: the box's first row, a WS row, so its garter edges are bumps.
    #expect(stitches(f.rows[6]) == times(40, [k]))
    #expect(stitches(f.rows[7]) == times(3, [p]) + [k] + times(8, [p, p, k, k]) + [p] + times(3, [p]))
    // Row 413: the finishing row (chart row 3), a WS row.
    #expect(stitches(f.rows[413]) == times(3, [p]) + times(34, [k]) + times(3, [p]))
  }

  @Test func theScarfPatternWritesEachRegion() throws {
    let spec = testSpec()
    let c = try Self.framed()
    let plan = try spec.plan(body: c, materials: testMaterials())
    // RS rows read right to left, so the right edge comes first. "to last 4 sts" is the left
    // edge's 1 and the garter's 3. The edges stay written apart ("k1, k3"): to confirm.
    #expect(
      PatternWriter.scarf(spec: spec, plan: plan, chart: c).map(\.text) == [
        "Cast on 40 sts.",
        "Rows 1–6: knit.",
        "Row 7 (RS): k3, k1, *k4; rep from * to last 4 sts, k1, k3.",
        "Row 8 (WS): k3, p1, *k2, p2; rep from * to last 4 sts, k1, k3.",
        "Row 9 (RS): k3, p1, *k2, p2; rep from * to last 4 sts, k1, k3.",
        "Repeat rows 8–9 202 more times.",
        "Row 414 (WS): k3, p1, *p4; rep from * to last 4 sts, p1, k3.",
        "Rows 415–420: knit.",
        "Bind off all sts knitwise.",
      ]
    )
  }

  @Test func aRowWithoutGarterEdges() throws {
    // e = 0: the chart's own edges still frame the repeat.
    #expect(
      PatternWriter.row(1, of: try Self.framed(), label: 2, edgeStitches: 0)
        == "Row 2 (WS): p1, *k2, p2; rep from * to last 1 sts, k1."
    )
  }

  // MARK: in the round

  @Test(arguments: [Template.Kind.cowl, .hat])
  func roundTemplatesRefuseEdgeColumns(kind: Template.Kind) throws {
    let derived = Template.standard(kind).derive(chart: try Self.framed(), materials: worsted)
    #expect(derived.plan == .failure(.invalidRepeat))
  }

  @Test func theCowlCountsSetupAndFinishingRounds() throws {
    // Worsted (18 sts, 24 rows per 10 cm): 108 around as with the seed; 60 rounds − 12 garter − 2 = 46,
    // ÷ 2 = 23 passes; 1 + 46 + 1 = 48 body rounds.
    let p = try CowlSpec.standard.plan(body: Self.banded(), materials: worsted)
    #expect(p.castOn == 108)
    #expect(p.repeatsAround == 54)
    #expect(p.repeatsUp == 23)
    #expect(p.bodyRounds == 48)
    #expect(p.totalRounds == 60)
  }

  @Test func theCowlFabricFollowsTheLayout() throws {
    let c = try Self.banded()
    let spec = CowlSpec.standard
    let plan = try spec.plan(body: c, materials: worsted)
    let f = spec.fabric(plan: plan, chart: c, gauge: worsted.gauge)
    #expect(f.rows.count == 60)
    #expect(stitches(f.rows[6]) == times(54, [k, k]))  // set-up
    #expect(stitches(f.rows[7]) == times(54, [p, k]))  // box row 1
    #expect(stitches(f.rows[8]) == times(54, [k, p]))  // box row 2
    #expect(stitches(f.rows[9]) == times(54, [p, k]))  // pass 2
    #expect(stitches(f.rows[53]) == times(54, [p, p]))  // finishing: 6 + 48 − 1
  }

  @Test func chartRoundsWriteSetupBoxAndFinishing() throws {
    // Round rows read right to left: "p k" is "k1, p1".
    #expect(
      PatternWriter.chartRounds(try Self.banded(), from: 7, repeatsUp: 23).map(\.text) == [
        "Rnd 7: *k2; rep from * around.",
        "Rnd 8: *k1, p1; rep from * around.",
        "Rnd 9: *p1, k1; rep from * around.",
        "Repeat rnds 8–9 22 more times.",
        "Rnd 54: *p2; rep from * around.",
      ]
    )
    #expect(PatternWriter.chartRounds(try Self.banded(), from: 1, repeatsUp: 1).map(\.text).count == 4)
  }

  @Test func theHatsBodyFollowsTheLayout() throws {
    let c = try Self.banded()
    let plan = try HatSpec.standard.plan(body: c, materials: worsted)
    #expect(plan.bodyRounds == c.bodyRowCount(passes: plan.repeatsUp))
    let f = HatSpec.standard.fabric(plan: plan, chart: c, gauge: worsted.gauge)
    #expect(f.rows.count == plan.totalRounds)
    #expect(stitches(f.rows[plan.brimRounds]) == times(plan.repeatsAround, [k, k]))  // set-up
    #expect(stitches(f.rows[plan.brimRounds + plan.bodyRounds - 1]) == times(plan.repeatsAround, [p, p]))
  }

  @Test func aRepeatOfNoStitchesCantSize() throws {
    let empty = try StitchChart(width: 2, height: 2, cells: [.noStitch, .noStitch, k, k])
    #expect(throws: DesignError.invalidRepeat) {
      try testSpec().plan(body: empty, materials: testMaterials())
    }
  }
}
