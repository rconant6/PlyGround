import PlyCore
import SwiftUI

/// The chart as drawn, its geometry and every mark on it. The chart editor paints through it, the Knit tab shows
/// it read-only with the current row outlined, and the symbol key draws its samples with it.
struct ChartDrawing {
  /// A cell in chart coordinates: row 0 at the bottom, col 0 at the left.
  struct Cell: Equatable {
    var col: Int
    var row: Int
  }

  let chart: Chart<ColorStitch>
  let colors: [YarnColor]
  /// Flat or round: decides which side each row's number goes on.
  let construction: Construction
  /// One cell's side in points: the base size unless the editor is zoomed.
  var cellSize: CGFloat = Self.baseCell

  // Layout in points. Left to right: badges | WS row number | grid | RS row numbers
  static let baseCell: CGFloat = 24  // big enough for a symbol and a 2 digit number
  static let badge: CGFloat = 30  // issue badges ("+1", "-2"), left of all
  static let numbers: CGFloat = 24  // one row-number column on each side
  static let footer: CGFloat = 18  // column numbers under the grid
  static let tenth = 10  // heavier line every 10 cells

  /// The whole drawing's size, numbers and badges included.
  var size: CGSize {
    CGSize(
      width: Self.badge + Self.numbers + CGFloat(chart.width) * cellSize + Self.numbers,
      height: CGFloat(chart.height) * cellSize + Self.footer,
    )
  }
  /// The cells alone, without the numbers and badges.
  var gridSize: CGSize {
    CGSize(
      width: CGFloat(chart.width) * cellSize,
      height: CGFloat(chart.height) * cellSize,
    )
  }

  /// The cell under a point, or nil off the grid.
  func cell(at p: CGPoint) -> Cell? {
    let col = Int(floor((p.x - gridOrigin.x) / cellSize))
    let fromTop = Int(floor(p.y / cellSize))
    let row = chart.height - 1 - fromTop
    guard (0..<chart.width).contains(col), (0..<chart.height).contains(row) else { return nil }
    return Cell(col: col, row: row)
  }

  /// A cell's square in the drawing, where y runs down: the bottom row has the largest y.
  func rect(of cell: Cell) -> CGRect {
    CGRect(
      x: gridOrigin.x + CGFloat(cell.col) * cellSize,
      y: (CGFloat(chart.height) - 1.0 - CGFloat(cell.row)) * cellSize,
      width: cellSize,
      height: cellSize,
    )
  }

  // x: 0 ──── 30 ──── 54 ─────────────────────── gridEnd ──── gridEnd+24
  //    │ badge │ WS #s │          grid            │   RS #s   │
  // y: 0 ┬
  //      │  (chart.height · cell)
  // gridBottom ┴────────────── column numbers (footer, 18) ─────────
  // gridEnd = gridOrigin.x + width·cell and gridBottom = height·cell
  private var gridOrigin: CGPoint { CGPoint(x: Self.badge + Self.numbers, y: 0) }
  private var gridEnd: CGFloat { gridOrigin.x + CGFloat(chart.width) * cellSize }

  /// A row or column number.
  private func label(_ s: String) -> Text {
    Text(verbatim: s)
      .font(.caption2.monospaced())
      .foregroundStyle(.secondary)
  }
  /// Every mark, bottom to top: cells, cables, issues, floats, grid, numbers, the box, then the
  /// current row's outline when there is one.
  func draw(_ ctx: inout GraphicsContext, issues: [ChartIssue], current row: Int? = nil) {
    drawCells(&ctx)
    drawCables(&ctx)
    drawIssues(&ctx, issues: issues)
    drawFloats(&ctx, issues: issues)
    drawGrid(&ctx)
    drawNumber(&ctx)
    drawBox(&ctx)
    if let row { drawCurrent(&ctx, row: row) }
  }
  /// The cells, cables and grid alone, from (0, 0): one stitch's sample in the symbol key.
  func drawCellsOnly(_ ctx: inout GraphicsContext) {
    ctx.translateBy(x: -gridOrigin.x, y: -gridOrigin.y)
    drawCells(&ctx)
    drawCables(&ctx)
    drawGrid(&ctx)
  }

  /// What `cell` would become under `brush`, faded and outlined in the accent color: the preview
  /// under the Pencil's tip or the mouse.
  func drawPreview(_ ctx: inout GraphicsContext, at cell: Cell, brush: ChartBrush) {
    guard (0..<chart.width).contains(cell.col), (0..<chart.height).contains(cell.row) else {
      return
    }
    let square = rect(of: cell)
    var preview = chart[cell.col, cell.row]
    brush.apply(to: &preview)
    ctx.fill(Path(square), with: .color(fill(preview).opacity(0.6)))
    ctx.stroke(Path(square.insetBy(dx: 1, dy: 1)), with: .color(.accentColor), lineWidth: 2)
  }
  /// The fill for a cell: its yarn, or grey for no-stitch.
  private func fill(_ cell: ColorStitch) -> Color {
    cell.stitch == .noStitch ? .gray.opacity(0.45) : yarn(cell).color
  }
  /// The cell's yarn. A color outside the palette is A.
  private func yarn(_ cell: ColorStitch) -> YarnColor {
    colors[colors.indices.contains(cell.color) ? cell.color : 0]
  }

