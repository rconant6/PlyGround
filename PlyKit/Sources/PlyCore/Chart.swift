// Chart: the stitch grid and its row checks. Step P5.

/// A stitch-pattern repeat.
/// Codable as { "cells", "height", "width" }; decoding doesn't validate.
public struct Chart: Hashable, Codable, Sendable {
  public private(set) var width: Int
  public private(set) var height: Int
  public private(set) var cells: [Stitch]  // cells[row * width + col]; row 0 bottom, col 0 left

  public static let sides = 1...64
  public static let seed: Chart = try! Chart(rows: [[.knit, .purl], [.purl, .knit]])

  public init(width: Int, height: Int, fill: Stitch = .knit) throws(DesignError) {
    self.width = width
    self.height = height
    // Array(repeating:count:) traps on a negative count, so only fill a valid size;
    // otherwise leave it empty and let validate() throw.
    let valid = Self.sides.contains(width) && Self.sides.contains(height)
    self.cells = valid ? Array(repeating: fill, count: width * height) : []
    try validate()
  }

  public init(width: Int, height: Int, cells: [Stitch]) throws(DesignError) {
    self.width = width
    self.height = height
    self.cells = cells
    try validate()
  }

  /// Bottom row first, each row left → right.
  public init(rows: [[Stitch]]) throws(DesignError) {
    guard let first = rows.first, !first.isEmpty,
      rows.allSatisfy({ $0.count == first.count })
    else { throw .invalidSize }
    try self.init(width: first.count, height: rows.count, cells: rows.flatMap { $0 })
  }

  /// Precondition: inside the grid.
  public subscript(col: Int, row: Int) -> Stitch {
    precondition((0..<width).contains(col) && (0..<height).contains(row), "cell outside the chart")
    return cells[row * width + col]
  }

  public func row(_ r: Int) -> ArraySlice<Stitch> {
    cells[r * width..<(r + 1) * width]
  }

  public mutating func set(col: Int, row: Int, to stitch: Stitch) throws(DesignError) {
    guard (0..<width).contains(col), (0..<height).contains(row) else { throw .outOfRange }
    cells[row * width + col] = stitch
  }

  /// Keeps the bottom-left overlap; new cells take `fill`. A bad size changes nothing.
  public mutating func resize(width: Int, height: Int, fill: Stitch = .knit) throws(DesignError) {
    var next = try Chart(width: width, height: height, fill: fill)
    // Each grid indexes with its own width.
    for row in 0..<min(height, self.height) {
      for col in 0..<min(width, self.width) {
        next.cells[row * width + col] = cells[row * self.width + col]
      }
    }
    self = next
  }

  public func consumed(inRow r: Int) -> Int {
    row(r).reduce(0) { $0 + $1.consumes }
  }

  public func produced(inRow r: Int) -> Int {
    row(r).reduce(0) { $0 + $1.produces }
  }

  /// Odd height, then unbalanced rows, then mismatches, each bottom to top.
  /// TODO: REMOVE and end of M2
  public func issues() -> [ChartIssue] {
    var found: [ChartIssue] = []
    if !height.isMultiple(of: 2) {
      found.append(ChartIssue(row: 0, kind: .oddHeight, delta: 0))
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
    return found
  }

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
    return found
  }

  public func validate() throws(DesignError) {
    guard Self.sides.contains(width), Self.sides.contains(height),
      cells.count == width * height
    else { throw .invalidSize }
  }
}
