// Step S2's tests (M5): a row read as the stitches the knitter works, cables as runs of cells.
import Testing

@testable import PlyCore

@Suite("Stitch units") struct StitchUnitTests {
  private let k = Stitch.knit
  private let p = Stitch.purl

  private func one(_ col: Int, _ s: Stitch, color: Int = 0, broken: Bool = false) -> StitchUnit {
    StitchUnit(cols: col..<col + 1, stitch: s, color: color, broken: broken)
  }

  // MARK: grouping

  @Test func plainCellsAreOneUnitEach() throws {
    let c = try StitchChart(rows: [[k, p, .yo, .k2tog]])
    #expect(c.units(inRow: 0) == [one(0, k), one(1, p), one(2, .yo), one(3, .k2tog)])
  }

  @Test func fourC4FCellsAreOneCable() throws {
    let c = try StitchChart(rows: [[p, .c4f, .c4f, .c4f, .c4f, p]])
    #expect(
      c.units(inRow: 0) == [
        one(0, p), StitchUnit(cols: 1..<5, stitch: .c4f, color: 0, broken: false), one(5, p),
      ]
    )
  }

  @Test func aRunOfEightIsTwoCables() throws {
    let c = try StitchChart(rows: [times(8, [.c4b])])
    #expect(c.units(inRow: 0).map(\.cols) == [0..<4, 4..<8])
    #expect(c.units(inRow: 0).allSatisfy { !$0.broken })
  }

  @Test func leftoversAtTheRightEndAreBroken() throws {
    // 6 cells of C4F: one whole cable from the left end, then 2 cells too few for another.
    let c = try StitchChart(rows: [times(6, [.c4f])])
    #expect(
      c.units(inRow: 0) == [
        StitchUnit(cols: 0..<4, stitch: .c4f, color: 0, broken: false),
        one(4, .c4f, broken: true), one(5, .c4f, broken: true),
      ]
    )
  }

  @Test func differentCablesSideBySideStaySeparate() throws {
    let c = try StitchChart(rows: [[.c2f, .c2f, .c2b, .c2b]])
    #expect(c.units(inRow: 0).map(\.stitch) == [.c2f, .c2b])
    #expect(c.units(inRow: 0).map(\.cols) == [0..<2, 2..<4])
  }

  @Test func aColumnRangeCutsACableInTwo() throws {
    // A cable can't be half inside a repeat: both halves come out broken.
    let c = try StitchChart(rows: [times(4, [.c4f])])
    #expect(c.units(inRow: 0, cols: 0..<2) == [one(0, .c4f, broken: true), one(1, .c4f, broken: true)])
    #expect(c.units(inRow: 0, cols: 2..<4).allSatisfy { $0.broken })
  }

  @Test func aUnitTakesItsFirstCellsColor() throws {
    let cells = [ColorStitch(.c2f, color: 1), ColorStitch(.c2f, color: 2), ColorStitch(.knit, color: 3)]
    let c = try Chart<ColorStitch>(rows: [cells])
    #expect(c.units(inRow: 0).map(\.color) == [1, 3])
  }

  // MARK: placing

  @Test func placingACableWritesItsSpanInItsFirstCellsColor() throws {
    var c = try Chart<ColorStitch>(rows: [(0..<6).map { ColorStitch(.knit, color: $0 % 2) }])
    try c.place(.c4f, col: 1, row: 0)
    #expect(c.row(0).map(\.stitch) == [k, .c4f, .c4f, .c4f, .c4f, k])
    #expect(c.row(0).map(\.color) == [0, 1, 1, 1, 1, 1])  // one yarn; the rest untouched
  }

  @Test func aCableThatDoesntFitThrows() throws {
    var c = try StitchChart(width: 6, height: 2)
    #expect(throws: DesignError.outOfRange) { try c.place(.c4f, col: 3, row: 0) }  // 3 + 4 > 6
    #expect(throws: DesignError.outOfRange) { try c.place(.knit, col: -1, row: 0) }
    #expect(throws: DesignError.outOfRange) { try c.place(.knit, col: 0, row: 2) }
    #expect(c == (try StitchChart(width: 6, height: 2)))  // nothing changed
    try c.place(.c4f, col: 2, row: 0)  // exactly fits
    #expect(c[5, 0] == .c4f)
  }

  @Test func paintingOverPartOfACableClearsTheWholeCable() throws {
    var c = try StitchChart(rows: [times(4, [.c4f]) + [k, k]])
    try c.place(.purl, col: 2, row: 0)
    #expect(Array(c.row(0)) == [k, k, p, k, k, k])
  }

  @Test func aCableOverAnotherReplacesIt() throws {
    var c = try StitchChart(rows: [times(4, [.c4f]) + times(4, [k])])
    try c.place(.c4b, col: 2, row: 0)
    #expect(Array(c.row(0)) == [k, k, .c4b, .c4b, .c4b, .c4b, k, k])
  }

  @Test func brokenCellsAreNotCleared() throws {
    // Only a whole cable is cleared; a broken leftover is just one cell.
    var c = try StitchChart(rows: [times(5, [.c4f])])
    try c.place(.purl, col: 4, row: 0)
    #expect(Array(c.row(0)) == times(4, [.c4f]) + [p])
  }

  @Test func placingTouchesOnlyItsRow() throws {
    var c = try StitchChart(rows: [times(4, [.c4f]), times(4, [.c4f])])
    try c.place(.knit, col: 0, row: 1)
    #expect(Array(c.row(0)) == times(4, [.c4f]))
    #expect(Array(c.row(1)) == times(4, [k]))
  }

  // MARK: issues

  @Test func aBrokenRunIsFlagged() throws {
    let c = try StitchChart(rows: [[.c4f, .c4f, .c4f, k], [k, k, k, k]])
    #expect(c.issues(for: .round) == [ChartIssue(row: 0, kind: .brokenCable(cols: [0, 1, 2]), delta: 3)])
  }

  @Test func wholeCablesBalanceCellByCell() throws {
    // The library's cable rib (to confirm): no issues flat or in the round.
    let c = try StitchChart(rows: [
      [p, p, k, k, k, k, p, p],
      [p, p, k, k, k, k, p, p],
      [p, p, .c4f, .c4f, .c4f, .c4f, p, p],
      [p, p, k, k, k, k, p, p],
    ])
    #expect(c.issues(for: .round).isEmpty)
    #expect(c.issues(for: .flat).isEmpty)  // the cable row is row 2: an RS row
  }

  @Test func aCableOnAFlatWSRowIsFine() throws {
    let c = try StitchChart(rows: [[k, k, k, k], times(4, [.c2b])])
    #expect(c.issues(for: .flat).isEmpty)
    #expect(c.issues(for: .round).isEmpty)
  }

  @Test func brokenComesBeforeFloats() throws {
    // Order: odd height, unbalanced, mismatch, cables, floats.
    let a = ColorStitch(.c2f), b = ColorStitch(.knit, color: 1), kA = ColorStitch(.knit)
    let row = [a] + Array(repeating: kA, count: 6) + [b]  // B once in 8: carried behind 7
    let c = try Chart<ColorStitch>(rows: [row, row])
    let kinds = c.issues(for: .round).map(\.kind)
    guard let first = kinds.first, case .brokenCable = first else {
      Issue.record("expected the broken cable first, got \(kinds)")
      return
    }
    #expect(kinds.contains { if case .longFloat = $0 { true } else { false } })
  }

  // MARK: one yarn to a stitch

  @Test func paintingPartOfACableColorsItAll() throws {
    var c = Chart(try StitchChart(width: 6, height: 1))
    try c.place(.c4f, col: 1, row: 0)
    try c.paint(2, col: 3, row: 0)
    #expect(c.row(0).map(\.color) == [0, 2, 2, 2, 2, 0])
    try c.paint(1, col: 0, row: 0)  // a plain stitch is its own cell
    #expect(c.row(0).map(\.color) == [1, 2, 2, 2, 2, 0])
    #expect(throws: DesignError.outOfRange) { try c.paint(1, col: 6, row: 0) }
  }
}