  /// Fill every cell in its yarn, then its symbol centred in ink that reads on that yarn.
  /// Knit and no-stitch have an empty symbol: fill only.
  private func drawCells(_ ctx: inout GraphicsContext) {
    // Lay out each symbol once per ink; drawing a resolved text per cell is cheap, laying it out isn't.
    func symbols(in ink: Color) -> [Stitch: GraphicsContext.ResolvedText] {
      var out: [Stitch: GraphicsContext.ResolvedText] = [:]
      for stitch in Stitch.allCases where !stitch.symbol.isEmpty {
        out[stitch] = ctx.resolve(
          Text(verbatim: stitch.symbol)
            .font(.system(size: cellSize * 0.6))
            .foregroundStyle(ink)
        )
      }
      return out
    }
    let black = symbols(in: .black)
    let white = symbols(in: .white)

    for row in 0..<chart.height {
      for col in 0..<chart.width {
        let cell = chart[col, row]
        let square = rect(of: Cell(col: col, row: row))
        ctx.fill(Path(square), with: .color(fill(cell)))
        let inked = yarn(cell).ink == .white ? white : black
        if let symbol = inked[cell.stitch] {
          ctx.draw(symbol, at: CGPoint(x: square.midX, y: square.midY), anchor: .center)
        }
      }
    }
  }
  /// Each whole cable as a crossing over all its cells: two diagonal strokes, the one in front drawn
  /// whole and the one behind broken around the middle. A front cross (C4F) has the stroke from the
  /// bottom-right to the top-left in front; a back cross the mirror (CYC convention, to confirm).
  /// Broken cables get no crossing: their red issue marks them.
  private func drawCables(_ ctx: inout GraphicsContext) {
    let gap: CGFloat = 6  // pt around the middle where the stroke behind passes under

    for r in 0..<chart.height {
      for unit in chart.units(inRow: r) where unit.stitch.span > 1 && !unit.broken {
        let first = rect(of: Cell(col: unit.cols.lowerBound, row: r))
        let rect = first.union(rect(of: Cell(col: unit.cols.upperBound - 1, row: r)))
          .insetBy(dx: 3, dy: 3)
        // Ink that reads on the cable's yarn, as the symbols use.
        let ink: Color = yarn(chart[unit.cols.lowerBound, r]).ink == .white ? .white : .black

        let rising = (CGPoint(x: rect.minX, y: rect.maxY), CGPoint(x: rect.maxX, y: rect.minY))
        let falling = (CGPoint(x: rect.maxX, y: rect.maxY), CGPoint(x: rect.minX, y: rect.minY))
        let (front, back) = unit.stitch.cross == .front ? (falling, rising) : (rising, falling)

        var whole = Path()
        whole.move(to: front.0)
        whole.addLine(to: front.1)
        ctx.stroke(whole, with: .color(ink), lineWidth: 2)

        // The stroke behind: from each end to `gap / 2` short of the middle.
        let length = hypot(back.1.x - back.0.x, back.1.y - back.0.y)
        let cut = (gap / 2) / max(length, 1)
        var broken = Path()
        broken.move(to: back.0)
        broken.addLine(to: lerp(back.0, back.1, 0.5 - cut))
        broken.move(to: lerp(back.0, back.1, 0.5 + cut))
        broken.addLine(to: back.1)
        ctx.stroke(broken, with: .color(ink), lineWidth: 2)
      }
    }
  }
  /// The point t of the way from a to b.
  private func lerp(_ a: CGPoint, _ b: CGPoint, _ t: CGFloat) -> CGPoint {
    CGPoint(x: a.x + (b.x - a.x) * t, y: a.y + (b.y - a.y) * t)
  }
  /// The repeat box, outlined in red. Not drawn when it's the whole chart, so a plain chart looks as before.
  private func drawBox(_ ctx: inout GraphicsContext) {
    let box = chart.box
    guard box != .whole(width: chart.width, height: chart.height) else { return }
    let topLeft = rect(of: Cell(col: box.cols.lowerBound, row: box.rows.upperBound - 1))
    let bottomRight = rect(of: Cell(col: box.cols.upperBound - 1, row: box.rows.lowerBound))
    ctx.stroke(Path(topLeft.union(bottomRight)), with: .color(.red), lineWidth: 2.5)
  }
  /// The grid's lines, heavier every tenth. A fixed dark grey whatever the yarn, not .primary: on dark yarn
  /// the lines are faint but still read.
  private func drawGrid(_ ctx: inout GraphicsContext) {
    let bottom = CGFloat(chart.height) * cellSize
    let thin = GraphicsContext.Shading.color(.black.opacity(0.3))
    let thick = GraphicsContext.Shading.color(.black.opacity(0.7))

    // Vertical lines: i = 0 is the grid's left edge, i = width its right edge.
    for i in 0...chart.width {
      let x = gridOrigin.x + CGFloat(i) * cellSize
      // Counted from stitch 1 at the right edge: (width − i) stitches lie to the right of this line.
      let heavy = (chart.width - i) % Self.tenth == 0
      var line = Path()
      line.move(to: CGPoint(x: x, y: 0))
      line.addLine(to: CGPoint(x: x, y: bottom))
      ctx.stroke(line, with: heavy ? thick : thin, lineWidth: heavy ? 1 : 0.5)
    }

    // Horizontal lines: j = 0 is the top edge, j = height the bottom (closing) edge.
    for j in 0...chart.height {
      let y = CGFloat(j) * cellSize
      // Counted from row 1 at the bottom: (height − j) rows lie below this line.
      let heavy = (chart.height - j) % Self.tenth == 0
      var line = Path()
      line.move(to: CGPoint(x: gridOrigin.x, y: y))
      line.addLine(to: CGPoint(x: gridEnd, y: y))
      ctx.stroke(line, with: heavy ? thick : thin, lineWidth: heavy ? 1 : 0.5)
    }
  }
  /// Row numbers on the side the row starts: RS rows at the right, WS rows at the left.
  /// In the round every row is RS, so every number is on the right, where every round starts.
  private func drawNumber(_ ctx: inout GraphicsContext) {
    for r in 0..<chart.height {
      let y = rect(of: Cell(col: 0, row: r)).midY
      let x =
        construction.side(ofRow: r) == .rs
        ? gridEnd + Self.numbers / 2
        : Self.badge + Self.numbers / 2
      ctx.draw(label("\(r + 1)"), at: CGPoint(x: x, y: y), anchor: .center)
    }

    // Column numbers in the footer, right to left: stitch 1 starts an RS row at the right edge.
    let footerY = CGFloat(chart.height) * cellSize + Self.footer / 2
    for c in 0..<chart.width {
      let x = rect(of: Cell(col: c, row: 0)).midX
      ctx.draw(label("\(chart.width - c)"), at: CGPoint(x: x, y: footerY), anchor: .center)
    }
  }
  /// A tinted band over each unbalanced (red) or mismatched (orange) row, and its stitch difference at the left.
  private func drawIssues(
    _ ctx: inout GraphicsContext,
    issues: [ChartIssue],
  ) {
    // Odd height has a caption, and long floats an outline: neither has a badge.
    for issue in issues where issue.kind == .unbalanced || issue.kind == .mismatch {
      let first = rect(of: Cell(col: 0, row: issue.row))
      let band = first.union(rect(of: Cell(col: chart.width - 1, row: issue.row)))
      let tint: Color = issue.kind == .unbalanced ? .red : .orange
      ctx.fill(Path(band), with: .color(tint.opacity(0.18)))
      let delta = issue.delta
      let badge = Text(verbatim: delta > 0 ? "+\(delta)" : "\u{2212}\(abs(delta))")
      ctx.draw(
        badge.font(.caption.bold().monospacedDigit()).foregroundStyle(tint),
        at: CGPoint(x: Self.badge / 2, y: first.midY),
        anchor: .center,
      )
    }
  }
  /// A purple outline around each cell a long float crosses.
  private func drawFloats(
    _ ctx: inout GraphicsContext,
    issues: [ChartIssue],
  ) {
    for issue in issues {
      guard case .longFloat(_, let cols) = issue.kind else { continue }
      for col in cols {
        let ring = rect(of: Cell(col: col, row: issue.row)).insetBy(dx: 2, dy: 2)
        ctx.stroke(Path(ring), with: .color(.purple), lineWidth: 2)
      }
    }
  }
  /// The row the knitter is on, outlined in the accent color across the whole chart, with a tint so it
  /// reads on any yarn.
  private func drawCurrent(_ ctx: inout GraphicsContext, row: Int) {
    guard (0..<chart.height).contains(row) else { return }
    let band = rect(of: Cell(col: 0, row: row)).union(
      rect(of: Cell(col: chart.width - 1, row: row))
    )
    ctx.fill(Path(band), with: .color(.accentColor.opacity(0.15)))
    ctx.stroke(Path(band.insetBy(dx: -1.5, dy: -1.5)), with: .color(.accentColor), lineWidth: 3)
  }
}
