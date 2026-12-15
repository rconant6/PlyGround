// ChartEditor: palette, Canvas grid, drag to paint. Issues and row numbers follow the template's construction.
import PlyCore
import SwiftUI

struct ChartEditor: View {
  @Bindable var document: KnitDocument
  @Environment(\.undoManager) private var undo
  @State private var brush: Stitch = .purl
  @State private var draft: Chart<ColorStitch>?  // chart where the drag is painting or nil
  @State private var lastCell: Cell?  // where the drag was last frame to fill gap to next

  // Layout in points. Left to right: badges | WS row number | grid | RS row numbers
  private static let cell: CGFloat = 24  // big enough for a symbol and a 2 digit number
  private static let badge: CGFloat = 30  // issue badtes ("+1", "-2"),  left of all
  private static let numbers: CGFloat = 24  // one row-number collumn on each side
  private static let footer: CGFloat = 18  // column numbers under the grid
  private static let tenth = 10  // heavier line every 10 cells

  var body: some View {
    VStack(alignment: .leading) {
      ScrollView([.horizontal, .vertical]) {
        Canvas { ctx, _ in draw(&ctx, chart: shown, issues: shown.issues(for: construction)) }
          .frame(width: canvasSize(shown).width, height: canvasSize(shown).height)
          .gesture(
            DragGesture(minimumDistance: 0, coordinateSpace: .local)
              .onChanged { paint(at: $0.location) }
              .onEnded { _ in commitDraft() }
          )
      }
      // Only flat charts can have an odd height issue: in the round every row is RS.
      if shown.issues(for: construction).contains(where: { $0.kind == .oddHeight }) {
        Text("Charts for flat knitting need an even number of rows.")
          .font(.caption)
          .foregroundColor(.red)
      }
      // One tool bar along the bottom: the brush on the left, the chart's size on the right.
      HStack {
        StitchPalette(brush: $brush)
        Spacer()
        Stepper("Width \(shown.width)", value: widthBinding, in: Chart<ColorStitch>.sides)
        Stepper("Height \(shown.height)", value: heightBinding, in: Chart<ColorStitch>.sides)
      }
    }
    .padding()
  }

  private var shown: Chart<ColorStitch> {
    draft ?? document.design.chart
  }
  /// Flat or round, from the template: decides which issues apply and where row numbers go.
  private var construction: Construction {
    document.design.template.construction
  }
  private var gridOrigin: CGPoint {
    return CGPoint(x: Self.badge + Self.numbers, y: 0)
  }
  private func gridEnd(_ chart: Chart<ColorStitch>) -> CGFloat {
    gridOrigin.x + CGFloat(chart.width) * Self.cell
  }
  private func canvasSize(_ chart: Chart<ColorStitch>) -> CGSize {
    CGSize(
      width: Self.badge + Self.numbers + CGFloat(chart.width) * Self.cell + Self.numbers,
      height: CGFloat(chart.height) * Self.cell + Self.footer,
    )
  }
  private func cellAt(_ p: CGPoint, in chart: Chart<ColorStitch>) -> Cell? {
    let col: Int = Int(floor((p.x - gridOrigin.x) / Self.cell))
    let fromTop: Int = Int(floor(p.y / Self.cell))
    let row: Int = chart.height - 1 - fromTop

    if (0..<chart.width).contains(col) && (0..<chart.height).contains(row) {
      return Cell(col: col, row: row)
    }

    return nil
  }
  private func cellRect(_ cell: Cell, in chart: Chart<ColorStitch>) -> CGRect {
    CGRect(
      x: gridOrigin.x + CGFloat(cell.col) * Self.cell,
      y: (CGFloat(chart.height) - 1.0 - CGFloat(cell.row)) * Self.cell,
      width: Self.cell,
      height: Self.cell,
    )
  }

  private func paint(at p: CGPoint) {
    if draft == nil { draft = document.design.chart }

    // Off the grid lifts the pen: coming back in starts a fresh line, not one across the gap.
    guard let hit = cellAt(p, in: draft!) else {
      lastCell = nil
      return
    }
    // A fast drag jumps several cells between events: paint the whole line since the last one.
    let cells = lastCell.map { line(from: $0, to: hit) } ?? [hit]

    for c in cells {
      // Safe: both ends are inside the grid, so every cell on the line between them is too.
      // A stitch brush keeps the cell's color.
      try? draft!.set(col: c.col, row: c.row, to: ColorStitch(brush, color: draft![c.col, c.row].color))
    }

    lastCell = hit
  }

