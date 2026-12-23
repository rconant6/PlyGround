// Step R1's tests (M5): the repeat box on the chart, its layout, its checks, and file v4.
import Foundation
import Testing

@testable import PlyCore

@Suite("Repeat box") struct RepeatBoxTests {
  private let k = Stitch.knit
  private let p = Stitch.purl

  /// 6 wide, 4 high: a knit set-up row, two box rows (cols 1..<5), a knit finishing row.
  /// The box rows read "k, p p k k, p" left to right: the stage page's worked example.
  static func framed() throws -> StitchChart {
    let k = Stitch.knit, p = Stitch.purl
    let row: [Stitch] = [k, p, p, k, k, p]
    return try StitchChart(
      width: 6, height: 4,
      cells: times(6, [k]) + row + row + times(6, [k]),
      box: RepeatBox(cols: 1..<5, rows: 1..<3),
    )
  }

  /// The library's shawl wedge: one half of a top-down triangle (to confirm).
  /// Row 0 "yo k k yo" adds a stitch at each end; row 1 knits them; the box is the middle two.
  static func wedge() throws -> StitchChart {
    try StitchChart(
      width: 4, height: 2,
      cells: [.yo, .knit, .knit, .yo] + times(4, [.knit]),
      box: RepeatBox(cols: 1..<3, rows: 0..<2),
    )
  }

  // MARK: the box itself

  @Test func wholeIsEveryCell() {
    #expect(RepeatBox.whole(width: 6, height: 4) == RepeatBox(cols: 0..<6, rows: 0..<4))
  }

  @Test func fitsMeansInsideAndNotEmpty() {
    #expect(RepeatBox(cols: 1..<5, rows: 1..<3).fits(width: 6, height: 4))
    #expect(RepeatBox(cols: 0..<6, rows: 0..<4).fits(width: 6, height: 4))
    #expect(!RepeatBox(cols: 0..<7, rows: 0..<4).fits(width: 6, height: 4))
    #expect(!RepeatBox(cols: 0..<6, rows: 0..<5).fits(width: 6, height: 4))
    #expect(!RepeatBox(cols: 2..<2, rows: 0..<4).fits(width: 6, height: 4))
    #expect(!RepeatBox(cols: 0..<6, rows: 3..<3).fits(width: 6, height: 4))
  }

  @Test func everyOldWayOfMakingAChartGetsTheWholeBox() throws {
    #expect(try StitchChart(width: 3, height: 2).box == .whole(width: 3, height: 2))
    #expect(try StitchChart(width: 2, height: 1, cells: [k, p]).box == .whole(width: 2, height: 1))
    #expect(try StitchChart(rows: [[k, p, k]]).box == .whole(width: 3, height: 1))
    #expect(StitchChart.seed.box == .whole(width: 2, height: 2))
  }

