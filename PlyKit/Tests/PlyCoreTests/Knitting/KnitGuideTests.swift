// The knitting guide and progress: every row as the knitter meets it, and where she is.
import Foundation
import Testing

@testable import PlyCore

@Suite("Knitting") struct KnitGuideTests {
  static func derived(_ kind: Template.Kind) -> Derived {
    Template.standard(kind).derive(chart: sampleChart(for: kind), materials: worsted)
  }

  // MARK: the guide

  @Test(arguments: Template.Kind.allCases)
  func theFabricHasARowPerPatternRow(kind: Template.Kind) throws {
    let d = Self.derived(kind)
    let guide = try #require(d.guide)
    #expect(guide.count > 0)
    #expect(d.fabric?.rows.count == guide.count, "\(kind)")
    #expect(guide.rows.map(\.number) == Array(1...guide.count))
  }

  @Test(arguments: Template.Kind.allCases)
  func eachRowsStitchesAreItsFabricRows(kind: Template.Kind) throws {
    let d = Self.derived(kind)
    let guide = try #require(d.guide), fabric = try #require(d.fabric)
    #expect(guide.rows.map(\.stitches) == fabric.rows.map(\.count))
  }

  @Test(arguments: Template.Kind.allCases)
  func everyRowPointsAtALineThatCoversRows(kind: Template.Kind) throws {
    let d = Self.derived(kind)
    let guide = try #require(d.guide)
    for row in guide.rows {
      let line = try #require(row.line)  // every template's writer covers every row
      #expect(d.lines[line].rows != nil)
      #expect(d.lines[line].repeating == nil)  // the box row's own line, never the repeat line
      if let k = row.repeatLine { #expect(d.lines[k].repeating != nil) }
    }
  }

  @Test(arguments: Template.Kind.allCases)
  func notesLeadAndTrail(kind: Template.Kind) throws {
    let d = Self.derived(kind)
    let guide = try #require(d.guide)
    #expect(!guide.lead.isEmpty && !guide.tail.isEmpty)
    for i in guide.lead + guide.tail { #expect(d.lines[i].rows == nil) }
  }

  @Test func flatRowsAlternateAndRoundsAreAllRS() throws {
    let scarf = try #require(Self.derived(.scarf).guide)
    #expect(scarf.row(1)?.side == .rs && scarf.row(2)?.side == .ws && scarf.row(3)?.side == .rs)
    let cowl = try #require(Self.derived(.cowl).guide)
    #expect(cowl.rows.allSatisfy { $0.side == .rs })
  }

  @Test func repeatedRowsCountTheirPass() throws {
    let d = Self.derived(.scarf)
    let guide = try #require(d.guide)
    let plan = try ScarfSpec.standard.plan(body: StitchChart.seed, materials: worsted)
    let b = plan.borderRows
    // The seed chart is two rows. Rows b+1, b+2 are pass 1; b+3, b+4 pass 2, from the repeat line.
    let first = try #require(guide.row(b + 1)), again = try #require(guide.row(b + 3))
    #expect(first.pass == 1 && first.repeatLine == nil && first.chartRow == 0)
    #expect(again.pass == 2 && again.repeatLine != nil && again.chartRow == 0)
    #expect(again.line == first.line)
    #expect(first.passes == plan.repeatsUp && again.passes == plan.repeatsUp)
    let lastBody = try #require(guide.row(b + plan.bodyRows))
    #expect(lastBody.pass == plan.repeatsUp && lastBody.chartRow == 1)
    // Border rows are in no box.
    #expect(guide.row(1)?.pass == nil && guide.row(1)?.chartRow == nil)
  }

  @Test func theShawlGrowsRowByRow() throws {
    let guide = try #require(Self.derived(.shawl).guide)
    // Each RS row of the wedge adds a stitch at each end of both halves: 4 more every two rows.
    #expect(guide.row(3)!.stitches - guide.row(1)!.stitches == 4)
    #expect(guide.rows.last?.pass == guide.rows.last?.passes)
  }

  @Test func rowsOutsideThePieceAreNil() throws {
    let guide = try #require(Self.derived(.hat).guide)
    #expect(guide.row(0) == nil && guide.row(guide.count + 1) == nil)
    #expect(guide.row(guide.count)?.number == guide.count)
  }

  @Test func theLinesBeingRead() throws {
    let d = Self.derived(.scarf)
    let guide = try #require(d.guide)
    #expect(guide.lines(atRow: 1) == guide.lead + [guide.row(1)!.line!])  // cast on, then row 1
    #expect(guide.lines(atRow: 2) == [guide.row(2)!.line!])
    let later = try #require(guide.rows.first { $0.repeatLine != nil })
    #expect(guide.lines(atRow: later.number) == [later.line!, later.repeatLine!])
    #expect(guide.lines(atRow: guide.count + 1) == guide.tail)  // bind off
  }

  @Test func aFailingPlanHasNoGuide() {
    let d = Template.standard(.shawl).derive(chart: StitchChart.seed, materials: worsted)
    #expect(d.guide == nil)
  }

  // MARK: progress

  static let id = UUID(uuidString: "00000000-0000-4000-8000-000000000001")!
  static let then = Date(timeIntervalSince1970: 1_800_000_000)
  static let now = Date(timeIntervalSince1970: 1_800_000_600)

  @Test func progressStepsWithinThePiece() throws {
    let guide = try #require(Self.derived(.scarf).guide)
    let start = KnitProgress(designID: Self.id, updated: Self.then)
    #expect(start.stepped(by: 1, in: guide, at: Self.now).row == 2)
    #expect(start.stepped(by: -1, in: guide, at: Self.now) == start)  // nowhere to go: unchanged
    let end = start.stepped(by: 10_000, in: guide, at: Self.now)
    #expect(end.row == guide.count + 1 && end.isFinished(in: guide))
    #expect(end.updated == Self.now)
    #expect(!start.isFinished(in: guide))
  }

  @Test func progressClampsToAShorterDesign() throws {
    let guide = try #require(Self.derived(.scarf).guide)
    let far = KnitProgress(designID: Self.id, row: guide.count + 50)
    #expect(far.clamped(to: guide).row == guide.count + 1)
    #expect(KnitProgress(designID: Self.id, row: -3).clamped(to: guide).row == 1)
  }

  @Test func restartingGoesBackToRowOne() {
    let p = KnitProgress(designID: Self.id, row: 40, updated: Self.then).restarted(at: Self.now)
    #expect(p.row == 1 && p.updated == Self.now)
  }

  @Test func progressFilesRoundTrip() throws {
    let p = KnitProgress(designID: Self.id, row: 37, updated: Self.then)
    #expect(try KnitProgress(fileData: p.fileData()) == p)
  }

  @Test func aNewerProgressFileIsRefused() throws {
    let json = """
      { "version": 2, "designID": "\(Self.id.uuidString)", "row": 3, "updated": "2027-01-15T08:00:00Z" }
      """
    #expect(throws: DesignError.unsupportedVersion(2)) { try KnitProgress(fileData: Data(json.utf8)) }
  }

  @Test func junkIsUnreadable() {
    #expect(throws: DesignError.unreadable) { try KnitProgress(fileData: Data("{}".utf8)) }
  }

  @Test func aRowNoLineCoversStillCounts() {
    // Lines for rows 1 and 3 only: row 2 has no words, but row 3 must not become row 2.
    let lines = [PatternLine("one", rows: 1...1), PatternLine("three", rows: 3...3)]
    let k = ColorStitch(.knit)
    let fabric = Fabric(rows: [[k], [k, k], [k, k, k]], gauge: testGauge)
    let guide = KnitGuide(lines: lines, fabric: fabric, construction: .flat)
    #expect(guide.rows.map(\.number) == [1, 2, 3])
    #expect(guide.rows.map(\.line) == [0, nil, 1])
    #expect(guide.rows.map(\.stitches) == [1, 2, 3])
    #expect(guide.lines(atRow: 2).isEmpty)
  }
}
