// ChartEditor: brush bar, Canvas grid, drag (or the Pencil) to paint, pinch to zoom, hover to preview.
// Issues and row numbers follow the template's construction.
import PlyCore
import SwiftUI

struct ChartEditor: View {
  @Bindable var document: KnitDocument
  @Environment(\.undoManager) private var undo
  @State private var memory = BrushMemory(.stitch(.purl))  // the brush and the one before it
  @State private var draft: Chart<ColorStitch>?  // chart where the drag is painting or nil
  @State private var lastCell: Cell?  // where the drag was last frame to fill gap to next
  @State private var hoverCell: Cell?  // under the Pencil's tip or the mouse; nil when away
  @State private var zoom: CGFloat = 1  // the settled zoom
  @GestureState private var pinch: CGFloat = 1  // the pinch in progress, on top of it
  @AppStorage("paintWithFinger") private var paintWithFinger = false  // iPad only

  // Layout in points. Left to right: badges | WS row number | grid | RS row numbers
  private static let baseCell: CGFloat = 24  // big enough for a symbol and a 2 digit number
  private static let zoomRange: ClosedRange<CGFloat> = 0.5...3  // 12 to 72 pt a cell (look)
  private static let badge: CGFloat = 30  // issue badtes ("+1", "-2"),  left of all
  private static let numbers: CGFloat = 24  // one row-number collumn on each side
  private static let footer: CGFloat = 18  // column numbers under the grid
  private static let tenth = 10  // heavier line every 10 cells

  var body: some View {
    VStack(alignment: .leading) {
      ScrollView([.horizontal, .vertical]) {
        Canvas { ctx, _ in
          draw(&ctx, chart: shown, issues: shown.issues(for: construction))
          drawHover(&ctx, chart: shown)
        }
        .frame(width: canvasSize(shown).width, height: canvasSize(shown).height)
        .modifier(PaintInput(fingerPaints: paintWithFinger, paint: paint(at:), end: commitDraft))
        .onContinuousHover(coordinateSpace: .local) { phase in
          switch phase {
          case .active(let p): hoverCell = cellAt(p, in: shown)
          case .ended: hoverCell = nil
          }
        }
        .modifier(PencilBrushControls(memory: $memory, colors: colors))
      }
      .scrollDisabled(paintWithFinger)  // a finger can't both paint and scroll
      .simultaneousGesture(
        MagnifyGesture()
          .updating($pinch) { v, state, _ in state = v.magnification }
          .onEnded { v in zoom = (zoom * v.magnification).clamped(to: Self.zoomRange) }
      )
      // Only flat charts can have an odd height issue: in the round every row is RS.
      if shown.issues(for: construction).contains(where: { $0.kind == .oddHeight }) {
        Text("Charts for flat knitting need an even number of rows.")
          .font(.caption)
          .foregroundColor(.red)
      }
      if let floats = floatCaption(shown.issues(for: construction)) {
        Text(floats)
          .font(.caption)
          .foregroundColor(.purple)
      }
      // The tools along the bottom: the brush on the left, the chart's size on the right. One row
      // when it fits; on a narrow center (the iPad with both side columns open), the size goes
      // under the brush rather than squeezing every label.
      ViewThatFits(in: .horizontal) {
        HStack {
          BrushBar(brush: brush, colors: colors)
          Spacer()
          sizeControls
        }
        VStack(alignment: .leading) {
          BrushBar(brush: brush, colors: colors)
          HStack { sizeControls }
        }
      }
    }
    .padding()
    // A removed color can't stay the brush: fall back to A.
    .onChange(of: colors.count) {
      if case .color(let i) = memory.current, i >= colors.count { memory.pick(.color(0)) }
    }
  }

  /// The finger switch (iPad only, an icon: its name shows on a long press) and the two steppers,
  /// each at its natural width so a label never wraps.
  @ViewBuilder private var sizeControls: some View {
    #if os(iOS)
      Toggle("Paint with finger", systemImage: "hand.point.up", isOn: $paintWithFinger)
        .toggleStyle(.button)
        .labelStyle(.iconOnly)
        .help("Paint with finger")
    #endif
    Stepper("Width \(shown.width)", value: widthBinding, in: Chart<ColorStitch>.sides)
      .fixedSize()
    Stepper("Height \(shown.height)", value: heightBinding, in: Chart<ColorStitch>.sides)
      .fixedSize()
  }

