//
//  ScarfSchematic.swift
//  PlyGround
//
//  Created by Randy Conant on 12/13/26.
//
// The scarf, drawn lengthwise (cast-on at the left), as it will really come out: the plan's size
// after rounding to whole chart repeats, with the garter border shaded. M1's drawShape.
import PlyCore
import SwiftUI

struct ScarfSchematic: TemplateSchematic {
  let spec: ScarfSpec
  let plan: ScarfPlan

  /// Lengthwise: length runs across (x), width runs down (y).
  var extentCm: CGSize { CGSize(width: plan.lengthCm, height: plan.widthCm) }

  func draw(_ ctx: inout GraphicsContext, in r: CGRect, pen: SchematicPen) {
    ctx.fill(Path(r), with: SchematicPen.fabric)

    // Garter bands as fractions of the whole, from the same counts the pattern uses:
    // borderRows of totalRows at each end (left and right, since rows run across),
    // edgeStitches of castOn along each side (top and bottom).
    let border = r.width * CGFloat(plan.borderRows) / CGFloat(plan.totalRows)
    let edge = r.height * CGFloat(spec.edgeStitches) / CGFloat(plan.castOn)
    let garter = SchematicPen.garter
    ctx.fill(Path(CGRect(x: r.minX, y: r.minY, width: border, height: r.height)), with: garter)
    ctx.fill(
      Path(CGRect(x: r.maxX - border, y: r.minY, width: border, height: r.height)),
      with: garter,
    )
    ctx.fill(
      Path(CGRect(x: r.minX + border, y: r.minY, width: r.width - 2 * border, height: edge)),
      with: garter,
    )
    ctx.fill(
      Path(
        CGRect(x: r.minX + border, y: r.maxY - edge, width: r.width - 2 * border, height: edge)
      ),
      with: garter,
    )
    ctx.stroke(Path(r), with: SchematicPen.outline, lineWidth: 1)

    pen.across(&ctx, r, pen.dimension(plan.lengthCm, target: spec.lengthCm))
    pen.up(&ctx, r, pen.dimension(plan.widthCm, target: spec.widthCm))
  }

  func lines(pen: SchematicPen) -> [SummaryLine] {
    [
      SummaryLine(label: "Rows", value: "\(plan.totalRows)"),
      SummaryLine(label: "Repeats", value: "\(plan.repeatsAcross) across × \(plan.repeatsUp) up"),
    ]
  }
}

#Preview {
  let spec = ScarfSpec.standard
  let d = ScarfSchematic(
    spec: spec,
    plan: try! spec.plan(body: Chart<Stitch>.seed, materials: .standard),
  )
  let pen = SchematicPen(units: .metric)
  Canvas { ctx, size in d.draw(&ctx, in: pen.fit(size, extentCm: d.extentCm), pen: pen) }
    .frame(width: 380, height: 240)
}
