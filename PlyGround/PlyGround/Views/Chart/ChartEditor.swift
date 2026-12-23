// ChartEditor: brush bar, Canvas grid, drag to paint. Issues and row numbers follow the template's construction.
import PlyCore
import SwiftUI

struct ChartEditor: View {
  @Bindable var document: KnitDocument
  @Environment(\.undoManager) private var undo
  @State private var brush: ChartBrush = .stitch(.purl)
  @State private var draft: Chart<ColorStitch>?  // chart where the drag is painting or nil
  @State private var lastCell: Cell?  // where the drag was last frame to fill gap to next
  // The cells the drag's last cable covers (a row and its columns), so dragging across them doesn't
  // stamp a new cable on every cell, each one clearing the one before.
  @State private var lastPlaced: (row: Int, cols: Range<Int>)?

  // Layout in points. Left to right: badges | WS row number | grid | RS row numbers
  private static let cell: CGFloat = 24  // big enough for a symbol and a 2 digit number
  private static let badge: CGFloat = 30  // issue badtes ("+1", "-2"),  left of all
  private static let numbers: CGFloat = 24  // one row-number collumn on each side
  private static let footer: CGFloat = 18  // column numbers under the grid
  private static let tenth = 10  // heavier line every 10 cells

  var body: some View {
    VStack(alignment: .leading) {
      ScrollView([.horizontal, .vertical]) {
        Canvas { ctx, _ in draw(&ctx, chart: shown, issues: issues) }
          .frame(width: canvasSize(shown).width, height: canvasSize(shown).height)
          .gesture(
            DragGesture(minimumDistance: 0, coordinateSpace: .local)
              .onChanged { paint(at: $0.location) }
              .onEnded { _ in commitDraft() }
          )
      }
      // Only flat charts can have an odd height issue: in the round every row is RS.
      if issues.contains(where: { $0.kind == .oddHeight }) {
        Text("Charts for flat knitting need an even number of repeated rows.")
          .font(.caption)
          .foregroundColor(.red)
      }
      ForEach(cableAndGrowthCaptions(issues), id: \.self) { caption in
        Text(caption)
          .font(.caption)
          .foregroundColor(.red)
      }
      if let floats = floatCaption(issues) {
        Text(floats)
          .font(.caption)
          .foregroundColor(.purple)
      }
      // Two tool rows, centered along the bottom: the brush, then the chart's size, its repeat box
      // and the library, each under a small heading. In one row they're wider than the pane.
      VStack(spacing: 10) {
        BrushBar(brush: $brush, colors: colors)
        HStack(alignment: .bottom, spacing: 28) {
          ToolGroup("Chart size") {
            Stepper("Width \(shown.width)", value: widthBinding, in: Chart<ColorStitch>.sides)
            Stepper("Height \(shown.height)", value: heightBinding, in: Chart<ColorStitch>.sides)
          }
          ToolGroup("Repeat box") { RepeatBoxControls(document: document) }
          ToolGroup("Start from") { LibraryMenu(document: document) }
        }
      }
      .frame(maxWidth: .infinity)  // centered in the pane, under the chart
    }
    .padding()
    // A removed color can't stay the brush: fall back to A.
    .onChange(of: colors.count) {
      if case .color(let i) = brush, i >= colors.count { brush = .color(0) }
    }
  }

