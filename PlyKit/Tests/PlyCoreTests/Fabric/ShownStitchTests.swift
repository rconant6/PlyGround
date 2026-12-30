// What each stitch shows in the fabric, and rows built from it: one entry per stitch made, seen from the RS.
import Testing

@testable import PlyCore

@Suite("Shown stitches") struct ShownStitchTests {
  private let k = Stitch.knit
  private let p = Stitch.purl

  private func shown(_ s: Stitch, broken: Bool = false) -> [Stitch] {
    StitchUnit(cols: 0..<(broken ? 1 : s.span), stitch: s, color: 0, broken: broken).shown
  }

  #if M10_5_S3
  static let offered = StitchGroup.allCases.flatMap(\.stitches)
  #else
  // By name: the held middles and the wraps that join the groups are counted right only with M10_5_S3.
  static let offered = Stitch.simple + [
    .c2f, .c4b, .cable(Cable(over: 2, under: 1, cross: .front, purled: true)),
    .cable(Cable(over: 2, under: 2, cross: .back, purled: true)),
  ]
  #endif

  @Test(arguments: offered)
  func aUnitShowsAsManyStitchesAsItMakes(_ s: Stitch) {
    #expect(shown(s).count == s.span * s.produces)
  }

  @Test func mostStitchesShowThemselves() {
    for s in Stitch.simple where s != .kfb && s != .noStitch { #expect(shown(s) == [s], "\(s)") }
    #expect(shown(.noStitch).isEmpty)
  }

  @Test func kfbIsABumpThenAKnit() {
    // Worked right to left: the knit is made first, so it's on the right; the back loop's bump follows it
    // (to confirm).
    #expect(shown(.kfb) == [p, k])
  }

  @Test func aPurledCableShowsItsBackgroundWhereItEndsUp() {
    let left = Stitch.cable(Cable(over: 2, under: 1, cross: .front, purled: true))
    let right = Stitch.cable(Cable(over: 2, under: 1, cross: .back, purled: true))
    #if M10_5_S3
    func faces(_ s: Stitch) -> [Stitch] {
      StitchUnit(cols: 0..<s.span, stitch: s, color: 0, broken: false).faces
    }
    #expect(shown(left) == times(3, [left]) && shown(right) == times(3, [right]))
    #expect(faces(left) == [k, k, p])  // the pair moved left, the purl passed to its right
    #expect(faces(right) == [p, k, k])
    #else
    #expect(shown(left) == [left, left, p])  // the pair moved left, the purl passed to its right
    #expect(shown(right) == [p, right, right])
    #endif
  }

  @Test func aKnitCableIsItselfAllAlong() {
    #expect(shown(.c4f) == times(4, [.c4f]))
    #expect(shown(.c4b) == times(4, [.c4b]))
    let c = Stitch.cable(Cable(over: 3, under: 1, cross: .back))
    #expect(shown(c) == times(4, [c]))
  }

  @Test func aBrokenCellShowsOnce() {
    let lpc = Stitch.cable(Cable(over: 2, under: 1, cross: .front, purled: true))
    #if M10_5_S3
    #expect(shown(lpc, broken: true) == [k])
    #else
    #expect(shown(lpc, broken: true) == [lpc])
    #endif
  }

  // MARK: rows

  @Test func aRowHasTheStitchesItMakes() throws {
    // Edge k, box [kfb, k2tog] twice, edge no-stitch: 1 + 2 · (2 + 1) + 0 = 7 on the needle.
    let c = try StitchChart(
      width: 4, height: 1, cells: [k, .kfb, .k2tog, .noStitch], box: RepeatBox(cols: 1..<3, rows: 0..<1))
    let row = Fabric.chartRow(0, of: c, repeats: 2)
    #expect(stitches(row) == [k, p, k, .k2tog, p, k, .k2tog])
    #expect(row.count == c.producedCount(row: 0, repeats: 2))
  }

  @Test func aCableTakesItsFirstCellsColor() throws {
    // The written pattern already does: a cable is worked in one yarn.
    let c = try Chart<ColorStitch>(rows: [
      [ColorStitch(.c2f, color: 1), ColorStitch(.c2f, color: 2), ColorStitch(.kfb, color: 3)]
    ])
    #expect(Fabric.chartRow(0, of: c, repeats: 1).map(\.color) == [1, 1, 3, 3])
  }

  @Test func theKnitGuideCountsKfbAsTwo() throws {
    // The standard cowl over [kfb, k2tog], [k, k, k] can't be: the rows' cells differ. No-stitch fills the
    // gap: row 1 takes 3 and makes 3, row 2 knits 3. Every chart round leaves the cast-on count.
    let c = try StitchChart(rows: [[.kfb, .k2tog, .noStitch], [k, k, k]])
    let d = Template.standard(.cowl).derive(chart: Chart(c), materials: worsted)
    #expect(d.issues.isEmpty)
    let guide = try #require(d.guide)
    let castOn = try d.plan.get().castOn
    #expect(guide.rows.allSatisfy { $0.stitches == castOn })
  }
}