  /// Every cell on the straight line from `a` to `b`, both ends included,
  /// each one touching the previous (sides or corners): no gaps.
  private func line(from a: Cell, to b: Cell) -> [Cell] {
    let dc = b.col - a.col
    let dr = b.row - a.row
    let steps = max(abs(dc), abs(dr))
    guard steps > 0 else { return [b] }
    return (0...steps).map { i in
      let t = Double(i) / Double(steps)
      return Cell(
        col: a.col + Int((Double(dc) * t).rounded()),
        row: a.row + Int((Double(dr) * t).rounded()),
      )
    }
  }

  private func commitDraft() {
    defer {
      draft = nil
      lastCell = nil
    }
    guard let painted = draft else { return }
    try? document.edit("Paint", undo: undo) { design in
      design.chart = painted
    }
  }
  private func resize(width: Int, height: Int) {
    try? document.edit("Resize Chart", undo: undo) { design throws(DesignError) in
      try design.chart.resize(width: width, height: height)
    }
  }
  private var widthBinding: Binding<Int> {
    Binding(
      get: { document.design.chart.width },
      set: { newValue in
        resize(width: newValue, height: document.design.chart.height)
      },
    )
  }
  private var heightBinding: Binding<Int> {
    Binding(
      get: { document.design.chart.height },
      set: { newValue in
        resize(width: document.design.chart.width, height: newValue)
      },
    )
  }

