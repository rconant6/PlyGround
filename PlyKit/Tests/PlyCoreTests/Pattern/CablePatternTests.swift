// Step S3's tests (M5): rows with cables, written one cable at a time.
#if M5_S3
import Testing

@testable import PlyCore

@Suite("Cable pattern") struct CablePatternTests {
  private let k = Stitch.knit
  private let p = Stitch.purl

  private func round(_ row: [Stitch]) throws -> String {
    PatternWriter.row(0, of: try StitchChart(rows: [row]), label: 3, edgeStitches: 0, construction: .round)
  }

  @Test func aCableIsWrittenOnce() throws {
    #expect(try round([p, p, .c4f, .c4f, .c4f, .c4f, p, p]) == "Rnd 3: *p2, C4F, p2; rep from * around.")
  }

  @Test func cablesSideBySideGroup() throws {
    #expect(try round(times(4, [.c2f])) == "Rnd 3: *[C2F] 2 times; rep from * around.")
  }

  @Test func theRSReversesUnitsNotCells() throws {
    // Right to left: the cable, then the purl, then the knit. Reversing cells would still read
    // "C2F" here, so the check is that it's written once and in the right place.
    #expect(try round([k, p, .c2f, .c2f]) == "Rnd 3: *C2F, p1, k1; rep from * around.")
  }

  @Test func aBrokenCableCellIsWrittenAsKnit() throws {
    // The stitch is still knit; the chart's issue tells the designer it's broken.
    #expect(try round([.c4f, .c4f, .c4f, k]) == "Rnd 3: *k4; rep from * around.")
  }

  @Test func flatRowsKeepTheirEdges() throws {
    let c = try StitchChart(rows: [[p, p, .c4f, .c4f, .c4f, .c4f, p, p], times(8, [k])])
    #expect(
      PatternWriter.row(0, of: c, label: 3, edgeStitches: 2)
        == "Row 3 (RS): k2, *p2, C4F, p2; rep from * to last 2 sts, k2."
    )
  }

  @Test func newStitchesOnTheWS() throws {
    let c = try StitchChart(rows: [[k, k], [.ktbl, .slip]])
    // WS reads left to right: k1tbl from the RS is p1tbl from the WS; the slip keeps its yarn in front.
    #expect(
      PatternWriter.row(1, of: c, label: 2, edgeStitches: 0)
        == "Row 2 (WS): *p1tbl, sl1 wyif; rep from * to end."
    )
  }

  @Test func aCableTakesItsFirstCellsColor() throws {
    let b = ColorStitch(.c2f, color: 1)
    let c = try Chart<ColorStitch>(rows: [[b, b, ColorStitch(.knit), ColorStitch(.knit)]])
    #expect(
      PatternWriter.row(0, of: c, label: 1, edgeStitches: 0, construction: .round)
        == "Rnd 1: *k2 A, C2F B; rep from * around."
    )
  }

  @Test func runsAreBuiltFromUnits() {
    let units = [
      StitchUnit(cols: 0..<1, stitch: k, color: 0, broken: false),
      StitchUnit(cols: 1..<2, stitch: k, color: 0, broken: false),
      StitchUnit(cols: 2..<6, stitch: .c4b, color: 0, broken: false),
      StitchUnit(cols: 6..<7, stitch: .noStitch, color: 0, broken: false),
      StitchUnit(cols: 7..<8, stitch: .c4b, color: 0, broken: true),
    ]
    #expect(PatternWriter.runs(of: units, on: .rs, colored: false).map(\.text) == ["k2", "C4B", "k1"])
  }
}
#endif
