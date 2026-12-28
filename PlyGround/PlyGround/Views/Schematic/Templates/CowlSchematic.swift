//
//  CowlSchematic.swift
//  PlyGround
//
//  Created by Randy Conant on 12/13/26.
//
import PlyCore
import SwiftUI

/// The cowl, drawn flattened the way a tube lies on a table: half its circumference across,
/// its height up, cast-on at the bottom, with the garter borders shaded.
struct CowlSchematic: TemplateSchematic {
  let spec: CowlSpec
  let plan: CowlPlan

  /// Flattened: the tube's two layers lie on top of each other, so it's half as wide as it is around.
  var extentCm: CGSize { CGSize(width: plan.circumferenceCm / 2, height: plan.heightCm) }

  func draw(_ ctx: inout GraphicsContext, in r: CGRect, pen: SchematicPen) {
    ctx.fill(Path(r), with: SchematicPen.fabric)

    // borderRounds of totalRounds at the top and the bottom edge.
    let band = r.height * CGFloat(plan.borderRounds) / CGFloat(plan.totalRounds)
    ctx.fill(
      Path(CGRect(x: r.minX, y: r.minY, width: r.width, height: band)),
      with: SchematicPen.garter,
    )
    ctx.fill(
      Path(CGRect(x: r.minX, y: r.maxY - band, width: r.width, height: band)),
      with: SchematicPen.garter,
    )
    ctx.stroke(Path(r), with: SchematicPen.outline, lineWidth: 1)

    // The label gives the full circumference, so the flat width isn't mistaken for the size.
    pen.across(
      &ctx,
      r,
      pen.dimension(plan.circumferenceCm, target: spec.circumferenceCm, suffix: " around"),
    )
    pen.up(&ctx, r, pen.dimension(plan.heightCm, target: spec.heightCm))
  }

  func lines(pen: SchematicPen) -> [SummaryLine] {
    [
      SummaryLine(label: "Rounds", value: "\(plan.totalRounds)"),
      SummaryLine(label: "Repeats", value: "\(plan.repeatsAround) around × \(plan.repeatsUp) up"),
    ]
  }
}

#Preview {
  let spec = CowlSpec.standard
  let d = CowlSchematic(spec: spec, plan: try! spec.plan(body: Chart<Stitch>.seed, materials: .standard))
  let pen = SchematicPen(units: .metric)
  Canvas { ctx, size in d.draw(&ctx, in: pen.fit(size, extentCm: d.extentCm), pen: pen) }
    .frame(width: 380, height: 300)
}
