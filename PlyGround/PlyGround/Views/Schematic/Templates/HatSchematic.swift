//
//  HatSchematic.swift
//  PlyGround
//
//  Created by Randy Conant on 12/13/26.
//
import PlyCore
import SwiftUI

/// The hat, drawn flattened: a rectangle for the brim and body, a trapezoid for the crown.
/// A straight-sided trapezoid is how hat schematics are usually drawn; the real crown is rounder,
/// but the drawing only needs to show the proportions.
struct HatSchematic: TemplateSchematic {
  let spec: HatSpec
  let plan: HatPlan

  /// Flattened: half the circumference across, the full height (brim edge to crown top) up.
  var extentCm: CGSize { CGSize(width: plan.circumferenceCm / 2, height: plan.heightCm) }

  func draw(_ ctx: inout GraphicsContext, in frame: CGRect, pen: SchematicPen) {
    // points per cm, the same on both axes: fit() kept the aspect
    let scale = frame.width / (plan.circumferenceCm / 2)
    let crownH = plan.crownCm * scale
    // The crown narrows to the last few stitches: nearly a point.
    let topW = frame.width * Double(plan.crown.endStitches) / Double(plan.castOn)

    let body = CGRect(
      x: frame.minX,
      y: frame.minY + crownH,
      width: frame.width,
      height: frame.height - crownH,
    )
    var crown = Path()
    crown.move(to: CGPoint(x: frame.minX, y: body.minY))
    crown.addLine(to: CGPoint(x: frame.maxX, y: body.minY))
    crown.addLine(to: CGPoint(x: frame.midX + topW / 2, y: frame.minY))
    crown.addLine(to: CGPoint(x: frame.midX - topW / 2, y: frame.minY))
    crown.closeSubpath()
    // brimRounds of totalRounds, at the bottom of the body
    let brimH = frame.height * CGFloat(plan.brimRounds) / CGFloat(plan.totalRounds)
    let brim = CGRect(x: body.minX, y: body.maxY - brimH, width: body.width, height: brimH)

    ctx.fill(Path(body), with: SchematicPen.fabric)
    ctx.fill(crown, with: SchematicPen.fabric)
    ctx.fill(Path(brim), with: SchematicPen.rib)
    ctx.stroke(Path(body), with: SchematicPen.outline, lineWidth: 1)
    ctx.stroke(crown, with: SchematicPen.outline, lineWidth: 1)
    ctx.stroke(Path(brim), with: SchematicPen.outline, lineWidth: 1)

    // Around: under the brim edge, against the size asked for (head plus ease).
    pen.across(
      &ctx,
      frame,
      pen.dimension(plan.circumferenceCm, target: spec.targetCm, suffix: " around"),
    )
    // Height on the right, with a second tick where the crown starts.
    pen.up(&ctx, frame, pen.dimension(plan.heightCm, target: spec.heightCm))
    let x = frame.maxX + 10
    var tick = Path()
    tick.move(to: CGPoint(x: x - SchematicPen.tick, y: body.minY))
    tick.addLine(to: CGPoint(x: x + SchematicPen.tick, y: body.minY))
    ctx.stroke(tick, with: .color(.secondary), lineWidth: 1)
  }

  func lines(pen: SchematicPen) -> [SummaryLine] {
    var lines = [
      SummaryLine(label: "Rounds", value: "\(plan.totalRounds)"),
      SummaryLine(label: "Repeats", value: "\(plan.repeatsAround) around × \(plan.repeatsUp) up"),
      SummaryLine(
        label: "Crown",
        value:
          "\(plan.crown.sections) sections, \(plan.crown.rounds) rnds, \(pen.length(plan.crownCm))",
      ),
    ]
    if let setup = plan.crown.setup {
      lines.append(SummaryLine(label: "Setup", value: "\(setup.from) → \(setup.to) sts"))
    }
    return lines
  }
}

#Preview {
  let spec = HatSpec.standard
  let d = HatSchematic(
    spec: spec,
    plan: try! spec.plan(body: Chart<Stitch>.seed, materials: .standard),
  )
  let pen = SchematicPen(units: .metric)
  Canvas { ctx, size in d.draw(&ctx, in: pen.fit(size, extentCm: d.extentCm), pen: pen) }
    .frame(width: 380, height: 320)
}
