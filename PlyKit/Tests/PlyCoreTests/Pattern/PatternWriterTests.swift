// Step P7's tests. Exact strings: when the knitter changes the wording, change it here first.
import Testing

@testable import PlyCore

@Suite("PatternWriter") struct PatternWriterTests {
  // MARK: one row

  @Test func ribOnRSReadsRightToLeftWithEdges() throws {
    let rib = try StitchChart(rows: [[.knit, .purl]])
    #expect(
      PatternWriter.row(0, of: rib, label: 1, edgeStitches: 3)
        == "Row 1 (RS): k3, *p1, k1; rep from * to last 3 sts, k3."
    )
  }

  @Test func seedOnWSReadsLeftToRightAndSwaps() {
    // Row 1 is [purl, knit]; on WS, purl is worked k and knit is worked p.
    #expect(
      PatternWriter.row(1, of: StitchChart.seed, label: 2, edgeStitches: 0)
        == "Row 2 (WS): *k1, p1; rep from * to end."
    )
  }

  @Test func laceOnRS() throws {
    let lace = try StitchChart(rows: [[.k2tog, .yo, .knit, .yo, .ssk]])
    #expect(
      PatternWriter.row(0, of: lace, label: 1, edgeStitches: 0)
        == "Row 1 (RS): *ssk, yo, k1, yo, k2tog; rep from * to end."
    )
  }

  @Test func laceOnWS() throws {
    let lace = try StitchChart(rows: [[.k2tog, .yo, .knit, .yo, .ssk]])
    #expect(
      PatternWriter.row(0, of: lace, label: 2, edgeStitches: 0)
        == "Row 2 (WS): *p2tog, yo, p1, yo, ssp; rep from * to end."
    )
  }

  @Test func runsGroupNeighbors() throws {
    let c = try StitchChart(rows: [[.yo, .yo, .k2tog, .k2tog, .knit, .knit, .knit]])
    #expect(
      PatternWriter.row(0, of: c, label: 1, edgeStitches: 0)
        == "Row 1 (RS): *k3, [k2tog] 2 times, [yo] 2 times; rep from * to end."
    )
  }

  @Test func noStitchIsSkippedAndJoinsRuns() throws {
    let c = try StitchChart(rows: [[.knit, .noStitch, .knit, .purl]])
    #expect(
      PatternWriter.row(0, of: c, label: 1, edgeStitches: 0)
        == "Row 1 (RS): *p1, k2; rep from * to end."
    )
  }

  @Test func theLabelDecidesTheSide() throws {
    let rib = try StitchChart(rows: [[.knit, .purl]])
    #expect(PatternWriter.row(0, of: rib, label: 7, edgeStitches: 0).hasPrefix("Row 7 (RS): "))
    #expect(PatternWriter.row(0, of: rib, label: 8, edgeStitches: 0).hasPrefix("Row 8 (WS): "))
  }

  @Test func runsFromCellsInReadingOrder() {
      // M5: runs are built from units (CablePatternTests has the cable cases).
      let cells = [Stitch.knit, .knit, .purl, .yo].enumerated().map {
        StitchUnit(cols: $0.offset..<$0.offset + 1, stitch: $0.element, color: 0, broken: false)
      }
    let runs = PatternWriter.runs(of: cells, on: .rs, colored: false)
    #expect(runs.map(\.text) == ["k2", "p1", "yo"])
  }

  // MARK: the whole pattern

  /// The writer never reads the size or the yarn, so they're zero.
  static func plan(repeatsUp: Int, borderRows: Int) -> ScarfPlan {
      // M5: the plan holds the body's rows (the seed's 2, repeatsUp times) in place of the chart's height.
      ScarfPlan(
        castOn: 12,
        repeatsAcross: 4,
        repeatsUp: repeatsUp,
        borderRows: borderRows,
        bodyRows: 2 * repeatsUp,
        totalRows: 2 * repeatsUp + 2 * borderRows,
        widthCm: 0,
        lengthCm: 0,
      )
  }

  /// The whole scarf pattern, as its lines' text.
  static func whole(spec: ScarfSpec, plan: ScarfPlan, chart: StitchChart) -> [String] {
    PatternWriter.scarf(spec: spec, plan: plan, chart: chart).map(\.text)
  }

  @Test func wholePatternWithBordersAndRepeats() {
    var spec = ScarfSpec.standard
    spec.edgeStitches = 2
    let lines = Self.whole(
      spec: spec,
      plan: Self.plan(repeatsUp: 3, borderRows: 2),
      chart: StitchChart.seed,
    )
    #expect(
      lines == [
        "Cast on 12 sts.",
        "Rows 1–2: knit.",
        "Row 3 (RS): k2, *p1, k1; rep from * to last 2 sts, k2.",
        "Row 4 (WS): k2, *k1, p1; rep from * to last 2 sts, k2.",
        "Repeat rows 3–4 2 more times.",
        "Rows 9–10: knit.",
        "Bind off all sts knitwise.",
      ]
    )
  }

  @Test func wholePatternWithNoBordersAndOneRepeat() {
    var spec = ScarfSpec.standard
    spec.edgeStitches = 0
    let lines = Self.whole(
      spec: spec,
      plan: Self.plan(repeatsUp: 1, borderRows: 0),
      chart: StitchChart.seed,
    )
    #expect(
      lines == [
        "Cast on 12 sts.",
        "Row 1 (RS): *p1, k1; rep from * to end.",
        "Row 2 (WS): *k1, p1; rep from * to end.",
        "Bind off all sts knitwise.",
      ]
    )
  }

  @Test func theRepeatLineCountsAndNumbersInWords() throws {
    func repeatLine(rows: Int, passes: Int, _ construction: Construction) throws -> String? {
      PatternWriter.chartLines(
        try StitchChart(width: 2, height: rows), firstLabel: 7, passes: passes, construction: construction,
      ) { _, _ in "" }.first { $0.repeating != nil }?.text
    }
    #expect(try repeatLine(rows: 2, passes: 2, .flat) == "Repeat rows 7–8 once more.")
    #expect(try repeatLine(rows: 1, passes: 46, .round) == "Repeat rnd 7 45 more times.")
    #expect(try repeatLine(rows: 1, passes: 2, .round) == "Repeat rnd 7 once more.")
    #expect(try repeatLine(rows: 2, passes: 1, .flat) == nil)
  }
}
