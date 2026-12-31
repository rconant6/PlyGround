import PlyCore
import SwiftUI

/// Knitting mode. The row to knit next, its side, its instruction and the stitches after it,
/// which time through the repeat it is, and the chart with that row outlined. Next and back by button
/// or key. Progress goes to the ProgressStore, never into the design.
struct KnitPane: View {
  @Bindable var window: WindowModel
  private var document: KnitDocument {
    window.document
  }

  @AppStorage(.instructionSize) private var instructionSize
  @AppStorage(.keepAwake) private var keepAwake

  @Environment(ProgressStore.self) private var store
  @Environment(\.scenePhase) private var scenePhase

  @FocusState private var focused: Bool

  var body: some View {
    Group {
      if let guide = document.derived.guide, guide.count > 0 {
        knitting(guide)
      } else {
        ContentUnavailableView(
          "Can't knit this yet",
          systemImage: "exclamationmark.triangle",
          description: Text(failure ?? "The design has no rows to knit."),
        )
      }
    }
  }

  /// Why the design can't be sized, or nil when it can.
  private var failure: String? {
    if case .failure(let error) = document.derived.plan { return error.errorDescription }
    return nil
  }

  /// The pane for a design that can be knit: the row's card, the chart, and the buttons along the bottom.
  private func knitting(_ guide: KnitGuide) -> some View {
    let progress = store.progress(for: document.design.id).clamped(to: guide)
    let lines = document.derived.lines

    return VStack(spacing: 16) {
      ProblemList(
        title: PatternText.warning,
        problems: ChartIssue.messages(document.derived.blocking),
      )
      .frame(maxWidth: 720)
      VStack(spacing: 12) {
        if let row = guide.row(progress.row) {
          header(row, of: guide)
          if progress.row == 1 { notes(guide.lead, in: lines, title: "Before row 1") }
          instruction(row, lines: lines)
        } else {
          finished(guide, lines: lines)
        }
      }
      .padding(20)
      .frame(maxWidth: 720)
      .background(.background.secondary, in: .rect(cornerRadius: 12))

      chart(row: guide.row(progress.row))
    }
    .padding()
    .frame(maxWidth: .infinity, maxHeight: .infinity, alignment: .top)
    // Pinned to the bottom: under the instruction they'd move with its length, and a quick second tap
    // on Next Row would miss.
    .safeAreaInset(edge: .bottom, spacing: 0) {
      controls(progress, guide)
        .padding(12)
        .frame(maxWidth: .infinity)
        .background(.bar)
    }
    // The keys work wherever the pane has focus: → or space for the next row, ← to go back.
    .focusable()
    .focused($focused)
    .focusEffectDisabled()
    .onKeyPress(keys: [.rightArrow, .space, .leftArrow]) { press in
      step(press.key == .leftArrow ? -1 : 1)
      return .handled
    }
    .onAppear {
      focused = true
      store.refresh(document.design.id)  // the other device may have counted rows since
    }
    // Back in front, or the iPad awake again, with this tab already open.
    .onChange(of: scenePhase) { _, phase in
      if phase == .active { store.refresh(document.design.id) }
    }
    .keepsScreenAwake(keepAwake && !progress.isFinished(in: guide))
    .confirmationDialog("Start over from row 1?", isPresented: $window.confirmRestart) {
      Button("Start Over", role: .destructive) { store.save(progress.restarted(at: .now)) }
    } message: {
      Text("You're on row \(min(progress.row, guide.count)) of \(guide.count).")
    }
  }

  // MARK: parts