  private var shown: Chart<ColorStitch> {
    draft ?? document.design.chart
  }
  private var colors: [YarnColor] { document.design.materials.colors }
  /// The shown chart's issues. Growth comes from the template: only a shawl's rows must add whole repeats.
  private var issues: [ChartIssue] {
    shown.issues(for: construction, growth: document.design.template.growth)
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
      switch brush {
      case .stitch(let s):
        // Through place, so a cable fills all its cells and painting over part of a cable turns
        // the whole cable back to knits. Keeps each cell's color.
        if let last = lastPlaced, last.row == c.row, last.cols.contains(c.col) { continue }
        // A cable that doesn't fit at the right edge throws .outOfRange: skipped.
        guard (try? draft!.place(s, col: c.col, row: c.row)) != nil else { continue }
        lastPlaced = (c.row, c.col..<(c.col + s.span))
      case .color:
        // Cell by cell: a color brush keeps the cell's stitch.
        var cell = draft![c.col, c.row]
        brush.apply(to: &cell)
        try? draft!.set(col: c.col, row: c.row, to: cell)
      }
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
      lastPlaced = nil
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
    drawCables(&ctx, chart: chart)
    drawIssues(&ctx, chart: chart, issues: issues)
    drawFloats(&ctx, chart: chart, issues: issues)
    drawGrid(&ctx, chart: chart)
    drawNumber(&ctx, chart: chart)
    drawBox(&ctx, chart: chart)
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
            .font(.system(size: Self.cell * 0.6))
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
  /// Each whole cable as a crossing over all its cells: two diagonal strokes, the one in front drawn
  /// whole and the one behind broken around the middle. A front cross (C4F) has the stroke from the
  /// bottom-right to the top-left in front; a back cross the mirror (CYC convention, to confirm).
  /// Broken cables get no crossing: their red issue marks them.
  private func drawCables(_ ctx: inout GraphicsContext, chart: Chart<ColorStitch>) {
    let gap: CGFloat = 6  // pt around the middle where the stroke behind passes under

    for r in 0..<chart.height {
      for unit in chart.units(inRow: r) where unit.stitch.span > 1 && !unit.broken {
        let first = cellRect(Cell(col: unit.cols.lowerBound, row: r), in: chart)
        let rect = first.union(cellRect(Cell(col: unit.cols.upperBound - 1, row: r), in: chart))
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
  private func lerp(_ a: CGPoint, _ b: CGPoint, _ t: CGFloat) -> CGPoint {
    CGPoint(x: a.x + (b.x - a.x) * t, y: a.y + (b.y - a.y) * t)
  }
  /// The repeat box, outlined in red. Not drawn when it's the whole chart, so a plain chart looks as before.
  private func drawBox(_ ctx: inout GraphicsContext, chart: Chart<ColorStitch>) {
    let box = chart.box
    guard box != .whole(width: chart.width, height: chart.height) else { return }
    let topLeft = cellRect(Cell(col: box.cols.lowerBound, row: box.rows.upperBound - 1), in: chart)
    let bottomRight = cellRect(Cell(col: box.cols.upperBound - 1, row: box.rows.lowerBound), in: chart)
    ctx.stroke(Path(topLeft.union(bottomRight)), with: .color(.red), lineWidth: 2.5)
  }
  /// A fixed dark grey whatever the yarn, not .primary: on dark yarn the lines are faint but still read.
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
  /// One caption per kind of cable or growth problem in the chart, in a fixed order.
  private func cableAndGrowthCaptions(_ issues: [ChartIssue]) -> [String] {
    var captions: [String] = []
    if issues.contains(where: { if case .brokenCable = $0.kind { true } else { false } }) {
      captions.append("A cable needs all its cells: this run doesn't make whole cables.")
    }
    if issues.contains(where: { if case .cableOnWS = $0.kind { true } else { false } }) {
      captions.append("Cables are usually crossed on RS rows.")
    }
    if let growth = issues.first(where: { $0.kind == .growthNotWhole }) {
      captions.append(
        "These rows add \(growth.delta) stitches; the repeat is \(shown.repeatStitches). A shawl's rows must add whole repeats."
      )
    }
    return captions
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

/// A small heading over one group of the chart's controls ("Chart size"). Serves only ChartEditor.
fileprivate struct ToolGroup<Content: View>: View {
  let title: String
  @ViewBuilder let content: Content

  init(_ title: String, @ViewBuilder content: () -> Content) {
    self.title = title
    self.content = content()
  }

  var body: some View {
    VStack(alignment: .leading, spacing: 4) {
      Text(title)
        .font(.caption)
        .foregroundStyle(.secondary)
      HStack(spacing: 12) { content }
    }
  }
}

#Preview {
  ChartEditor(document: KnitDocument())
    .frame(width: 800, height: 800)
}
