// Step K2's tests (M3): every template's fabric, and derive carrying it.
// The worked examples are on the M3 page, K2. Worsted is 18 sts and 24 rows per 10 cm.
import Testing

@testable import PlyCore

@Suite("Template fabric") struct TemplateFabricTests {
  private let k = Stitch.knit
  private let p = Stitch.purl

  /// Garter knit every row, flat: Vs on RS rows (even, from the cast-on), bumps on WS rows.
  /// Written out from the row's parity, not through rsFace, so the test doesn't repeat the code.
  private func flatGarter(row r: Int) -> Stitch { r.isMultiple(of: 2) ? k : p }

  // MARK: every template

  @Test(arguments: Template.Kind.allCases)
  func oneRowPerPlannedRow(kind: Template.Kind) throws {
    let d = Template.standard(kind).derive(chart: StitchChart.seed, materials: worsted)
    let plan = try d.plan.get()
    let f = try #require(d.fabric)
    let rows =
      switch plan {
      case .scarf(let s): s.totalRows
      case .cowl(let c): c.totalRounds
      case .hat(let h): h.totalRounds
      }
    #expect(f.rows.count == rows)
    #expect(!stitches(f.rows.joined()).contains(.noStitch))
    #expect(close(f.stitchCm, worsted.gauge.stitchWidthCm, within: 1e-9))
    #expect(close(f.rowCm, worsted.gauge.heightCm(ofRows: 1), within: 1e-9))
  }

  @Test(arguments: Template.Kind.allCases)
  func theFabricHasTheStitchesTheYarnCounts(kind: Template.Kind) throws {
    // Both count the stitches made, so the drawing and the yardage can't disagree.
    let d = Template.standard(kind).derive(chart: StitchChart.seed, materials: worsted)
    #if M4_C4
      // M4: the yarn is counted from the fabric, color by color.
      #expect(try #require(d.fabric).stitchCount == d.yarn.reduce(0) { $0 + $1.stitches })
    #else
      let plan = try d.plan.get()
      #expect(try #require(d.fabric).stitchCount == plan.yarn.stitches)
    #endif
  }

  // MARK: scarf

  @Test func everyScarfRowIsTheCastOn() throws {
    let s = ScarfSpec.standard
    let plan = try s.plan(body: StitchChart.seed, materials: worsted)
    let f = s.fabric(plan: plan, chart: StitchChart.seed, gauge: worsted.gauge)
    #expect(f.rows.allSatisfy { $0.count == plan.castOn })
    #expect(f.widest == plan.castOn)
  }

  @Test func theScarfBorderIsGarter() throws {
    let s = ScarfSpec.standard
    let plan = try s.plan(body: StitchChart.seed, materials: worsted)
    let f = s.fabric(plan: plan, chart: StitchChart.seed, gauge: worsted.gauge)
    #expect(stitches(f.rows[0]) == times(plan.castOn, [k]))  // row 1, RS: knit shows as Vs
    #expect(stitches(f.rows[1]) == times(plan.castOn, [p]))  // row 2, WS: knit shows as bumps
  }

