// Chart: the stitch grid and its row checks. Step P5.

/// A stitch-pattern repeat.
/// Codable as { "cells", "height", "width" }; decoding doesn't validate.
public struct Chart<Cell: ChartCell>: Hashable, Codable, Sendable {
  public private(set) var width: Int
  public private(set) var height: Int
  public private(set) var cells: [Cell]  // cells[row * width + col]; row 0 bottom, col 0 left

  public static var sides: ClosedRange<Int> { 1...64 }
  public static var seed: Chart<Cell> {
    try! Chart(rows: [[Cell(.knit), Cell(.purl)], [Cell(.purl), Cell(.knit)]])
  }

  public init(width: Int, height: Int, fill: Cell = Cell(.knit)) throws(DesignError) {
    self.width = width
    self.height = height
    // Array(repeating:count:) traps on a negative count, so only fill a valid size;
    // otherwise leave it empty and let validate() throw.
    let valid = Self.sides.contains(width) && Self.sides.contains(height)
    self.cells = valid ? Array(repeating: fill, count: width * height) : []
    try validate()
  }

  public init(width: Int, height: Int, cells: [Cell]) throws(DesignError) {
    self.width = width
    self.height = height
    self.cells = cells
    try validate()
  }

  /// Bottom row first, each row left → right.
  public init(rows: [[Cell]]) throws(DesignError) {
    guard let first = rows.first, !first.isEmpty,
      rows.allSatisfy({ $0.count == first.count })
    else { throw .invalidSize }
    try self.init(width: first.count, height: rows.count, cells: rows.flatMap { $0 })
  }

  /// no check: for map, whose size is already this chart's.
  fileprivate init(unchecked width: Int, height: Int, cells: [Cell]) {
    self.width = width
    self.height = height
    self.cells = cells
  }

  /// Precondition: inside the grid.
  public subscript(col: Int, row: Int) -> Cell {
    precondition((0..<width).contains(col) && (0..<height).contains(row), "cell outside the chart")
    return cells[row * width + col]
  }

  public func row(_ r: Int) -> ArraySlice<Cell> {
    cells[r * width..<(r + 1) * width]
  }

  public mutating func set(col: Int, row: Int, to stitch: Cell) throws(DesignError) {
    guard (0..<width).contains(col), (0..<height).contains(row) else { throw .outOfRange }
    cells[row * width + col] = stitch
  }

  /// Keeps the bottom-left overlap; new cells take `fill`. A bad size changes nothing.
  public mutating func resize(width: Int, height: Int, fill: Cell = Cell(.knit)) throws(DesignError)
  {
    var next = try Chart(width: width, height: height, fill: fill)
    // Each grid indexes with its own width.
    for row in 0..<min(height, self.height) {
      for col in 0..<min(width, self.width) {
        next.cells[row * width + col] = cells[row * self.width + col]
      }
    }
    self = next
  }

  /// The same grid with every cell transformed: Chart<Stitch> -> Chart<ColorStitch>, or recoloring
  public func map<T: ChartCell>(_ transform: (Cell) -> T) -> Chart<T> {
    Chart<T>(unchecked: width, height: height, cells: cells.map(transform))
  }
  /// The colors the chart's stitches use, ascending. No-sttich cells aren't worked, so they dont' count.
  public var colorsUsed: [Int] {
    Set(cells.lazy.filter { $0.stitch != .noStitch }.map(\.color)).sorted()
  }

  public func consumed(inRow r: Int) -> Int {
    row(r).reduce(0) { $0 + $1.stitch.consumes }
  }

  public func produced(inRow r: Int) -> Int {
    row(r).reduce(0) { $0 + $1.stitch.produces }
  }

  /// Odd height (flat only: in the round every row is RS, so an odd chart is fine),
  /// then unbalanced rows, then mismatches, each bottom to top.
  public func issues(for construction: Construction) -> [ChartIssue] {
    var found: [ChartIssue] = []
    if construction == .flat {
      if !height.isMultiple(of: 2) {
        found.append(ChartIssue(row: 0, kind: .oddHeight, delta: 0))
      }
    }

    let used = (0..<height).map { consumed(inRow: $0) }
    let made = (0..<height).map { produced(inRow: $0) }

    for r in 0..<height where made[r] != used[r] {
      found.append(ChartIssue(row: r, kind: .unbalanced, delta: made[r] - used[r]))
    }

    // The repeat stacks, so row 0 sits on the top row.
    // Skip rows next to an unbalanced one so one mistake isn't reported twice.
    for r in 0..<height {
      let below = r == 0 ? height - 1 : r - 1
      guard made[r] == used[r], made[below] == used[below] else { continue }
      if used[r] != made[below] {
        found.append(ChartIssue(row: r, kind: .mismatch, delta: used[r] - made[below]))
      }
    }

    for r in 0..<height { found += floats(inRow: r) }
    return found
  }

  private func floats(inRow r: Int) -> [ChartIssue] {
    let worked = row(r).enumerated()
      .filter { $0.element.stitch != .noStitch }  // a no-stitch cell has no yarn and takes no room
      .map { (col: $0.offset, color: $0.element.color) }
    let n = worked.count
    let used = Set(worked.map(\.color)).sorted()
    guard used.count > 1 else { return [] }  // one color: nothing is carried

    var out = [ChartIssue]()
    for c in used {
      let at = worked.indices.filter { worked[$0].color == c }  // where c is knit; never empty
      var longest = 0
      var from = 0
      for (k, i) in at.enumerated() {
        let next = at[(k + 1) % at.count]  // the next stitch in c, wrapping into the next repeat
        let gap = (next - i - 1 + n) % n  // stitches between; one stitch in c alone: n - 1
        if gap > longest {
          longest = gap
          from = i + 1
        }
      }
      if longest > ChartIssue.longestFloat {
        let cols = (0..<longest).map { worked[(from + $0) % n].col }
        out.append(
          ChartIssue(
            row: r,
            kind: .longFloat(color: c, cols: cols),
            delta: longest,
          )
        )
      }
    }

    return out
  }

  public func validate() throws(DesignError) {
    guard Self.sides.contains(width), Self.sides.contains(height),
      cells.count == width * height
    else { throw .invalidSize }
  }
}

extension Chart where Cell == ColorStitch {
  /// A stitch chart with every cell in A: how v1 and v2 files' charts come in.
  public init(_ stitches: Chart<Stitch>) {
    self = stitches.map { ColorStitch($0) }
  }
}
