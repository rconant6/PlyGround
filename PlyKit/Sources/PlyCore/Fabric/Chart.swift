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

  /// The row's stitches as the knitter works them, left → right, over `cols` only.
  public func units(inRow r: Int, cols: Range<Int>? = nil) -> [StitchUnit] {
    // 1. Validate row bounds and grid width
    guard r >= 0, r < height, width > 0 else { return [] }

    // 2. Clamp requested column range safely to 0..<width
    let fullRange = 0..<width
    let range = cols?.clamped(to: fullRange) ?? fullRange
    guard !range.isEmpty else { return [] }

    var units: [StitchUnit] = []
    units.reserveCapacity(range.count)

    var c = range.lowerBound
    while c < range.upperBound {
      let s = self[c, r].stitch
      let span = s.span

      if span == 1 {
        units.append(StitchUnit(cols: c..<(c + 1), stitch: s, color: self[c, r].color, broken: false))
        c += 1
      } else {
        var end = c + 1  // First cell is already known to be `s`
        while end < range.upperBound, self[end, r].stitch == s {
          end += 1
        }

        let length = end - c
        let whole = length / span

        for k in 0..<whole {
          let startCol = c + k * span
          let endCol = c + (k + 1) * span
          units.append(StitchUnit(cols: startCol..<endCol, stitch: s, color: self[startCol, r].color, broken: false))
        }

        let remainderStart = c + whole * span
        for col in remainderStart..<end {
          units.append(StitchUnit(cols: col..<(col + 1), stitch: s, color: self[col, r].color, broken: true))
        }

        c = end
      }
    }

    return units
  }

  /// Sets stitch's cells from (col, row) rightward, keeping each cell's color. A cable already there,
  /// even in part, turns back to knits first. Throws .outOfRange when it doesn't fit.
  public mutating func place(_ stitch: Stitch, col: Int, row: Int) throws(DesignError) {
    guard (0..<height).contains(row), col >= 0, col + stitch.span <= width else {
      throw .outOfRange
    }

    let target = col..<(col + stitch.span)

    // Clear any whole multi-cell cables overlapped by `target` back to `.knit`
    for unit in units(inRow: row)
    where unit.stitch.span > 1 && !unit.broken && unit.cols.overlaps(target) {
      for c in unit.cols {
        let i = row * width + c
        var cell = cells[i]
        cell.stitch = .knit
        cells[i] = cell
      }
    }

    // Paint the new stitch across all columns in `target` (preserving cell colors)
    for c in target {
      let i = row * width + c
      var cell = cells[i]
      cell.stitch = stitch
      cells[i] = cell
    }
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
  /// then unbalanced rows, then mismatches, then cables, then floats, each bottom to top.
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

    // Cables, by row. R1 reads each row through the box's regions, so a cable across the box's edge breaks.
    for r in 0..<height {
      let us = units(inRow: r)
      let broken = us.filter(\.broken).flatMap(\.cols)
      if !broken.isEmpty {
        found.append(ChartIssue(row: r, kind: .brokenCable(cols: broken), delta: broken.count))
      }
      // Cables are crossed on RS rows (to confirm: some patterns cross on WS).
      if construction == .flat, construction.side(ofRow: r) == .ws {
        let crossed = us.filter { $0.stitch.cross != nil && !$0.broken }.flatMap(\.cols)
        if !crossed.isEmpty {
          found.append(ChartIssue(row: r, kind: .cableOnWS(cols: crossed), delta: crossed.count))
        }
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
