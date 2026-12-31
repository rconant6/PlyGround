// Chart: the stitch grid and its row checks.

/// A stitch pattern as a grid of cells, as seen from the right side, with the box that repeats.
/// Codable as { "box", "cells", "height", "width" }; a missing box decodes as the whole chart. Decoding
/// doesn't validate.
public struct Chart<Cell: ChartCell>: Hashable, Codable, Sendable {
  public private(set) var width: Int
  public private(set) var height: Int
  public private(set) var cells: [Cell]  // cells[row * width + col]; row 0 bottom, col 0 left
  public private(set) var box: RepeatBox

  /// The widths and heights a chart can have.
  public static var sides: ClosedRange<Int> { 1...64 }
  /// Seed stitch: knits and purls alternating both ways, 2 × 2. What a new design starts from.
  public static var seed: Chart<Cell> {
    try! Chart(rows: [[Cell(.knit), Cell(.purl)], [Cell(.purl), Cell(.knit)]])
  }

  /// Every cell `fill`, and the whole chart as its box. Throws .invalidSize for a side outside `sides`.
  public init(width: Int, height: Int, fill: Cell = Cell(.knit)) throws(DesignError) {
    self.width = width
    self.height = height
    // Array(repeating:count:) traps on a negative count, so only fill a valid size;
    // otherwise leave it empty and let validate() throw.
    let valid = Self.sides.contains(width) && Self.sides.contains(height)
    self.cells = valid ? Array(repeating: fill, count: width * height) : []
    self.box = .whole(width: width, height: height)
    try validate()
  }

  /// From cells in storage order (bottom row first), with the whole chart as its box.
  public init(width: Int, height: Int, cells: [Cell]) throws(DesignError) {
    self.width = width
    self.height = height
    self.cells = cells
    self.box = .whole(width: width, height: height)
    try validate()
  }

  /// Bottom row first, each row left → right. Throws .invalidSize when the rows differ in length.
  public init(rows: [[Cell]]) throws(DesignError) {
    guard let first = rows.first, !first.isEmpty,
      rows.allSatisfy({ $0.count == first.count })
    else { throw .invalidSize }
    try self.init(width: first.count, height: rows.count, cells: rows.flatMap { $0 })
  }

  /// As above, with a box of its own. Throws .invalidRepeat when it doesn't fit.
  public init(width: Int, height: Int, cells: [Cell], box: RepeatBox) throws(DesignError) {
    self.width = width
    self.height = height
    self.cells = cells
    self.box = box
    try validate()
  }

  public enum CodingKeys: String, CodingKey { case width, height, cells, box }
  public init(from decoder: Decoder) throws {
    let c = try decoder.container(keyedBy: CodingKeys.self)
    let w = try c.decode(Int.self, forKey: .width)
    let h = try c.decode(Int.self, forKey: .height)
    let cells = try c.decode([Cell].self, forKey: .cells)
    let box = try c.decodeIfPresent(RepeatBox.self, forKey: .box) ?? .whole(width: w, height: h)
    // No validate here: Design.validate checks the chart after decoding, so a bad box comes out as
    // .invalidRepeat. Thrown from in here, the file reader would report it as .unreadable.
    self.init(unchecked: w, height: h, cells: cells, box: box)
  }

  /// No check: for map, whose size is already this chart's, and the decoder (Design validates).
  fileprivate init(unchecked width: Int, height: Int, cells: [Cell], box: RepeatBox) {
    self.width = width
    self.height = height
    self.cells = cells
    self.box = box
  }

  /// The cell at (col, row), from the bottom left. Precondition: inside the grid.
  public subscript(col: Int, row: Int) -> Cell {
    precondition((0..<width).contains(col) && (0..<height).contains(row), "cell outside the chart")
    return cells[row * width + col]
  }

  /// Row r's cells, left → right. Precondition: r is a row of the chart.
  public func row(_ r: Int) -> ArraySlice<Cell> {
    cells[r * width..<(r + 1) * width]
  }

