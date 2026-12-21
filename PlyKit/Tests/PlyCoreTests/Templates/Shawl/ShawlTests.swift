// Step T1's tests (M5): the top-down triangle shawl. The worked example is the stage page's
// (ShawlSpec.plan): the wedge, worsted (18 sts and 24 rows per 10 cm), 60 cm deep, 2 edge stitches.
// The geometry (a right triangle per row, a wingspan of twice the spine) is to confirm.
#if M5_T1
import Testing

@testable import PlyCore

@Suite("Shawl") struct ShawlTests {
  private let k = Stitch.knit
  private let p = Stitch.purl
  private let yo = Stitch.yo

  private func standardPlan() throws -> ShawlPlan {
    try ShawlSpec.standard.plan(body: shawlWedge, materials: worsted)
  }

  // MARK: the spec

  @Test func theStandardShawl() {
    #expect(ShawlSpec.standard == ShawlSpec(depthCm: 60, edgeStitches: 2))
    #expect(ShawlSpec.standard.construction == .flat)
    #expect(ShawlSpec.standard.growth == .growing)
  }

  @Test func otherSpecsStayFixed() {
    #expect(ScarfSpec.standard.growth == .fixed)
    #expect(CowlSpec.standard.growth == .fixed)
    #expect(HatSpec.standard.growth == .fixed)
  }

  @Test(arguments: [
    ShawlSpec(depthCm: 10, edgeStitches: 2), ShawlSpec(depthCm: 200, edgeStitches: 2),
    ShawlSpec(depthCm: 60, edgeStitches: -1), ShawlSpec(depthCm: 60, edgeStitches: 7),
  ])
  func badSizesAreRefused(_ s: ShawlSpec) {
    #expect(throws: DesignError.invalidSize) { try s.validate() }
  }

  // MARK: the plan

  @Test func theWorkedExample() throws {
    // Cast on 2·2 (half) + 2·2 (edges) + 1 (center) = 9. A row moves the spine 0.5008 cm, so 60 cm is
    // 119.8 rows: 60 passes of the 2 box rows, 120 rows. Each RS row adds 4: 9 + 60·4 = 249.
    let plan = try standardPlan()
    #expect(plan.castOn == 9)
    #expect(plan.edgeStitches == 2)
    #expect(plan.added == 1)
    #expect(plan.passes == 60)
    #expect(plan.totalRows == 120)
    #expect(plan.finalStitches == 249)
    // Blocked: 50 cm of rows by a 122-stitch half (67.8 cm); the spine is the half's slant.
    #expect(close(plan.spineCm, 60.40))
    #expect(close(plan.wingspanCm, 120.81))
  }

  @Test func repeatsGrowEachPass() throws {
    let plan = try standardPlan()
    #expect(plan.repeats(inPass: 0) == 1)
    #expect(plan.repeats(inPass: 1) == 2)
    #expect(plan.repeats(inPass: 59) == 60)
  }

  @Test func aChartThatDoesntGrowCantSize() throws {
    #expect(throws: DesignError.invalidRepeat) {
      try ShawlSpec.standard.plan(body: StitchChart.seed, materials: worsted)
    }
  }

  @Test func aDeeperShawlWorksMorePasses() throws {
    let deep = try ShawlSpec(depthCm: 90, edgeStitches: 2).plan(body: shawlWedge, materials: worsted)
    #expect(deep.passes > (try standardPlan()).passes)
  }

  // MARK: the fabric

  @Test func theFirstRowsReadEdgeHalfCenterHalfEdge() throws {
    let spec = ShawlSpec.standard
    let f = spec.fabric(plan: try standardPlan(), chart: shawlWedge, gauge: worsted.gauge)
    // Row 0, RS: garter edges show as Vs. The halves are the same chart row, not mirrored.
    #expect(stitches(f.rows[0]) == [k, k, yo, k, k, yo, k, yo, k, k, yo, k, k])
    // Row 1, WS: the garter edges show as bumps; the stockinette center still shows a V.
    #expect(stitches(f.rows[1]) == [p, p] + times(4, [k]) + [k] + times(4, [k]) + [p, p])
    // Row 2 starts pass 1: two repeats in each half.
    #expect(stitches(f.rows[2]) == [k, k, yo] + times(4, [k]) + [yo, k, yo] + times(4, [k]) + [yo, k, k])
  }

  @Test func everyRowTakesWhatTheRowBeforeMade() throws {
    let plan = try standardPlan()
    let f = ShawlSpec.standard.fabric(plan: plan, chart: shawlWedge, gauge: worsted.gauge)
    #expect(f.rows.count == 120)
    var onNeedle = plan.castOn
    for (i, row) in f.rows.enumerated() {
      #expect(row.reduce(0) { $0 + $1.stitch.consumes } == onNeedle, "row \(i)")
      onNeedle = row.count  // every stitch in a fabric row makes one
    }
    #expect(onNeedle == plan.finalStitches)
    #expect(f.widest == 249)
  }

  // MARK: the pattern

  @Test func thePattern() throws {
    // A plain cast-on and "bind off loosely" stand in for the usual garter tab and stretchy bind-off
    // (to confirm). WS rows write "1 sts before m" the way the scarf writes "last 1 sts" (to confirm).
    #expect(
      ShawlSpec.standard.pattern(plan: try standardPlan(), chart: shawlWedge) == [
        "Cast on 9 sts. Place a marker each side of st 5, the center stitch.",
        "Row 1 (RS): k2, yo, *k2; rep from * to m, yo, sm, k1, sm, yo, *k2; rep from * to last 2 sts, yo, k2.",
        "Row 2 (WS): k2, p1, *p2; rep from * to 1 sts before m, p1, sm, p1, sm, p1, *p2; rep from * to last 3 sts, p1, k2.",
        "Repeat rows 1–2 59 more times. Each time, work the * repeat 1 more time in each half.",
        "249 sts. Bind off loosely.",
      ]
    )
  }

  // MARK: the template

  @Test func theShawlIsATemplate() throws {
    #expect(Template.Kind.allCases == [.scarf, .cowl, .hat, .shawl])
    #expect(Template.Kind.shawl.name == "Shawl")
    #expect(Template.standard(.shawl) == .shawl(spec: .standard))
    #expect(Template.standard(.shawl).construction == .flat)
    #expect(Template.standard(.shawl).growth == .growing)
    #expect(Template.standard(.scarf).growth == .fixed)
  }

  @Test func deriveChecksTheChartAsGrowing() throws {
    let shawl = Template.standard(.shawl).derive(chart: shawlWedge, materials: worsted)
    #expect(shawl.issues.isEmpty)
    guard case .shawl(let plan) = try shawl.plan.get() else {
      Issue.record("expected a shawl plan")
      return
    }
    #expect(plan == (try standardPlan()))
    #expect(try shawl.plan.get().castOn == 9)
    // The same chart in a scarf: its edges grow, which a fixed piece can't.
    let scarf = Template.standard(.scarf).derive(chart: shawlWedge, materials: worsted)
    #expect(scarf.issues == [ChartIssue(row: 0, kind: .unbalanced, delta: 2)])
  }

  @Test func aShawlDesignRoundTrips() throws {
    var d = Design()
    d.template = .standard(.shawl)
    d.chart = Chart(shawlWedge)
    #expect(try Design(fileData: d.fileData()) == d)
  }
}
#endif