  // x: 0 ──── 30 ──── 54 ─────────────────────── gridEnd ──── gridEnd+24
  //    │ badge │ WS #s │          grid            │   RS #s   │
  // y: 0 ┬
  //      │  (chart.height · cell)
  // gridBottom ┴────────────── column numbers (footer, 18) ─────────
  // gridEnd = gridOrigin.x + width·cell and gridBottom = height·cell
  private func label(_ s: String) -> Text {
    Text(verbatim: s)
      .font(.caption2.monospaced())
      .foregroundStyle(.secondary)
  }
  private func draw(_ ctx: inout GraphicsContext, chart: Chart<ColorStitch>, issues: [ChartIssue]) {
    drawCells(&ctx, chart: chart)
    drawIssues(&ctx, chart: chart, issues: issues)
    drawGrid(&ctx, chart: chart)
    drawNumber(&ctx, chart: chart)
  }
  /// Fill every cell, then its symbol centred. Knit and no-stitch have an empty symbol: fill only.
  private func drawCells(_ ctx: inout GraphicsContext, chart: Chart<ColorStitch>) {
    // Lay out each symbol once; drawing a resolved text per cell is cheap, laying it out isn't.
    // Black ink: cells are paper-white in light and dark mode.
    var symbols: [Stitch: GraphicsContext.ResolvedText] = [:]
    for stitch in Stitch.allCases where !stitch.symbol.isEmpty {
      symbols[stitch] = ctx.resolve(
        Text(verbatim: stitch.symbol)
          .font(.system(size: Self.cell * 0.6))
          .foregroundStyle(.black)
      )
    }

    for row in 0..<chart.height {
      for col in 0..<chart.width {
        let stitch = chart[col, row].stitch
        let rect = cellRect(Cell(col: col, row: row), in: chart)
        ctx.fill(Path(rect), with: .color(stitch.cellFill))
        if let symbol = symbols[stitch] {
          ctx.draw(symbol, at: CGPoint(x: rect.midX, y: rect.midY), anchor: .center)
        }
      }
    }
  }
  /// Cells are paper-white in light and dark mode, so the ink is a fixed dark grey, not .primary.
  private func drawGrid(_ ctx: inout GraphicsContext, chart: Chart<ColorStitch>) {
    let bottom = CGFloat(chart.height) * Self.cell
    let thin = GraphicsContext.Shading.color(.black.opacity(0.3))
    let thick = GraphicsContext.Shading.color(.black.opacity(0.7))

    // Vertical lines: i = 0 is the grid's left edge, i = width its right edge.
    for i in 0...chart.width {
      let x = gridOrigin.x + CGFloat(i) * Self.cell
      // Counted from stitch 1 at the right edge: (width − i) stitches lie to the right of this line.
      let heavy = (chart.width - i) % Self.tenth == 0
      var line = Path()
      line.move(to: CGPoint(x: x, y: 0))
      line.addLine(to: CGPoint(x: x, y: bottom))
      ctx.stroke(line, with: heavy ? thick : thin, lineWidth: heavy ? 1 : 0.5)
    }

    // Horizontal lines: j = 0 is the top edge, j = height the bottom (closing) edge.
    for j in 0...chart.height {
      let y = CGFloat(j) * Self.cell
      // Counted from row 1 at the bottom: (height − j) rows lie below this line.
      let heavy = (chart.height - j) % Self.tenth == 0
      var line = Path()
      line.move(to: CGPoint(x: gridOrigin.x, y: y))
      line.addLine(to: CGPoint(x: gridEnd(chart), y: y))
      ctx.stroke(line, with: heavy ? thick : thin, lineWidth: heavy ? 1 : 0.5)
    }
  }
  /// Row numbers on the side the row starts: RS rows at the right, WS rows at the left.
  /// In the round every row is RS, so every number is on the right, where every round starts.
  private func drawNumber(_ ctx: inout GraphicsContext, chart: Chart<ColorStitch>) {
    for r in 0..<chart.height {
      let y = cellRect(Cell(col: 0, row: r), in: chart).midY
      let x =
        construction.side(ofRow: r) == .rs
        ? gridEnd(chart) + Self.numbers / 2
        : Self.badge + Self.numbers / 2
      ctx.draw(label("\(r + 1)"), at: CGPoint(x: x, y: y), anchor: .center)
    }

    // Column numbers in the footer, right to left: stitch 1 starts an RS row at the right edge.
    let footerY = CGFloat(chart.height) * Self.cell + Self.footer / 2
    for c in 0..<chart.width {
      let x = cellRect(Cell(col: c, row: 0), in: chart).midX
      ctx.draw(label("\(chart.width - c)"), at: CGPoint(x: x, y: footerY), anchor: .center)
    }
  }
  private func drawIssues(
    _ ctx: inout GraphicsContext,
    chart: Chart<ColorStitch>,
    issues: [ChartIssue],
  ) {
    for issue in issues where issue.kind != .oddHeight {
      let first = cellRect(Cell(col: 0, row: issue.row), in: chart)
      let band = first.union(cellRect(Cell(col: chart.width - 1, row: issue.row), in: chart))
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

  private struct Cell: Equatable {
    var col: Int
    var row: Int
  }  // chart coords: row 0 bottom, col 0 left
}

/// A tool strip: one labeled swatch per stitch, the current brush highlighted.
fileprivate struct StitchPalette: View {
  @Binding var brush: Stitch

  var body: some View {
    HStack(spacing: 2) {
      ForEach(Stitch.allCases, id: \.self) { stitch in
        let picked = stitch == brush
        Button {
          brush = stitch
        } label: {
          VStack(spacing: 3) {
            // The swatch looks exactly like a chart cell.
            ZStack {
              Rectangle().fill(stitch.cellFill)
              Text(stitch.symbol).foregroundStyle(.black)
            }
            .frame(width: 22, height: 22)
            .overlay { Rectangle().strokeBorder(.black.opacity(0.3), lineWidth: 0.5) }

            Text(stitch.paletteLabel)
              .font(.caption2.monospaced())
              .foregroundStyle(picked ? .primary : .secondary)
          }
          .frame(minWidth: 40)
          .padding(.vertical, 4)
          .padding(.horizontal, 4)
          .background {
            RoundedRectangle(cornerRadius: 6)
              .fill(picked ? Color.accentColor.opacity(0.25) : .clear)
          }
          .contentShape(Rectangle())  // the whole tile is clickable, not just the swatch and text
        }
        .buttonStyle(.plain)
        // No keyboard focus ring: the tinted tile already shows the brush, and the ring
        // stayed on whichever tile had focus, so the two could disagree.
        .focusEffectDisabled()
        .help(stitch.name)  // tooltip: "Knit two together"
      }
    }
    .padding(3)
    .background(RoundedRectangle(cornerRadius: 8).fill(.quaternary))
  }
}

extension Stitch {
  fileprivate var cellFill: Color {
    return self == .noStitch ? Color.gray.opacity(0.45) : Color.white
  }

  /// The palette's short name: the stitch's right-side abbreviation, as a chart key lists it
  /// (k, p, yo, k2tog, ssk). No stitch has no abbreviation, since it isn't worked.
  fileprivate var paletteLabel: String {
    self == .noStitch ? "no st" : abbreviation(on: .rs)
  }
}

#Preview {
  ChartEditor(document: KnitDocument())
    .frame(width: 800, height: 800)
}