  /// The row's stitches as units, each a cell, or a whole cable or wrap, left → right over `cols` (the whole
  /// row when nil). A run of one cable or wrap splits into whole ones from its left end; the cells left over
  /// come out one by one as broken.
  public func units(inRow r: Int, cols: Range<Int>? = nil) -> [StitchUnit] {
    // 1. Validate row bounds and grid width
    guard r >= 0, r < height, width > 0 else { return [] }

    // 2. Clamp requested column range safely to 0..<width
    let fullRange = 0..<width
    let range = cols?.clamped(to: fullRange) ?? fullRange
    guard !range.isEmpty else { return [] }

    return StitchUnit.units(
      of: range.map { cells[r * width + $0] },
      from: range.lowerBound,
    )
  }

  /// Moves the repeat box. Throws .invalidRepeat, changing nothing, when it doesn't fit the chart.
  public mutating func setBox(_ box: RepeatBox) throws(DesignError) {
    guard box.fits(width: width, height: height) else { throw .invalidRepeat }
    self.box = box
  }

  /// Sets `stitch`'s cells from (col, row) rightward, all in the color of the first: a cable or wrap is worked
  /// in one yarn, so a single cell keeps its color. A cable or wrap already there, even in part, turns back to
  /// knits first. Throws .outOfRange when it doesn't fit.
  public mutating func place(_ stitch: Stitch, col: Int, row: Int) throws(DesignError) {
    guard (0..<height).contains(row), col >= 0, col + stitch.span <= width else {
      throw .outOfRange
    }

    let target = col..<(col + stitch.span)

    // Clear any whole cables or wraps overlapped by `target` back to `.knit`
    for unit in units(inRow: row)
    where unit.stitch.span > 1 && !unit.broken && unit.cols.overlaps(target) {
      for c in unit.cols {
        let i = row * width + c
        var cell = cells[i]
        cell.stitch = .knit
        cells[i] = cell
      }
    }

    // The new stitch across all columns in `target`, in the first one's color
    var placed = cells[row * width + col]
    placed.stitch = stitch
    for c in target { cells[row * width + c] = placed }
  }

  /// Replaces one cell, color included. Unlike `place`, it leaves a cable's other cells as they are.
  /// Throws .outOfRange off the grid.
  public mutating func set(col: Int, row: Int, to stitch: Cell) throws(DesignError) {
    guard (0..<width).contains(col), (0..<height).contains(row) else { throw .outOfRange }
    cells[row * width + col] = stitch
  }

  /// Keeps the bottom-left overlap; new cells take `fill`. The box is cut to the new size, or
  /// becomes the whole chart when nothing of it is left. A bad size throws and changes nothing.
  public mutating func resize(width: Int, height: Int, fill: Cell = Cell(.knit)) throws(DesignError)
  {
    var next = try Chart(width: width, height: height, fill: fill)
    // Each grid indexes with its own width.
    for row in 0..<min(height, self.height) {
      for col in 0..<min(width, self.width) {
        next.cells[row * width + col] = cells[row * self.width + col]
      }
    }

    let clamped = RepeatBox(
      cols: box.cols.clamped(to: 0..<width),
      rows: box.rows.clamped(to: 0..<height),
    )
    next.box =
      clamped.fits(width: width, height: height) ? clamped : .whole(width: width, height: height)

    self = next
  }

  /// The same grid with every cell transformed: Chart<Stitch> -> Chart<ColorStitch>, or recoloring.
  public func map<T: ChartCell>(_ transform: (Cell) -> T) -> Chart<T> {
    Chart<T>(unchecked: width, height: height, cells: cells.map(transform), box: box)
  }
  /// The colors the chart's stitches use, ascending. No-stitch cells aren't worked, so they don't count.
  public var colorsUsed: [Int] {
    Set(cells.lazy.filter { $0.stitch != .noStitch }.map(\.color)).sorted()
  }

