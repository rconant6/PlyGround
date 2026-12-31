import PlyCore
import SwiftUI

/// The piece's shape, dimensions and numbers, for the left sidebar.
///
/// Picks the template's drawing, fits it, and shows the numbers under it. Each template's drawing
/// lives in Templates/; the marks they share are the SchematicPen.
struct SchematicView: View {
  /// The asked sizes live in the template; the plan has the knitted ones.
  let design: Design
  let plan: Result<Plan, DesignError>
  let yarn: [YarnUse]  // derived.yarn, one per palette color
  let misses: [SizeMiss]  // derived.misses
  let units: Units

  var body: some View {
    switch plan {
    case .failure(let error):
      ContentUnavailableView(
        "Can't size this",
        systemImage: "exclamationmark.triangle",
        description: Text(error.errorDescription ?? ""),
      )
    case .success(let plan):
      let pen = SchematicPen(units: units)
      let drawing = drawing(for: plan)
      VStack(alignment: .leading, spacing: 12) {
        if let drawing {
          Canvas { ctx, size in
            drawing.draw(&ctx, in: pen.fit(size, extentCm: drawing.extentCm), pen: pen)
          }
          // Without a floor the numbers take the height and a shape that's limited by height
          // (the shawl's triangle) shrinks to a sliver.
          .frame(minHeight: 180)
        }
        numbers(castOn(plan) + (drawing?.lines(pen: pen) ?? []) + yarnLines())
          .fixedSize()
        ProblemList(title: "Not the size you asked for", problems: misses.map { $0.message(units: units) })
      }
      .padding()
    }
  }

  /// The one place the template and the plan meet. Switching on the pair states that they must
  /// agree. An existential is fine here: one call per redraw. (PlyCore's derive<S> is generic
  /// because it needs S.Planned.)
  private func drawing(for plan: Plan) -> (any TemplateSchematic)? {
    switch (design.template, plan) {
    case (.scarf(let s), .scarf(let p)): ScarfSchematic(spec: s, plan: p)
    case (.cowl(let s), .cowl(let p)): CowlSchematic(spec: s, plan: p)
    case (.hat(let s), .hat(let p)): HatSchematic(spec: s, plan: p)
    case (.shawl(let s), .shawl(let p)): ShawlSchematic(spec: s, plan: p)
    default: nil  // a template and a plan of different kinds can't come out of derive(): draw nothing
    }
  }

  // MARK: numbers

  private func castOn(_ plan: Plan) -> [SummaryLine] {
    [SummaryLine(label: "Cast on", value: "\(plan.castOn) sts")]
  }

  /// One color used: "Yarn" and "Skeins" as before. More: one line per color used, "B Navy · 80 m · 1 skein".
  private func yarnLines() -> [SummaryLine] {
    let used = yarn.indices.filter { yarn[$0].stitches > 0 }
    // Rounded up: better a little yarn left over than a few meters short.
    func meters(_ i: Int) -> Int { Int(units.showYarn(yarn[i].meters).rounded(.up)) }

    if used.count <= 1, let i = used.first ?? yarn.indices.first {
      return [
        SummaryLine(label: "Yarn", value: "\(meters(i)) \(units.yarnLabel)"),
        SummaryLine(label: "Skeins", value: "\(yarn[i].skeins)"),
      ]
    }
    // Each label starts with its color's letter, so they stay unique for the grid's id.
    return used.map { i in
      let skeins = yarn[i].skeins
      return SummaryLine(
        label: "\(PatternWriter.letter(i)) \(design.materials.colors[i].name)",
        value: "\(meters(i)) \(units.yarnLabel) · \(skeins) skein\(skeins == 1 ? "" : "s")",
      )
    }
  }

  /// The lines as two columns, label and value.
  private func numbers(_ lines: [SummaryLine]) -> some View {
    Grid(alignment: .leading, horizontalSpacing: 16, verticalSpacing: 4) {
      ForEach(lines, id: \.label) { line in
        GridRow {
          Text(line.label).foregroundStyle(.secondary)
          Text(line.value)
        }
      }
    }
    .font(.callout.monospacedDigit())
  }
}

#Preview {
  HStack {
    ForEach(Template.Kind.allCases, id: \.self) { kind in
      let design = Design(template: .standard(kind))
      let derived = design.derive()
      SchematicView(
        design: design,
        plan: derived.plan,
        yarn: derived.yarn,
        misses: derived.misses,
        units: .metric,
      )
        .frame(width: 340, height: 420)
    }
  }
}
