import PlyCore
import SwiftUI

/// Brush bar, Canvas grid, drag (or the Pencil) to paint, pinch to zoom, hover to preview.
/// Issues and row numbers follow the template's construction.
struct ChartEditor: View {
  @Bindable var window: WindowModel

  private var document: KnitDocument {
    window.document
  }

  @Environment(\.undoManager) private var undo

  @State private var draft: Chart<ColorStitch>?  // the chart the drag is painting; nil between strokes
  @State private var lastCell: Cell?  // the stroke's last cell, to fill the gap to the next
  @State private var hoverCell: Cell?  // under the Pencil's tip or the mouse; nil when away

  @GestureState private var pinch: CGFloat = 1  // the pinch in progress, on top of window.zoom

  @AppStorage(.paintWithFinger) private var paintWithFinger  // iPad only
  // The cells the drag's last cable covers (a row and its columns), so dragging across them doesn't
  // stamp a new cable on every cell, each one clearing the one before.
  @State private var lastPlaced: (row: Int, cols: Range<Int>)?

  var body: some View {
    VStack(alignment: .leading) {
      ScrollView([.horizontal, .vertical]) {
        Canvas { ctx, _ in
          drawing.draw(&ctx, issues: issues)
          // The preview under the tip, but not while a stroke is painting.
          if draft == nil, let hoverCell {
            drawing.drawPreview(&ctx, at: hoverCell, brush: window.brush.current)
          }
        }
        .frame(width: drawing.size.width, height: drawing.size.height)
        .modifier(PaintInput(fingerPaints: paintWithFinger, paint: paint(at:), end: commitDraft))
        .onContinuousHover(coordinateSpace: .local) { phase in
          switch phase {
          case .active(let p): hoverCell = drawing.cell(at: p)
          case .ended: hoverCell = nil
          }
        }
        .modifier(PencilBrushControls(memory: $window.brush, colors: colors))
      }
      .scrollDisabled(paintWithFinger)  // a finger can't both paint and scroll
      .simultaneousGesture(
        MagnifyGesture()
          .updating($pinch) { v, state, _ in state = v.magnification }
          .onEnded { v in window.setZoom(window.zoom * v.magnification) }
      )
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
      // and the library, each under a small heading. In one row they're wider than the pane. On a
      // narrow center (the iPad with both side columns open) the groups stack.
      VStack(spacing: 10) {
        BrushBar(brush: brush, colors: colors)
        ViewThatFits(in: .horizontal) {
          HStack(alignment: .bottom, spacing: 28) { toolGroups }
          VStack(spacing: 10) { toolGroups }
        }
      }
      .frame(maxWidth: .infinity)  // centered in the pane, under the chart
    }
    .padding()
    // A removed color can't stay the brush: fall back to A.
    .onChange(of: colors.count) {
      if case .color(let i) = window.brush.current, i >= colors.count {
        window.brush.pick(.color(0))
      }
    }
  }

  /// The chart's size (with the iPad's finger switch, an icon whose name shows on a long press), its
  /// repeat box and the library, each under a small heading.
  @ViewBuilder private var toolGroups: some View {
    ToolGroup("Chart size") {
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
    ToolGroup("Repeat box") { RepeatBoxControls(document: document) }
    ToolGroup("Start from") { LibraryMenu(document: document) }
  }

  /// The chart on screen: the stroke's draft while one is painting, else the design's.
  private var shown: Chart<ColorStitch> {
    draft ?? document.design.chart
  }
  private var colors: [YarnColor] { document.design.materials.colors }
  /// The cell's size in points: the base size times the zoom and any pinch in progress, kept in range.
  private var cellSize: CGFloat {
    ChartDrawing.baseCell * WindowModel.held(window.zoom * pinch)
  }
  /// The brush bar's brush: reads the one in hand; a pick remembers the one before.
  private var brush: Binding<ChartBrush> {
    Binding(get: { window.brush.current }, set: { window.brush.pick($0) })
  }
  /// The shown chart's issues. Growth comes from the template: only a shawl's rows must add whole repeats.
  private var issues: [ChartIssue] {
    shown.issues(for: construction, growth: document.design.template.growth)
  }
  /// Flat or round, from the template: decides which issues apply and where row numbers go.
  private var construction: Construction {
    document.design.template.construction
  }
  /// The shown chart as drawn: geometry for hit-testing, marks for the canvas.
  private var drawing: ChartDrawing {
    ChartDrawing(chart: shown, colors: colors, construction: construction, cellSize: cellSize)
  }

  /// One point of a stroke: paints the draft, not the design, so the whole stroke is one edit.
  private func paint(at p: CGPoint) {
    if draft == nil { draft = document.design.chart }

    // Off the grid lifts the pen: coming back in starts a fresh line, not one across the gap.
    let painting = ChartDrawing(
      chart: draft!,
      colors: colors,
      construction: construction,
      cellSize: cellSize,
    )
    guard let hit = painting.cell(at: p) else {
      lastCell = nil
      return
    }
    // A fast drag jumps several cells between events: paint the whole line since the last one.
    let cells = lastCell.map { line(from: $0, to: hit) } ?? [hit]

    for c in cells {
      // Safe: both ends are inside the grid, so every cell on the line between them is too.
      switch window.brush.current {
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
        window.brush.current.apply(to: &cell)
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

  /// The stroke is over: the draft becomes the design's chart, as one undo step.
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

  private typealias Cell = ChartDrawing.Cell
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
  let document = KnitDocument()
  let window = WindowModel(document: document)

  ChartEditor(window: window)
    .frame(width: 800, height: 800)
}
