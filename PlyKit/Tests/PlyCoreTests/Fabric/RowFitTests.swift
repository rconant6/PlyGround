// Rows that sit on the row below at every number of repeats, not only at one.
import Testing

@testable import PlyCore

@Suite("Row fit") struct RowFitTests {
  private let k = Stitch.knit
  private let x = Stitch.noStitch

  @Test func aStitchMovedFromTheBoxToTheEdgeIsFlagged() throws {
    // Row 0 has 2 in the box and 1 in the edges; row 1 has 1 and 2. Both make 3 at one repeat.
    let c = try StitchChart(
      width: 4, height: 2,
      cells: [x, k, k, k] + [k, x, k, k],
      box: RepeatBox(cols: 1..<3, rows: 0..<2),
    )
    #expect(
      c.issues(for: .flat) == [
        ChartIssue(row: 0, kind: .mismatch, delta: 1),  // on row 1, at the start of each pass
        ChartIssue(row: 1, kind: .mismatch, delta: -1),
      ]
    )
  }

  @Test func aSetupRowIsCheckedTheSameWay() throws {
    let c = try StitchChart(
      width: 4, height: 3,
      cells: [x, k, k, k] + times(2, [k, x, k, k]),
      box: RepeatBox(cols: 1..<3, rows: 1..<3),
    )
    #expect(c.issues(for: .flat) == [ChartIssue(row: 1, kind: .mismatch, delta: -1)])
  }

  // MARK: the promise

  /// Works three passes of `c` with the box starting at `n` repeats, and returns the first body row that
  /// doesn't take what the row below it made; nil when they all do.
  private func firstBadRow(_ c: StitchChart, growth: Growth, repeats n: Int) -> Int? {
    let bottom = c.box.rows.lowerBound, top = c.box.rows.upperBound - 1
    let grown = c.produced(inRow: top) - c.consumed(inRow: bottom)
    let added = growth == .growing ? grown / c.repeatStitches : 0

    var made: Int? = nil
    for i in 0..<c.bodyRowCount(passes: 3) {
      let (r, pass) = c.chartRow(forBodyRow: i, passes: 3)
      let repeats = n + added * pass
      let edges = c.consumed(inRow: r) - c.consumed(inRow: r, cols: c.box.cols)
      let taken = edges + repeats * c.consumed(inRow: r, cols: c.box.cols)
      if let made, made != taken { return i }
      made = c.producedCount(row: r, repeats: repeats)
    }
    return nil
  }

  private func isSound(_ c: StitchChart, _ growth: Growth) -> Bool {
    c.repeatStitches > 0 && c.issues(for: .round, growth: growth).isEmpty
  }

  @Test(arguments: [1, 2, 7])
  func everyLibraryChartFits(repeats: Int) {
    for e in StitchLibrary.entries {
      #expect(isSound(e.chart, e.growth), "\(e.name)")
      #expect(firstBadRow(e.chart, growth: e.growth, repeats: repeats) == nil, "\(e.name)")
    }
  }

  @Test(arguments: [Growth.fixed, .growing], [1, 2, 7])
  func everyChartWithoutAnIssueFits(growth: Growth, repeats: Int) throws {
    // A small fixed-seed generator, so a failure is the same every run.
    var state: UInt64 = 42
    func random(_ range: Range<Int>) -> Int {
      state = state &* 6_364_136_223_846_793_005 &+ 1_442_695_040_888_963_407
      return range.lowerBound + Int(state >> 33) % range.count
    }
    let kinds: [Stitch] = [.knit, .knit, .knit, .noStitch, .yo, .k2tog]
    var sound = 0
    for _ in 0..<30_000 {
      let w = random(2..<5), h = random(1..<4)
      let left = random(0..<w), bottom = random(0..<h)
      let box = RepeatBox(
        cols: left..<random((left + 1)..<(w + 1)), rows: bottom..<random((bottom + 1)..<(h + 1)),
      )
      let c = try StitchChart(
        width: w, height: h, cells: (0..<(w * h)).map { _ in kinds[random(0..<kinds.count)] }, box: box,
      )
      guard isSound(c, growth) else { continue }
      sound += 1
      #expect(firstBadRow(c, growth: growth, repeats: repeats) == nil, "\(c)")
    }
    #expect(sound > 200)  // enough of them pass the checks for this to mean something
  }
}