  /// The stitches row r takes off the left needle, over the whole row.
  public func consumed(inRow r: Int) -> Int {
    row(r).reduce(0) { $0 + $1.stitch.consumes }
  }

  /// The stitches row r puts on the right needle, over the whole row.
  public func produced(inRow r: Int) -> Int {
    row(r).reduce(0) { $0 + $1.stitch.produces }
  }

  /// Everything wrong with the chart as knitting. Odd box height (flat only), then unbalanced rows, then
  /// mismatches and growth, then cables, then floats, each bottom to top. `growth` .growing lets the edges
  /// gain stitches and asks the box rows to add whole repeats (the shawl); .fixed, the default, is every
  /// other template.
  public func issues(for construction: Construction, growth: Growth = .fixed) -> [ChartIssue] {
    var found: [ChartIssue] = []
    let bottom = box.rows.lowerBound

    // The repeated rows must alternate RS and WS evenly; in the round every row is RS.
    if construction == .flat, !box.rows.count.isMultiple(of: 2) {
      found.append(ChartIssue(row: bottom, kind: .oddHeight, delta: 0))
    }

    // The repeat itself must never grow, or each repeat would widen the row by a different amount.
    // In a fixed piece the edges must balance too; a growing piece's edges gain stitches on purpose.
    var flagged = Set<Int>()
    for r in 0..<height {
      let d = produced(inRow: r, cols: box.cols) - consumed(inRow: r, cols: box.cols)
      let whole = produced(inRow: r) - consumed(inRow: r)
      if d != 0 {
        found.append(ChartIssue(row: r, kind: .unbalanced, delta: d))
        flagged.insert(r)
      } else if growth == .fixed, whole != 0 {
        found.append(ChartIssue(row: r, kind: .unbalanced, delta: whole))
        flagged.insert(r)
      }
    }
    found += mismatches(growth: growth, skipping: flagged)

    // Cables, by row, read region by region: a cable across the box's edge is cut in two and breaks.
    let (left, mid, right) = regions
    for r in 0..<height {
      let us: [StitchUnit] = [left, mid, right].flatMap { units(inRow: r, cols: $0) }
      let broken = us.filter(\.broken).flatMap(\.cols)
      if !broken.isEmpty {
        found.append(ChartIssue(row: r, kind: .brokenCable(cols: broken), delta: broken.count))
      }
    }

    // A row's end meets a start in the round, and on a shawl, where the second half follows the first.
    let joined = construction == .round || growth == .growing
    for r in 0..<height { found += floats(inRow: r, joined: joined) }
    return found
  }

  /// Rows that don't sit on the row below, bottom to top. Each row sits on the one under it, and the box's
  /// bottom row also sits on its top row each pass. A pair with a row in `flagged` is skipped, so one mistake
  /// isn't reported twice.
  private func mismatches(growth: Growth, skipping flagged: Set<Int>) -> [ChartIssue] {
    var found: [ChartIssue] = []
    let bottom = box.rows.lowerBound
    let top = box.rows.upperBound - 1

    for r in 0..<height {
      if r > 0, !flagged.contains(r), !flagged.contains(r - 1) {
        let d = misfit(of: r, on: r - 1)
        if d.box != 0 || d.edges != 0 {
          found.append(ChartIssue(row: r, kind: .mismatch, delta: d.box != 0 ? d.box : d.edges))
        }
      }
      guard r == bottom, !flagged.contains(bottom), !flagged.contains(top) else { continue }
      let d = misfit(of: bottom, on: top)
      if d.box != 0 {
        found.append(ChartIssue(row: bottom, kind: .mismatch, delta: d.box))
        continue
      }
      switch growth {
      case .fixed:
        if d.edges != 0 {
          found.append(ChartIssue(row: bottom, kind: .mismatch, delta: d.edges))
        }
      case .growing:
        // Each pass must add whole repeats to every half, or the * repeat can't be worked again.
        let grown = -d.edges
        let w = repeatStitches
        if w == 0 || grown <= 0 || !grown.isMultiple(of: w) {
          found.append(ChartIssue(row: bottom, kind: .growthNotWhole, delta: grown))
        }
      }
    }
    return found
  }