  /// "Row 37 of 120 · RS", and "Repeat 15 of 60" under it for a row of a repeated box.
  private func header(_ row: KnitRow, of guide: KnitGuide) -> some View {
    VStack(spacing: 4) {
      HStack(spacing: 10) {
        Text("Row \(row.number)").font(.largeTitle.bold().monospacedDigit())
        Text("of \(guide.count)").font(.title2).foregroundStyle(.secondary)
        if document.design.template.construction == .flat {
          // RS or WS: which face is toward her decides how the chart row reads.
          Text(row.side.label)
            .font(.headline)
            .padding(.horizontal, 8)
            .padding(.vertical, 2)
            .background(
              row.side == .rs ? Color.accentColor.opacity(0.2) : .gray.opacity(0.25),
              in: .capsule,
            )
        }
      }
      if let pass = row.pass, let passes = row.passes, passes > 1 {
        Text("Repeat \(pass) of \(passes)")
          .font(.headline.monospacedDigit())
          .foregroundStyle(.secondary)
      }
      ProgressView(value: Double(row.number - 1), total: Double(guide.count))
        .frame(maxWidth: 420)
    }
  }

  /// The line to work, large; on a later pass the repeat line under it; then the stitch count.
  private func instruction(_ row: KnitRow, lines: [PatternLine]) -> some View {
    VStack(spacing: 8) {
      Text(row.line.map { lines[$0].text } ?? "The pattern has no words for this row.")
        .font(instructionSize.font.monospaced())
        .multilineTextAlignment(.center)
        .textSelection(.enabled)
      if let k = row.repeatLine {
        Text(lines[k].text)
          .font(.callout)
          .foregroundStyle(.secondary)
          .multilineTextAlignment(.center)
      }
      Text("\(row.stitches) sts on the needle after this row")
        .font(.callout.monospacedDigit())
        .foregroundStyle(.secondary)
    }
  }

  /// Every row done: what's left to do, from the lines after the last row.
  private func finished(_ guide: KnitGuide, lines: [PatternLine]) -> some View {
    VStack(spacing: 8) {
      Label("All \(guide.count) rows done", systemImage: "checkmark.seal")
        .font(.largeTitle.bold())
      notes(guide.tail, in: lines, title: "To finish")
    }
  }

  /// Notes that cover no row (the cast-on, the bind-off), under a small heading.
  @ViewBuilder
  private func notes(_ indices: [Int], in lines: [PatternLine], title: String) -> some View {
    if !indices.isEmpty {
      VStack(spacing: 4) {
        Text(title).font(.caption).foregroundStyle(.secondary)
        ForEach(indices, id: \.self) { i in
          Text(lines[i].text)
            .font(.callout.monospaced())
            .multilineTextAlignment(.center)
        }
      }
    }
  }

  /// Back, Next Row and Start Over.
  private func controls(_ progress: KnitProgress, _ guide: KnitGuide) -> some View {
    HStack(spacing: 12) {
      Button {
        step(-1)
      } label: {
        Label("Back", systemImage: "chevron.left")
      }
      .disabled(progress.row <= 1)
      .help("Back a row (←)")

      Button {
        step(1)
      } label: {
        Label("Next Row", systemImage: "chevron.right")
          .frame(minWidth: 140)
      }
      .buttonStyle(.borderedProminent)
      .controlSize(.large)
      .disabled(progress.isFinished(in: guide))
      .help("Done with this row (→ or space)")

      Button("Start Over…") { window.confirmRestart = true }
        .disabled(progress.row <= 1)
    }
  }

  /// The chart, read-only, with the row being worked outlined. Border, brim and crown rows aren't
  /// chart rows: the chart shows without an outline and says so.
  private func chart(row: KnitRow?) -> some View {
    let drawing = ChartDrawing(
      chart: document.design.chart,
      colors: document.design.materials.colors,
      construction: document.design.template.construction,
    )
    return VStack(spacing: 6) {
      Text(caption(for: row))
        .font(.caption)
        .foregroundStyle(.secondary)
      ScrollView([.horizontal, .vertical]) {
        Canvas { ctx, _ in drawing.draw(&ctx, issues: document.derived.blocking, current: row?.chartRow) }
          .frame(width: drawing.size.width, height: drawing.size.height)
      }
    }
  }

  private func caption(for row: KnitRow?) -> String {
    guard let row else { return "The chart" }
    if let c = row.chartRow { return "Chart row \(c + 1)" }
    return "Not a chart row"
  }

  private func step(_ delta: Int) {
    store.step(delta, through: document)
  }
}
