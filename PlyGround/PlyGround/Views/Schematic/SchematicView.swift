// SchematicView: the scarf's shape, dimensions and numbers. Step A7.
//
// Drawn lengthwise (cast-on at the left), with its numbers under it, for the left sidebar.
// Draws the scarf as it will really come out (the plan's size, after rounding to whole chart
// repeats), with the garter border shaded, and grey "asked" sizes when rounding moved them.
// All unit conversion goes through PlyCore's Units.
import PlyCore
import SwiftUI

struct SchematicView: View {
  let spec: ScarfSpec
  let plan: Result<ScarfPlan, DesignError>
  let units: Units

  /// Below about one stitch width (10 / 18 ≈ 0.56 cm at worsted, from Gauge.stitchWidthCm),
  /// the gap between asked and knitted size isn't worth pointing out.
  private static let showTargetOver = 0.5  // cm
  private static let pad: CGFloat = 16
  /// Space right of the shape (width label) and below it (length label).
  private static let labelRoom = CGSize(width: 90, height: 40)
  private static let tick: CGFloat = 5

  var body: some View {
    switch plan {
    case .success(let plan):
      VStack(alignment: .leading, spacing: 12) {
        Canvas { ctx, size in
          drawShape(&ctx, size: size, plan: plan)
        }
        numbers(plan)
          .fixedSize()
      }
      .padding()
    case .failure(let error):
      ContentUnavailableView(
        error.localizedDescription,
        systemImage: "exclamationmark.triangle")
    }
  }

  // MARK: drawing
  /// The largest rect with the scarf's proportions that leaves room for the labels.
  private func fit(_ size: CGSize, plan: ScarfPlan) -> CGRect {
    let room = CGSize(
      width: max(1, size.width - 2 * Self.pad - Self.labelRoom.width),
      height: max(1, size.height - 2 * Self.pad - Self.labelRoom.height))
    // Lengthwise: length runs across (x), width runs down (y).
    // points per cm, the same on both axes so the shape keeps its real proportions
    let scale = min(room.width / plan.lengthCm, room.height / plan.widthCm)
    let w = plan.lengthCm * scale
    let h = plan.widthCm * scale
    return CGRect(x: Self.pad, y: Self.pad + (room.height - h) / 2, width: w, height: h)
  }

  private func drawShape(_ ctx: inout GraphicsContext, size: CGSize, plan: ScarfPlan) {
    let r = fit(size, plan: plan)
    ctx.fill(Path(r), with: .color(.accentColor.opacity(0.12)))

    // Garter bands as fractions of the whole, from the same counts the pattern uses:
    // borderRows of totalRows at each end (left and right, since rows run across),
    // edgeStitches of castOn along each side (top and bottom).
    let border = r.width * CGFloat(plan.borderRows) / CGFloat(plan.totalRows)
    let edge = r.height * CGFloat(spec.edgeStitches) / CGFloat(plan.castOn)
    let garter = GraphicsContext.Shading.color(.accentColor.opacity(0.28))
    ctx.fill(Path(CGRect(x: r.minX, y: r.minY, width: border, height: r.height)), with: garter)
    ctx.fill(Path(CGRect(x: r.maxX - border, y: r.minY, width: border, height: r.height)), with: garter)
    ctx.fill(Path(CGRect(x: r.minX + border, y: r.minY, width: r.width - 2 * border, height: edge)), with: garter)
    ctx.fill(Path(CGRect(x: r.minX + border, y: r.maxY - edge, width: r.width - 2 * border, height: edge)), with: garter)
    ctx.stroke(Path(r), with: .color(.primary.opacity(0.6)), lineWidth: 1)

    // Length: a line under the shape, its label below the middle.
    let y = r.maxY + 10
    ctx.stroke(dimensionLine(from: CGPoint(x: r.minX, y: y), to: CGPoint(x: r.maxX, y: y)),
               with: .color(.secondary), lineWidth: 1)
    ctx.draw(dimension(plan.lengthCm, target: spec.lengthCm),
             at: CGPoint(x: r.midX, y: y + 4), anchor: .top)

    // Width: a line right of the shape, its label beside the middle.
    let x = r.maxX + 10
    ctx.stroke(dimensionLine(from: CGPoint(x: x, y: r.minY), to: CGPoint(x: x, y: r.maxY)),
               with: .color(.secondary), lineWidth: 1)
    ctx.draw(dimension(plan.widthCm, target: spec.widthCm),
             at: CGPoint(x: x + 6, y: r.midY), anchor: .leading)
  }

  /// A straight line with a short tick across each end.
  private func dimensionLine(from a: CGPoint, to b: CGPoint) -> Path {
    var p = Path()
    p.move(to: a)
    p.addLine(to: b)
    let across = a.x == b.x ? CGSize(width: Self.tick, height: 0) : CGSize(width: 0, height: Self.tick)
    for end in [a, b] {
      p.move(to: CGPoint(x: end.x - across.width, y: end.y - across.height))
      p.addLine(to: CGPoint(x: end.x + across.width, y: end.y + across.height))
    }
    return p
  }

  /// "20.3 cm", with "(asked 20 cm)" in grey under it when rounding moved the size.
  private func dimension(_ knitCm: Double, target targetCm: Double) -> Text {
    let knit = Text(length(knitCm)).font(.callout.monospacedDigit())
    guard abs(knitCm - targetCm) > Self.showTargetOver else { return knit }
    return Text("\(knit)\n\(Text("asked \(length(targetCm))").foregroundStyle(.secondary).font(.caption))")
  }

  /// A cm value in the current units, 1 decimal.
  private func length(_ cm: Double) -> String {
    "\(units.show(cm).formatted(.number.precision(.fractionLength(0...1)))) \(units.lengthLabel)"
  }

  // MARK: numbers

  private func numbers(_ plan: ScarfPlan) -> some View {
    Grid(alignment: .leading, horizontalSpacing: 16, verticalSpacing: 4) {
      row("Cast on", "\(plan.castOn) sts")
      row("Rows", "\(plan.totalRows)")
      row("Repeats", "\(plan.repeatsAcross) across × \(plan.repeatsUp) up")
      // Rounded up: better a little yarn left over than a few meters short.
      row("Yarn", "\(Int(units.showYarn(plan.meters).rounded(.up))) \(units.yarnLabel)")
      row("Skeins", "\(plan.skeins)")
    }
    .font(.callout.monospacedDigit())
  }

  private func row(_ label: String, _ value: String) -> some View {
    GridRow {
      Text(label).foregroundStyle(.secondary)
      Text(value)
    }
  }
}

#Preview {
  let design = Design()
  SchematicView(spec: design.spec, plan: design.derive().plan, units: .metric)
    .frame(width: 380, height: 320)
}
