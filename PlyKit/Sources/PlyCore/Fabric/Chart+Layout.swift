//
//  Chart+Layout.swift
//  PlyKit
//
//  Created by Randy Conant on 12/21/26.
//

extension Chart {
  /// The columns before the box, the box's, and the columns after: left to right, as the chart reads.
  /// The middle is labelled box, not repeat: `repeat` is a Swift keyword.
  public var regions: (left: Range<Int>, box: Range<Int>, right: Range<Int>) {
    (0..<box.cols.lowerBound, box.cols, box.cols.upperBound..<width)
  }
  /// Rows below the box, worked once before the repeat.
  public var setupRows: Int {
    box.rows.lowerBound
  }
  /// Rows above the box, worked once after the last repeat.
  public var finishingRows: Int {
    height - box.rows.upperBound
  }

  /// The stitches the cells of row r in `cols` take off the left needle.
  public func consumed(inRow r: Int, cols: Range<Int>) -> Int {
    var sum = 0
    for c in cols {
      sum += cells[r * width + c].stitch.consumes
    }
    return sum
  }
  /// The stitches the cells of row r in `cols` put on the right needle.
  public func produced(inRow r: Int, cols: Range<Int>) -> Int {
    var sum = 0
    for c in cols {
      sum += cells[r * width + c].stitch.produces
    }
    return sum
  }

  /// One repeat's stitches: what the box's columns take on its bottom row. The unit every template
  /// rounds the width to.
  public var repeatStitches: Int { consumed(inRow: box.rows.lowerBound, cols: box.cols) }
  /// The stitches row 0 takes with the box worked n times: a piece's cast-on, before any template edges.
  public func castOnCount(repeats n: Int) -> Int {
    consumed(inRow: 0, cols: regions.left) + n * consumed(inRow: 0, cols: box.cols)
      + consumed(inRow: 0, cols: regions.right)
  }
  /// The stitches row r makes with the box worked n times: a row's count after it is worked.
  public func producedCount(row r: Int, repeats n: Int) -> Int {
    produced(inRow: r, cols: regions.left) + n * produced(inRow: r, cols: box.cols)
      + produced(inRow: r, cols: regions.right)
  }

  /// Rows in a body that works the box rows `passes` times: set-up + passes · box rows + finishing.
  public func bodyRowCount(passes: Int) -> Int {
    setupRows + passes * box.rows.count + finishingRows
  }
  /// Which chart row body row i is, and in which pass of the box (0-based). Set-up rows are pass 0,
  /// finishing rows the last pass. Precondition: i is a row of the body.
  public func chartRow(forBodyRow i: Int, passes: Int) -> (row: Int, pass: Int) {
    precondition(0 <= i && i < bodyRowCount(passes: passes))

    let h = box.rows.count
    if i < setupRows { return (row: i, pass: 0) }

    let j = i - setupRows
    if j < passes * h { return (row: box.rows.lowerBound + j % h, pass: j / h) }

    return (row: box.rows.upperBound + (j - passes * h), pass: passes - 1)
  }
}