  private var shown: Chart<ColorStitch> {
    draft ?? document.design.chart
  }
  private var colors: [YarnColor] { document.design.materials.colors }
  /// The cell's size in points: the base size times the zoom and any pinch in progress, kept in range.
  private var cell: CGFloat {
    (Self.baseCell * zoom * pinch).clamped(
      to: Self.baseCell * Self.zoomRange.lowerBound...Self.baseCell * Self.zoomRange.upperBound
    )
  }
  /// The brush bar's brush: reads the one in hand; a pick remembers the one before.
  private var brush: Binding<ChartBrush> {
    Binding(get: { memory.current }, set: { memory.pick($0) })
  }
  /// Flat or round, from the template: decides which issues apply and where row numbers go.
  private var construction: Construction {
    document.design.template.construction
  }
  private var gridOrigin: CGPoint {
    return CGPoint(x: Self.badge + Self.numbers, y: 0)
  }
  private func gridEnd(_ chart: Chart<ColorStitch>) -> CGFloat {
    gridOrigin.x + CGFloat(chart.width) * cell
  }
  private func canvasSize(_ chart: Chart<ColorStitch>) -> CGSize {
    CGSize(
      width: Self.badge + Self.numbers + CGFloat(chart.width) * cell + Self.numbers,
      height: CGFloat(chart.height) * cell + Self.footer,
    )
  }
  private func cellAt(_ p: CGPoint, in chart: Chart<ColorStitch>) -> Cell? {
    let col: Int = Int(floor((p.x - gridOrigin.x) / cell))
    let fromTop: Int = Int(floor(p.y / cell))
    let row: Int = chart.height - 1 - fromTop

    if (0..<chart.width).contains(col) && (0..<chart.height).contains(row) {
      return Cell(col: col, row: row)
    }

    return nil
  }
  private func cellRect(_ cell: Cell, in chart: Chart<ColorStitch>) -> CGRect {
    CGRect(
      x: gridOrigin.x + CGFloat(cell.col) * self.cell,
      y: (CGFloat(chart.height) - 1.0 - CGFloat(cell.row)) * self.cell,
      width: self.cell,
      height: self.cell,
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
      // A stitch brush keeps the cell's color; a color brush keeps its stitch.
      var cell = draft![c.col, c.row]
      memory.current.apply(to: &cell)
      try? draft!.set(col: c.col, row: c.row, to: cell)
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
    drawFloats(&ctx, chart: chart, issues: issues)
    drawGrid(&ctx, chart: chart)
    drawNumber(&ctx, chart: chart)
  }
  /// What the cell under the tip would become, faded, and outlined in the accent color.
  /// Nothing while a stroke is painting, or with nothing under the tip.
  private func drawHover(_ ctx: inout GraphicsContext, chart: Chart<ColorStitch>) {
    guard draft == nil, let hover = hoverCell,
      (0..<chart.width).contains(hover.col), (0..<chart.height).contains(hover.row)
    else { return }
    let rect = cellRect(hover, in: chart)
    var preview = chart[hover.col, hover.row]
    memory.current.apply(to: &preview)
    ctx.fill(Path(rect), with: .color(fill(preview).opacity(0.6)))
    ctx.stroke(Path(rect.insetBy(dx: 1, dy: 1)), with: .color(.accentColor), lineWidth: 2)
  }
  /// The fill for a cell: its yarn, or grey for no-stitch. A color outside the palette shows as A.
  private func fill(_ cell: ColorStitch) -> Color {
    cell.stitch == .noStitch ? .gray.opacity(0.45) : yarn(cell).color
  }
  private func yarn(_ cell: ColorStitch) -> YarnColor {
    colors[colors.indices.contains(cell.color) ? cell.color : 0]
  }

  /// Fill every cell in its yarn, then its symbol centred in ink that reads on that yarn.
  /// Knit and no-stitch have an empty symbol: fill only.
  private func drawCells(_ ctx: inout GraphicsContext, chart: Chart<ColorStitch>) {
    // Lay out each symbol once per ink; drawing a resolved text per cell is cheap, laying it out isn't.
    func symbols(in ink: Color) -> [Stitch: GraphicsContext.ResolvedText] {
      var out: [Stitch: GraphicsContext.ResolvedText] = [:]
      for stitch in Stitch.allCases where !stitch.symbol.isEmpty {
        out[stitch] = ctx.resolve(
          Text(verbatim: stitch.symbol)
            .font(.system(size: cell * 0.6))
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
        let rect = cellRect(Cell(col: col, row: row), in: chart)
        ctx.fill(Path(rect), with: .color(fill(cell)))
        let inked = yarn(cell).ink == .white ? white : black
        if let symbol = inked[cell.stitch] {
          ctx.draw(symbol, at: CGPoint(x: rect.midX, y: rect.midY), anchor: .center)
        }
      }
    }
  }
  /// A fixed dark grey whatever the yarn, not .primary: on dark yarn the lines are faint but still read.
  private func drawGrid(_ ctx: inout GraphicsContext, chart: Chart<ColorStitch>) {
    let bottom = CGFloat(chart.height) * cell
    let thin = GraphicsContext.Shading.color(.black.opacity(0.3))
    let thick = GraphicsContext.Shading.color(.black.opacity(0.7))

    // Vertical lines: i = 0 is the grid's left edge, i = width its right edge.
    for i in 0...chart.width {
      let x = gridOrigin.x + CGFloat(i) * cell
      // Counted from stitch 1 at the right edge: (width − i) stitches lie to the right of this line.
      let heavy = (chart.width - i) % Self.tenth == 0
      var line = Path()
      line.move(to: CGPoint(x: x, y: 0))
      line.addLine(to: CGPoint(x: x, y: bottom))
      ctx.stroke(line, with: heavy ? thick : thin, lineWidth: heavy ? 1 : 0.5)
    }

    // Horizontal lines: j = 0 is the top edge, j = height the bottom (closing) edge.
    for j in 0...chart.height {
      let y = CGFloat(j) * cell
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
    let footerY = CGFloat(chart.height) * cell + Self.footer / 2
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
    // Odd height has a caption, and long floats an outline: neither has a badge.
    for issue in issues where issue.kind == .unbalanced || issue.kind == .mismatch {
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
  /// A purple outline around each cell a long float crosses.
  private func drawFloats(
    _ ctx: inout GraphicsContext,
    chart: Chart<ColorStitch>,
    issues: [ChartIssue],
  ) {
    for issue in issues {
      guard case .longFloat(_, let cols) = issue.kind else { continue }
      for col in cols {
        let rect = cellRect(Cell(col: col, row: issue.row), in: chart).insetBy(dx: 2, dy: 2)
        ctx.stroke(Path(rect), with: .color(.purple), lineWidth: 2)
      }
    }
  }
  /// "Long floats (over 5 sts) in rows 3, 7: catch them or change the chart." nil when there are none.
  private func floatCaption(_ issues: [ChartIssue]) -> String? {
    let rows = Set(
      issues.compactMap { issue -> Int? in
        guard case .longFloat = issue.kind else { return nil }
        return issue.row + 1  // 1-based, as the row numbers show
      }
    ).sorted()
    guard !rows.isEmpty else { return nil }
    let which = rows.count == 1 ? "row" : "rows"
    let list = rows.map(String.init).joined(separator: ", ")
    return
      "Long floats (over \(ChartIssue.longestFloat) sts) in \(which) \(list): catch them or change the chart."
  }

  private struct Cell: Equatable {
    var col: Int
    var row: Int
  }  // chart coords: row 0 bottom, col 0 left
}

#Preview {
  ChartEditor(document: KnitDocument())
    .frame(width: 800, height: 800)
}

extension Comparable {
  /// This value, held inside the range.
  fileprivate func clamped(to r: ClosedRange<Self>) -> Self {
    min(max(self, r.lowerBound), r.upperBound)
  }
}