  @Test func scarfEdgesAreGarterAroundTheChart() throws {
    let s = ScarfSpec.standard
    let e = s.edgeStitches
    let plan = try s.plan(body: StitchChart.seed, materials: worsted)
    let f = s.fabric(plan: plan, chart: StitchChart.seed, gauge: worsted.gauge)
    for r in [plan.borderRows, plan.borderRows + 1] {  // the first RS and WS body rows
      guard case .body(let c) = plan.row(at: r) else {
        Issue.record("row \(r) should be body")
        continue
      }
      let row = stitches(f.rows[r])
      let edge = times(e, [flatGarter(row: r)])
      #expect(Array(row.prefix(e)) == edge)
      #expect(Array(row.suffix(e)) == edge)
      #expect(
        Array(row.dropFirst(e).dropLast(e))
          == stitches(Fabric.chartRow(c, of: StitchChart.seed, repeats: plan.repeatsAcross))
      )
    }
  }

  @Test func anOddChartStillSidesTheTopBorder() throws {
    // With a 3-row chart the top border can start on a WS row; its face follows the piece's row.
    let chart = try StitchChart(rows: [[.knit, .purl], [.purl, .knit], [.knit, .purl]])
    let s = ScarfSpec.standard
    let plan = try s.plan(body: chart, materials: worsted)
    let f = s.fabric(plan: plan, chart: chart, gauge: worsted.gauge)
    for r in 0..<plan.totalRows where plan.row(at: r) == .border {
      #expect(stitches(f.rows[r]) == times(plan.castOn, [flatGarter(row: r)]), "border row \(r)")
    }
  }

  // MARK: cowl

  @Test func cowlGarterStartsWithAKnitRound() throws {
    let s = CowlSpec.standard
    let plan = try s.plan(body: StitchChart.seed, materials: worsted)
    let f = s.fabric(plan: plan, chart: StitchChart.seed, gauge: worsted.gauge)
    let b = plan.borderRounds
    let n = plan.totalRounds
    #expect(b == 6)
    #expect(stitches(f.rows[0]) == times(plan.castOn, [k]))
    #expect(stitches(f.rows[1]) == times(plan.castOn, [p]))
    // the top band starts over with knit
    #expect(stitches(f.rows[n - b]) == times(plan.castOn, [k]))
    // and ends on purl: 6 rounds, 3 ridges
    #expect(stitches(f.rows[n - 1]) == times(plan.castOn, [p]))
  }

  @Test func theCowlBodyIsTheChartAround() throws {
    let s = CowlSpec.standard
    let plan = try s.plan(body: StitchChart.seed, materials: worsted)
    let f = s.fabric(plan: plan, chart: StitchChart.seed, gauge: worsted.gauge)
    let b = plan.borderRounds
    #expect(f.rows[b] == Fabric.chartRow(0, of: StitchChart.seed, repeats: plan.repeatsAround))
    #expect(f.rows[b + 1] == Fabric.chartRow(1, of: StitchChart.seed, repeats: plan.repeatsAround))
    #expect(f.rows.allSatisfy { $0.count == plan.castOn })
  }

  // MARK: hat (standard, worsted: cast-on 92, brim 12, body 18, crown 20)

  @Test func theBrimIsRibColumnsSeenFromTheFront() throws {
    let s = HatSpec.standard
    let plan = try s.plan(body: StitchChart.seed, materials: worsted)
    let f = s.fabric(plan: plan, chart: StitchChart.seed, gauge: worsted.gauge)
    #expect(plan.brimRounds == 12)
    // "*k2, p2" worked right to left reads p, p, k, k from the front.
    let brim = times(23, [p, p, k, k])
    for r in 0..<12 { #expect(stitches(f.rows[r]) == brim, "brim round \(r)") }
    #expect(f.rows[12] == Fabric.chartRow(0, of: StitchChart.seed, repeats: 46))
  }

  @Test func theCrownNarrowsAsWritten() throws {
    let s = HatSpec.standard
    let plan = try s.plan(body: StitchChart.seed, materials: worsted)
    let f = s.fabric(plan: plan, chart: StitchChart.seed, gauge: worsted.gauge)
    let crown = f.rows.suffix(20).map { stitches($0) }
    // The counts each crown line ends with: setup to 88, then 8 fewer every other round.
    #expect(
      crown.map(\.count) == [
        88, 80, 80, 72, 72, 64, 64, 56, 56, 48, 48, 40, 40, 32, 32, 24, 24, 16, 16, 8,
      ]
    )
    #expect(crown.last == times(8, [.k2tog]))
  }

  @Test func eachDecreaseRoundHasOneK2togPerSection() throws {
    let s = HatSpec.standard
    let plan = try s.plan(body: StitchChart.seed, materials: worsted)
    let f = s.fabric(plan: plan, chart: StitchChart.seed, gauge: worsted.gauge)
    let crown = f.rows.suffix(20).map { stitches($0) }
    #expect(crown[0].filter { $0 == .k2tog }.count == 4)  // the setup round: 92 → 88
    for i in stride(from: 1, to: 20, by: 2) {
      #expect(crown[i].filter { $0 == .k2tog }.count == 8, "decrease round \(i)")
      // Worked k…k then k2tog, right to left: the k2tog sits leftmost in each section.
      #expect(crown[i].first == .k2tog, "decrease round \(i)")
    }
    for i in stride(from: 2, to: 20, by: 2) {
      #expect(crown[i].allSatisfy { $0 == k }, "plain round \(i)")
    }
  }

  @Test func aHatWithNoBrimHasNoRib() throws {
    // Without a brim the cast-on needn't be a multiple of the rib, so the rib must not be asked for.
    var s = HatSpec.standard
    s.brimCm = 0
    let plan = try s.plan(body: StitchChart.seed, materials: worsted)
    let f = s.fabric(plan: plan, chart: StitchChart.seed, gauge: worsted.gauge)
    #expect(plan.brimRounds == 0)
    #expect(f.rows.count == plan.totalRounds)
    #expect(f.rows[0] == Fabric.chartRow(0, of: StitchChart.seed, repeats: plan.repeatsAround))
  }

  // MARK: derive

  @Test func aFailingPlanHasNoFabric() {
    var s = HatSpec.standard
    s.heightCm = 12  // brim + crown alone are taller: invalidShaping
    let d = Template.hat(spec: s).derive(chart: StitchChart.seed, materials: worsted)
    #expect(d.plan == .failure(.invalidShaping))
    #expect(d.fabric == nil)
    #expect(d.pattern.isEmpty)
  }

  @Test func deriveCarriesTheSpecsFabric() throws {
    let s = CowlSpec.standard
    let plan = try s.plan(body: StitchChart.seed, materials: worsted)
    let d = Template.cowl(spec: s).derive(chart: StitchChart.seed, materials: worsted)
    #expect(d.fabric == s.fabric(plan: plan, chart: StitchChart.seed, gauge: worsted.gauge))
  }
}