  @Test func theBoxIsChecked() throws {
    #expect(throws: DesignError.invalidRepeat) {
      try StitchChart(width: 2, height: 2, cells: times(4, [k]), box: RepeatBox(cols: 0..<3, rows: 0..<2))
    }
    var c = try Self.framed()
    #expect(throws: DesignError.invalidRepeat) { try c.setBox(RepeatBox(cols: 1..<1, rows: 0..<4)) }
    #expect(c.box == RepeatBox(cols: 1..<5, rows: 1..<3))  // unchanged
    try c.setBox(RepeatBox(cols: 0..<6, rows: 0..<2))
    #expect(c.box == RepeatBox(cols: 0..<6, rows: 0..<2))
  }

  @Test func resizeClampsTheBox() throws {
    var c = try Self.framed()
    try c.resize(width: 4, height: 4)
    #expect(c.box == RepeatBox(cols: 1..<4, rows: 1..<3))
    try c.resize(width: 8, height: 6)  // growing keeps it where it was
    #expect(c.box == RepeatBox(cols: 1..<4, rows: 1..<3))
  }

  @Test func aBoxThatShrinksToNothingBecomesTheWholeChart() throws {
    var c = try Self.framed()
    try c.resize(width: 1, height: 4)  // cols 1..<5 clamped to 0..<1 is empty
    #expect(c.box == .whole(width: 1, height: 4))
  }

  @Test func mapKeepsTheBox() throws {
    #expect(Chart<ColorStitch>(try Self.framed()).box == RepeatBox(cols: 1..<5, rows: 1..<3))
  }

  // MARK: the file

  @Test func theBoxIsSavedAsTwoRanges() throws {
    let data = try JSONEncoder().encode(try Self.framed())
    let object = try JSONSerialization.jsonObject(with: data) as? [String: Any]
    let box = try #require(object?["box"] as? [String: Any])
    #expect(box["cols"] as? [Int] == [1, 5])  // Range<Int> encodes as [lower, upper]
    #expect(box["rows"] as? [Int] == [1, 3])
  }

  @Test func aChartWithoutABoxDecodesWithTheWholeBox() throws {
    let json = #"{ "cells" : [ "knit", "purl", "purl", "knit" ], "height" : 2, "width" : 2 }"#
    let c = try JSONDecoder().decode(StitchChart.self, from: Data(json.utf8))
    #expect(c == StitchChart.seed)
    #expect(c.box == .whole(width: 2, height: 2))
  }

  @Test func aSavedBoxComesBack() throws {
    let c = try Self.framed()
    #expect(try JSONDecoder().decode(StitchChart.self, from: JSONEncoder().encode(c)) == c)
  }

  @Test func theBoxArrivedInVersion4() {
    #expect(Design.fileVersion >= 4)  // later versions keep the box
  }

  @Test func aVersion3FileOpensWithTheWholeBox() throws {
    // A v3 file is a v4 file without "box": take today's file, drop the key, say version 3.
    var object = try JSONSerialization.jsonObject(with: Design().fileData()) as! [String: Any]
    var chart = object["chart"] as! [String: Any]
    chart["box"] = nil
    object["chart"] = chart
    object["version"] = 3
    let d = try Design(fileData: JSONSerialization.data(withJSONObject: object))
    #expect(d == Design(id: d.id))
    #expect(d.chart.box == .whole(width: 2, height: 2))
  }

  @Test func aDesignsBoxRoundTrips() throws {
    var d = Design()
    d.chart = Chart(try Self.framed())
    #expect(try Design(fileData: d.fileData()) == d)
  }

  @Test func aFileWithABoxOutsideTheChartIsRefused() throws {
    var object = try JSONSerialization.jsonObject(with: Design().fileData()) as! [String: Any]
    var chart = object["chart"] as! [String: Any]
    chart["box"] = ["cols": [0, 9], "rows": [0, 2]]
    object["chart"] = chart
    #expect(throws: DesignError.invalidRepeat) {
      try Design(fileData: JSONSerialization.data(withJSONObject: object))
    }
  }

  @Test func growthSavesByName() throws {
    #expect(Growth.fixed.rawValue == "fixed")
    #expect(Growth.growing.rawValue == "growing")
  }

  // MARK: layout

  @Test func regionsAndExtraRows() throws {
    let c = try Self.framed()
    #expect(c.regions.left == 0..<1)
    #expect(c.regions.box == 1..<5)
    #expect(c.regions.right == 5..<6)
    #expect(c.setupRows == 1)
    #expect(c.finishingRows == 1)
    let whole = StitchChart.seed
    #expect(whole.regions.left.isEmpty && whole.regions.right.isEmpty)
    #expect(whole.setupRows == 0 && whole.finishingRows == 0)
  }

  @Test func countsByRegion() throws {
    let w = try Self.wedge()
    #expect(w.consumed(inRow: 0, cols: 0..<1) == 0)  // the yo takes nothing
    #expect(w.produced(inRow: 0, cols: 0..<1) == 1)
    #expect(w.consumed(inRow: 0, cols: 0..<4) == w.consumed(inRow: 0))
    #expect(w.repeatStitches == 2)
    // The page's worked check: castOnCount(1) = 0 + 2 + 0; producedCount(row 0, 1) = 1 + 2 + 1.
    #expect(w.castOnCount(repeats: 1) == 2)
    #expect(w.castOnCount(repeats: 3) == 6)
    #expect(w.producedCount(row: 0, repeats: 1) == 4)
    #expect(w.producedCount(row: 0, repeats: 3) == 8)
    #expect(try Self.framed().castOnCount(repeats: 0) == 2)  // the two edge columns alone
  }

  @Test func bodyRowsToChartRows() throws {
    // The page's worked check: set-up 2, box rows 2..<6, finishing 1, 3 passes = 15 rows.
    let c = try StitchChart(width: 2, height: 7, cells: times(14, [k]), box: RepeatBox(cols: 0..<2, rows: 2..<6))
    #expect(c.bodyRowCount(passes: 3) == 15)
    #expect(c.chartRow(forBodyRow: 0, passes: 3) == (row: 0, pass: 0))
    #expect(c.chartRow(forBodyRow: 2, passes: 3) == (row: 2, pass: 0))
    #expect(c.chartRow(forBodyRow: 6, passes: 3) == (row: 2, pass: 1))
    #expect(c.chartRow(forBodyRow: 13, passes: 3) == (row: 5, pass: 2))
    #expect(c.chartRow(forBodyRow: 14, passes: 3) == (row: 6, pass: 2))
  }

  @Test func aPlainChartRepeatsEveryRow() {
    let s = StitchChart.seed
    #expect(s.bodyRowCount(passes: 5) == 10)
    #expect((0..<10).map { s.chartRow(forBodyRow: $0, passes: 5).row } == [0, 1, 0, 1, 0, 1, 0, 1, 0, 1])
  }

  // MARK: checks, fixed

  @Test func aFramedChartHasNoIssues() throws {
    #expect(try Self.framed().issues(for: .flat).isEmpty)
  }

  @Test func oddHeightCountsTheBoxRows() throws {
    // 4 rows, but the box has 3: those must alternate RS and WS evenly.
    var c = try Self.framed()
    try c.setBox(RepeatBox(cols: 1..<5, rows: 1..<4))
    #expect(c.issues(for: .flat) == [ChartIssue(row: 1, kind: .oddHeight, delta: 0)])
    // And the other way: 3 rows with a 2-row box is fine.
    let three = try StitchChart(width: 2, height: 3, cells: times(6, [k]), box: RepeatBox(cols: 0..<2, rows: 1..<3))
    #expect(three.issues(for: .flat).isEmpty)
  }

  @Test func theBoxMustBalance() throws {
    // A yo inside the box: the row grows by a different amount for each repeat.
    let c = try StitchChart(width: 4, height: 2, cells: [k, .yo, k, k] + times(4, [k]), box: RepeatBox(cols: 1..<3, rows: 0..<2))
    #expect(c.issues(for: .flat) == [ChartIssue(row: 0, kind: .unbalanced, delta: 1)])
    #expect(c.issues(for: .flat, growth: .growing) == [ChartIssue(row: 0, kind: .unbalanced, delta: 1)])
  }

  @Test func aFixedChartsEdgesMustBalance() throws {
    let w = try Self.wedge()
    #expect(w.issues(for: .flat) == [ChartIssue(row: 0, kind: .unbalanced, delta: 2)])
  }

  @Test func setupRowsMustMeetTheBox() throws {
    // The set-up row makes 4; the box's first row takes 3 (a no-stitch cell). The box rows meet each
    // other (row 2 makes 3, and row 1 sits on it at the wrap), so only the set-up row mismatches.
    let c = try StitchChart(
      width: 4, height: 3,
      cells: times(4, [k]) + [.noStitch, k, k, k] + [.noStitch, k, k, k],
      box: RepeatBox(cols: 0..<4, rows: 1..<3),
    )
    #expect(c.issues(for: .round) == [ChartIssue(row: 1, kind: .mismatch, delta: -1)])
  }

  @Test func theExistingMismatchOrderHolds() throws {
    // M1's case, unchanged: bottom to top, the wrap checked at row 0.
    let c = try StitchChart(rows: [[k, k, k], [.noStitch, k, k]])
    #expect(
      c.issues(for: .flat) == [
        ChartIssue(row: 0, kind: .mismatch, delta: 1),
        ChartIssue(row: 1, kind: .mismatch, delta: -1),
      ]
    )
  }

  @Test func growthDefaultsToFixed() throws {
    let w = try Self.wedge()
    #expect(w.issues(for: .flat) == w.issues(for: .flat, growth: .fixed))
  }

  // MARK: checks, growing

  @Test func theWedgeGrowsByWholeRepeats() throws {
    // Each pass the box rows add 4 − 2 = 2 stitches: one more repeat of 2.
    #expect(try Self.wedge().issues(for: .flat, growth: .growing).isEmpty)
  }

  @Test func growthThatIsntWholeRepeatsIsFlagged() throws {
    // A 3-stitch repeat, but the rows add 2.
    let c = try StitchChart(
      width: 5, height: 2,
      cells: [.yo, k, k, k, .yo] + times(5, [k]),
      box: RepeatBox(cols: 1..<4, rows: 0..<2),
    )
    #expect(c.issues(for: .flat, growth: .growing) == [ChartIssue(row: 0, kind: .growthNotWhole, delta: 2)])
  }

  @Test func aGrowingChartMustGrow() throws {
    let c = try StitchChart(width: 4, height: 2, cells: times(8, [k]), box: RepeatBox(cols: 1..<3, rows: 0..<2))
    #expect(c.issues(for: .flat, growth: .growing) == [ChartIssue(row: 0, kind: .growthNotWhole, delta: 0)])
  }

  @Test func cablesAcrossTheBoxEdgeAreBroken() throws {
    // A C4F over cols 0..<4 with the box starting at col 2: half of it in the edge, half in the box.
    let row: [Stitch] = times(4, [.c4f]) + [k, k]
    let c = try StitchChart(width: 6, height: 2, cells: row + times(6, [k]), box: RepeatBox(cols: 2..<6, rows: 0..<2))
    #expect(c.issues(for: .round) == [ChartIssue(row: 0, kind: .brokenCable(cols: [0, 1, 2, 3]), delta: 4)])
  }
}
