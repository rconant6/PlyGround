// Step P5's tests, and M4's C1: the chart made generic over its cell.
import Foundation
import Testing

@testable import PlyCore

@Suite("Chart") struct ChartTests {
  // MARK: making charts

  @Test func initFillsAndSizes() throws {
    let c = try StitchChart(width: 3, height: 2, fill: .purl)
    #expect(c.width == 3 && c.height == 2)
    #expect(c.cells.count == 6)
    #expect(c.cells.allSatisfy { $0 == .purl })
  }

  static let badSizes: [(Int, Int)] = [(0, 2), (65, 2), (2, 0), (2, 65), (-1, 2)]

  @Test(arguments: badSizes)
  func initRejectsSizes(_ w: Int, _ h: Int) {
    #expect(throws: DesignError.invalidSize) { try StitchChart(width: w, height: h) }
  }

  @Test func initFromCellsChecksTheCount() throws {
    _ = try StitchChart(width: 2, height: 2, cells: [.knit, .purl, .purl, .knit])
    #expect(throws: DesignError.invalidSize) {
      try StitchChart(width: 2, height: 2, cells: [.knit])
    }
  }

  @Test func initFromRowsIsBottomFirstLeftToRight() throws {
    let c = try StitchChart(rows: [[.knit, .purl], [.purl, .knit]])
    #expect(c == StitchChart.seed)
    #expect(c[1, 0] == .purl)
    #expect(c[0, 1] == .purl)
  }

  @Test func initFromRowsRejectsRaggedOrEmpty() {
    #expect(throws: DesignError.invalidSize) { try StitchChart(rows: [[.knit, .purl], [.knit]]) }
    #expect(throws: DesignError.invalidSize) { try StitchChart(rows: []) }
    #expect(throws: DesignError.invalidSize) { try StitchChart(rows: [[]]) }
  }

  @Test func seedIsTwoByTwoSeedStitch() {
    let s = StitchChart.seed
    #expect(s.width == 2 && s.height == 2)
    #expect(Array(s.row(0)) == [.knit, .purl])
    #expect(Array(s.row(1)) == [.purl, .knit])
  }

  // MARK: reading and writing cells

  @Test func setThenRead() throws {
    var c = StitchChart.seed
    try c.set(col: 1, row: 0, to: .yo)
    #expect(c[1, 0] == .yo)
    #expect(Array(c.row(0)) == [.knit, .yo])
    #expect(Array(c.row(1)) == [.purl, .knit])  // untouched
  }

  static let outside: [(Int, Int)] = [(2, 0), (0, 2), (-1, 0), (0, -1)]

  @Test(arguments: outside)
  func setOutsideIsOutOfRange(_ col: Int, _ row: Int) {
    var c = StitchChart.seed
    #expect(throws: DesignError.outOfRange) { try c.set(col: col, row: row, to: .knit) }
    #expect(c == StitchChart.seed)
  }

  @Test func consumedAndProduced() throws {
    let c = try StitchChart(rows: [
      [.yo, .k2tog, .knit], [.yo, .knit, .knit], [.noStitch, .knit, .knit],
    ])
    #expect(c.consumed(inRow: 0) == 3 && c.produced(inRow: 0) == 3)
    #expect(c.consumed(inRow: 1) == 2 && c.produced(inRow: 1) == 3)
    #expect(c.consumed(inRow: 2) == 2 && c.produced(inRow: 2) == 2)
  }

  // MARK: issues

  @Test func seedHasNoIssues() {
    #expect(StitchChart.seed.issues(for: .flat).isEmpty)
  }

  @Test func anExtraYoIsUnbalancedPlusOne() throws {
    let c = try StitchChart(rows: [[.yo, .knit, .knit], [.knit, .knit, .knit]])
    // Row 1 sits on an unbalanced row, so it isn't also reported as a mismatch.
    #expect(c.issues(for: .flat) == [ChartIssue(row: 0, kind: .unbalanced, delta: 1)])
  }

  @Test func aLoneDecreaseIsUnbalancedMinusOne() throws {
    let c = try StitchChart(rows: [[.k2tog, .knit, .knit], [.knit, .knit, .knit]])
    #expect(c.issues(for: .flat) == [ChartIssue(row: 0, kind: .unbalanced, delta: -1)])
  }

  @Test func balancedRowsOfDifferentCountsMismatch() throws {
    // Row 0 uses 3 and makes 3; row 1 uses 2 and makes 2. Row 0 also follows row 1 (the repeat stacks).
    let c = try StitchChart(rows: [[.knit, .knit, .knit], [.noStitch, .knit, .knit]])
    #expect(
      c.issues(for: .flat) == [
        ChartIssue(row: 0, kind: .mismatch, delta: 1),
        ChartIssue(row: 1, kind: .mismatch, delta: -1),
      ]
    )
  }

  @Test func oddHeightIsFlagged() throws {
    let c = try StitchChart(width: 2, height: 3)
    #expect(c.issues(for: .flat) == [ChartIssue(row: 0, kind: .oddHeight, delta: 0)])
  }

  @Test func issuesFollowTheCells() throws {
    var c = StitchChart.seed
    try c.set(col: 0, row: 0, to: .yo)
    #expect(c.issues(for: .flat) == [ChartIssue(row: 0, kind: .unbalanced, delta: 1)])
    try c.set(col: 1, row: 0, to: .k2tog)
    #expect(c.issues(for: .flat).isEmpty)
  }

  // MARK: resizing

  @Test func growingKeepsTheBottomLeft() throws {
    var c = StitchChart.seed
    try c.resize(width: 3, height: 3)
    #expect(c.width == 3 && c.height == 3)
    #expect(c[1, 0] == .purl && c[0, 1] == .purl)
    #expect(c[0, 0] == .knit && c[1, 1] == .knit)
    #expect(c[2, 0] == .knit && c[2, 2] == .knit)  // new cells take the fill
  }

  @Test func shrinkingKeepsTheBottomLeft() throws {
    var c = try StitchChart(width: 3, height: 3)
    try c.set(col: 0, row: 0, to: .yo)
    try c.resize(width: 1, height: 1)
    #expect(c.cells == [.yo])
  }

  @Test func aBadResizeChangesNothing() {
    var c = StitchChart.seed
    #expect(throws: DesignError.invalidSize) { try c.resize(width: 0, height: 2) }
    #expect(c == StitchChart.seed)
  }

  // MARK: files

  @Test func codableRoundTrip() throws {
    var c = try StitchChart(width: 4, height: 2)
    try c.set(col: 3, row: 1, to: .ssk)
    let back = try JSONDecoder().decode(StitchChart.self, from: JSONEncoder().encode(c))
    #expect(back == c)
  }

  @Test func validateCatchesADecodedChartWithTheWrongCount() throws {
    let json = #"{"width":2,"height":2,"cells":["knit"]}"#
    let c = try JSONDecoder().decode(StitchChart.self, from: Data(json.utf8))
    #expect(throws: DesignError.invalidSize) { try c.validate() }
    try StitchChart.seed.validate()
  }

  #if M4_C1
    // MARK: the generic chart (M4, C1)

    @Test func aColoredChartFillsWithKnitInA() throws {
      let c = try Chart<ColorStitch>(width: 3, height: 2)
      #expect(c.cells.count == 6)
      #expect(c.cells.allSatisfy { $0 == ColorStitch(.knit, color: 0) })
    }

    @Test func seedIsTheSameStitchesInEitherCell() {
      let colored = Chart<ColorStitch>.seed
      #expect(colored.cells.map(\.stitch) == Chart<Stitch>.seed.cells)
      #expect(colored.cells.allSatisfy { $0.color == 0 })
    }

    @Test func aStitchChartComesInAllInA() throws {
      let lace = try Chart<Stitch>(rows: [[.yo, .k2tog, .knit], [.purl, .noStitch, .ssk]])
      let c = Chart<ColorStitch>(lace)
      #expect(c.width == 3 && c.height == 2)
      #expect(c.cells.map(\.stitch) == lace.cells)
      #expect(c.cells.allSatisfy { $0.color == 0 })
      #expect(Chart<ColorStitch>(Chart<Stitch>.seed) == .seed)
    }

    @Test func aStitchIsACellInA() {
      #expect(Stitch(.yo) == .yo)
      #expect(Stitch.purl.stitch == .purl)
      #expect(Stitch.purl.color == 0)
      #expect(Stitch.k2tog.colored == ColorStitch(.k2tog, color: 0))
      #expect(ColorStitch(.ssk) == ColorStitch(.ssk, color: 0))
      #expect(ColorStitch(.purl, color: 3).colored == ColorStitch(.purl, color: 3))
    }

    @Test func mapKeepsTheSize() throws {
      let c = try Chart<Stitch>(width: 3, height: 4)
      let recolored = c.map { ColorStitch($0, color: 2) }
      #expect(recolored.width == 3 && recolored.height == 4)
      #expect(recolored.cells.count == 12)
      #expect(recolored.colorsUsed == [2])
    }

    @Test func colorsUsedSkipsNoStitch() throws {
      // A no-stitch cell isn't worked, so its color isn't used.
      let c = try Chart<ColorStitch>(rows: [
        [
          ColorStitch(.knit), ColorStitch(.purl, color: 2), ColorStitch(.knit, color: 2),
          ColorStitch(.noStitch, color: 1),
        ]
      ])
      #expect(c.colorsUsed == [0, 2])
      #expect(Chart<Stitch>.seed.colorsUsed == [0])
    }

    @Test func aResizeKeepsColorsAndFillsWithA() throws {
      var c = try Chart<ColorStitch>(width: 2, height: 2, fill: ColorStitch(.knit, color: 1))
      try c.resize(width: 3, height: 3)
      #expect(c[0, 0].color == 1 && c[1, 1].color == 1)
      #expect(c[2, 0] == ColorStitch(.knit) && c[0, 2] == ColorStitch(.knit))
    }

    @Test func aColoredChartRoundTrips() throws {
      var c = try Chart<ColorStitch>(width: 2, height: 1)
      try c.set(col: 1, row: 0, to: ColorStitch(.purl, color: 1))
      let encoder = JSONEncoder()
      encoder.outputFormatting = .sortedKeys
      let data = try encoder.encode(c)
      #expect(try JSONDecoder().decode(Chart<ColorStitch>.self, from: data) == c)
      #expect(String(decoding: data, as: UTF8.self).contains(#"{"color":1,"stitch":"purl"}"#))
    }

    @Test func limitsAreTheSameForEveryCell() {
      #expect(Chart<Stitch>.sides == 1...64)
      #expect(Chart<ColorStitch>.sides == 1...64)
    }

    @Test(arguments: Template.Kind.allCases)
    func aColoredChartInADerivesLikeItsStitches(kind: Template.Kind) {
      // Every chart reader takes any cell: a chart all in A gives the same plan, pattern and fabric.
      let t = Template.standard(kind)
      #expect(
        t.derive(chart: Chart<ColorStitch>.seed, materials: worsted)
          == t.derive(chart: Chart<Stitch>.seed, materials: worsted)
      )
    }
  #endif
}
