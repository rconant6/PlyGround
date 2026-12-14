// Step P5's tests.
import Foundation
import Testing

@testable import PlyCore

@Suite("Chart") struct ChartTests {
  // MARK: making charts

  @Test func initFillsAndSizes() throws {
    let c = try Chart(width: 3, height: 2, fill: .purl)
    #expect(c.width == 3 && c.height == 2)
    #expect(c.cells.count == 6)
    #expect(c.cells.allSatisfy { $0 == .purl })
  }

  static let badSizes: [(Int, Int)] = [(0, 2), (65, 2), (2, 0), (2, 65), (-1, 2)]

  @Test(arguments: badSizes)
  func initRejectsSizes(_ w: Int, _ h: Int) {
    #expect(throws: DesignError.invalidSize) { try Chart(width: w, height: h) }
  }

  @Test func initFromCellsChecksTheCount() throws {
    _ = try Chart(width: 2, height: 2, cells: [.knit, .purl, .purl, .knit])
    #expect(throws: DesignError.invalidSize) { try Chart(width: 2, height: 2, cells: [.knit]) }
  }

  @Test func initFromRowsIsBottomFirstLeftToRight() throws {
    let c = try Chart(rows: [[.knit, .purl], [.purl, .knit]])
    #expect(c == Chart.seed)
    #expect(c[1, 0] == .purl)
    #expect(c[0, 1] == .purl)
  }

  @Test func initFromRowsRejectsRaggedOrEmpty() {
    #expect(throws: DesignError.invalidSize) { try Chart(rows: [[.knit, .purl], [.knit]]) }
    #expect(throws: DesignError.invalidSize) { try Chart(rows: []) }
    #expect(throws: DesignError.invalidSize) { try Chart(rows: [[]]) }
  }

  @Test func seedIsTwoByTwoSeedStitch() {
    let s = Chart.seed
    #expect(s.width == 2 && s.height == 2)
    #expect(Array(s.row(0)) == [.knit, .purl])
    #expect(Array(s.row(1)) == [.purl, .knit])
  }

  // MARK: reading and writing cells

  @Test func setThenRead() throws {
    var c = Chart.seed
    try c.set(col: 1, row: 0, to: .yo)
    #expect(c[1, 0] == .yo)
    #expect(Array(c.row(0)) == [.knit, .yo])
    #expect(Array(c.row(1)) == [.purl, .knit])  // untouched
  }

  static let outside: [(Int, Int)] = [(2, 0), (0, 2), (-1, 0), (0, -1)]

  @Test(arguments: outside)
  func setOutsideIsOutOfRange(_ col: Int, _ row: Int) {
    var c = Chart.seed
    #expect(throws: DesignError.outOfRange) { try c.set(col: col, row: row, to: .knit) }
    #expect(c == Chart.seed)
  }

  @Test func consumedAndProduced() throws {
    let c = try Chart(rows: [
      [.yo, .k2tog, .knit], [.yo, .knit, .knit], [.noStitch, .knit, .knit],
    ])
    #expect(c.consumed(inRow: 0) == 3 && c.produced(inRow: 0) == 3)
    #expect(c.consumed(inRow: 1) == 2 && c.produced(inRow: 1) == 3)
    #expect(c.consumed(inRow: 2) == 2 && c.produced(inRow: 2) == 2)
  }

  // MARK: issues

  @Test func seedHasNoIssues() {
    #expect(Chart.seed.issues(for: .flat).isEmpty)
  }

  @Test func anExtraYoIsUnbalancedPlusOne() throws {
    let c = try Chart(rows: [[.yo, .knit, .knit], [.knit, .knit, .knit]])
    // Row 1 sits on an unbalanced row, so it isn't also reported as a mismatch.
    #expect(c.issues(for: .flat) == [ChartIssue(row: 0, kind: .unbalanced, delta: 1)])
  }

  @Test func aLoneDecreaseIsUnbalancedMinusOne() throws {
    let c = try Chart(rows: [[.k2tog, .knit, .knit], [.knit, .knit, .knit]])
    #expect(c.issues(for: .flat) == [ChartIssue(row: 0, kind: .unbalanced, delta: -1)])
  }

  @Test func balancedRowsOfDifferentCountsMismatch() throws {
    // Row 0 uses 3 and makes 3; row 1 uses 2 and makes 2. Row 0 also follows row 1 (the repeat stacks).
    let c = try Chart(rows: [[.knit, .knit, .knit], [.noStitch, .knit, .knit]])
    #expect(
      c.issues(for: .flat) == [
        ChartIssue(row: 0, kind: .mismatch, delta: 1),
        ChartIssue(row: 1, kind: .mismatch, delta: -1),
      ]
    )
  }

  @Test func oddHeightIsFlagged() throws {
    let c = try Chart(width: 2, height: 3)
    #expect(c.issues(for: .flat) == [ChartIssue(row: 0, kind: .oddHeight, delta: 0)])
  }

  @Test func issuesFollowTheCells() throws {
    var c = Chart.seed
    try c.set(col: 0, row: 0, to: .yo)
    #expect(c.issues(for: .flat) == [ChartIssue(row: 0, kind: .unbalanced, delta: 1)])
    try c.set(col: 1, row: 0, to: .k2tog)
    #expect(c.issues(for: .flat).isEmpty)
  }

  // MARK: resizing

  @Test func growingKeepsTheBottomLeft() throws {
    var c = Chart.seed
    try c.resize(width: 3, height: 3)
    #expect(c.width == 3 && c.height == 3)
    #expect(c[1, 0] == .purl && c[0, 1] == .purl)
    #expect(c[0, 0] == .knit && c[1, 1] == .knit)
    #expect(c[2, 0] == .knit && c[2, 2] == .knit)  // new cells take the fill
  }

  @Test func shrinkingKeepsTheBottomLeft() throws {
    var c = try Chart(width: 3, height: 3)
    try c.set(col: 0, row: 0, to: .yo)
    try c.resize(width: 1, height: 1)
    #expect(c.cells == [.yo])
  }

  @Test func aBadResizeChangesNothing() {
    var c = Chart.seed
    #expect(throws: DesignError.invalidSize) { try c.resize(width: 0, height: 2) }
    #expect(c == Chart.seed)
  }

  // MARK: files

  @Test func codableRoundTrip() throws {
    var c = try Chart(width: 4, height: 2)
    try c.set(col: 3, row: 1, to: .ssk)
    let back = try JSONDecoder().decode(Chart.self, from: JSONEncoder().encode(c))
    #expect(back == c)
  }

  @Test func validateCatchesADecodedChartWithTheWrongCount() throws {
    let json = #"{"width":2,"height":2,"cells":["knit"]}"#
    let c = try JSONDecoder().decode(Chart.self, from: Data(json.utf8))
    #expect(throws: DesignError.invalidSize) { try c.validate() }
    try Chart.seed.validate()
  }
}