  /// How many more stitches row r takes than `below` made, in one repeat of the box and in the two edges
  /// together. They're counted apart because the box is worked many times and the edges once: a stitch that
  /// moves from one to the other fits at one repeat and at no other number.
  private func misfit(of r: Int, on below: Int) -> (box: Int, edges: Int) {
    let inBox = consumed(inRow: r, cols: box.cols) - produced(inRow: below, cols: box.cols)
    return (inBox, consumed(inRow: r) - produced(inRow: below) - inBox)
  }

  /// One issue for each color in row r carried behind more than ChartIssue.longestFloat stitches, in color
  /// order. The row is read as it's knit: left edge, the box repeated, right edge. `joined` when its end is
  /// followed by another start, so a color can be carried across the two.
  private func floats(inRow r: Int, joined: Bool) -> [ChartIssue] {
    /// A stitch of the row, by its chart column.
    typealias Worked = (col: Int, color: Int, inBox: Bool)
    func worked(_ cols: Range<Int>, inBox: Bool = false) -> [Worked] {
      cols.compactMap { c in
        let cell = self[c, r]
        // a no-stitch cell has no yarn and takes no room
        return cell.stitch == .noStitch ? nil : (c, cell.color, inBox)
      }
    }
    let (left, right) = (worked(regions.left), worked(regions.right))
    let once = worked(regions.box, inBox: true)
    let used = Set((left + once + right).map(\.color)).sorted()
    guard used.count > 1 else { return [] }  // one color: nothing is carried

    var out = [ChartIssue]()
    for c in used {
      // A color in the box is never carried further than from one copy to the next, so two copies show
      // every float. One that's only in the edges is carried across every copy, however many there are.
      let inBox = once.contains { $0.color == c }
      let sts = left + once + (inBox ? once : []) + right
      let at = sts.indices.filter { sts[$0].color == c }  // where c is knit; never empty

      // The stitches between each c and the next, in the order they're crossed.
      var gaps = zip(at, at.dropFirst()).map { Array(sts[($0 + 1)..<$1]) }
      if joined { gaps.append(Array(sts[(at.last! + 1)...] + sts[..<at.first!])) }

      // Across the whole box: long at any real number of repeats, so it outranks every other gap.
      let across = inBox ? nil : gaps.first { $0.contains(where: \.inBox) }
      var longest: [Worked] = []
      for gap in gaps where gap.count > longest.count { longest = gap }
      guard let float = across ?? (longest.count > ChartIssue.longestFloat ? longest : nil) else {
        continue
      }
      let cols = float.map(\.col)
      out.append(ChartIssue(row: r, kind: .longFloat(color: c, cols: cols), delta: cols.count))
    }

    return out
  }

  /// The size in range, a cell for every place, and the box inside. Says nothing about the knitting: that's
  /// issues(for:growth:).
  public func validate() throws(DesignError) {
    guard Self.sides.contains(width), Self.sides.contains(height),
      cells.count == width * height
    else { throw .invalidSize }
    guard box.fits(width: width, height: height) else { throw .invalidRepeat }
  }
}

extension Chart where Cell == ColorStitch {
  /// A stitch chart with every cell in A: how the stitch library's charts come in.
  public init(_ stitches: Chart<Stitch>) {
    self = stitches.map { ColorStitch($0) }
  }

  /// Colors the stitch at (col, row): all the cells of a cable or wrap, since it's worked in one yarn, or
  /// the one cell. Throws .outOfRange off the grid.
  public mutating func paint(_ color: Int, col: Int, row: Int) throws(DesignError) {
    guard (0..<width).contains(col), (0..<height).contains(row) else { throw .outOfRange }
    for unit in units(inRow: row) where unit.cols.contains(col) {
      for c in unit.cols { cells[row * width + c].color = color }
    }
  }
}
