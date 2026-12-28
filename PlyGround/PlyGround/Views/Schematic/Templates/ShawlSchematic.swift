//
//  ShawlSchematic.swift
//  PlyGround
//
//  Created by Randy Conant on 12/22/26.
//
import PlyCore
import SwiftUI

/// The shawl, drawn blocked: a triangle with the top edge along the top, the point at the bottom,
/// and the spine (the center stitch) down the middle. As knitted it's narrower; blocking opens it.
struct ShawlSchematic: TemplateSchematic {
  let spec: ShawlSpec
  let plan: ShawlPlan

  /// The blocked triangle's box: the wingspan across, the spine down.
  var extentCm: CGSize { CGSize(width: plan.wingspanCm, height: plan.spineCm) }

  func draw(_ ctx: inout GraphicsContext, in r: CGRect, pen: SchematicPen) {
    var triangle = Path()
    triangle.move(to: CGPoint(x: r.minX, y: r.minY))
    triangle.addLine(to: CGPoint(x: r.maxX, y: r.minY))
    triangle.addLine(to: CGPoint(x: r.midX, y: r.maxY))
    triangle.closeSubpath()
    ctx.fill(triangle, with: SchematicPen.fabric)
    ctx.stroke(triangle, with: SchematicPen.outline, lineWidth: 1)

    // The spine: the center stitch, from the cast-on at the top down to the point.
    var spine = Path()
    spine.move(to: CGPoint(x: r.midX, y: r.minY))
    spine.addLine(to: CGPoint(x: r.midX, y: r.maxY))
    ctx.stroke(spine, with: SchematicPen.garter, lineWidth: 2)

    // The wingspan isn't asked for, only the depth, so it's its own target: no "asked" line.
    pen.across(&ctx, r, pen.dimension(plan.wingspanCm, target: plan.wingspanCm, suffix: " wingspan"))
    pen.up(&ctx, r, pen.dimension(plan.spineCm, target: spec.depthCm))
  }

  func lines(pen: SchematicPen) -> [SummaryLine] {
    [
      SummaryLine(label: "Rows", value: "\(plan.totalRows)"),
      SummaryLine(label: "Stitches at the end", value: "\(plan.finalStitches) sts"),
      SummaryLine(
        label: "Repeats",
        value: "1 to \(plan.repeats(inPass: plan.passes - 1)) each half",
      ),
    ]
  }
}

#Preview {
  let spec = ShawlSpec.standard
  let wedge = try! Chart<Stitch>(
    width: 4, height: 2,
    cells: [.yo, .knit, .knit, .yo, .knit, .knit, .knit, .knit],
    box: RepeatBox(cols: 1..<3, rows: 0..<2),
  )
  let d = ShawlSchematic(spec: spec, plan: try! spec.plan(body: wedge, materials: .standard))
  let pen = SchematicPen(units: .metric)
  Canvas { ctx, size in d.draw(&ctx, in: pen.fit(size, extentCm: d.extentCm), pen: pen) }
    .frame(width: 380, height: 300)
}
