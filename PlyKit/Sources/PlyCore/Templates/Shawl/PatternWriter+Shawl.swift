//
//  PatternWriter+Shawl.swift
//  PlyKit
//
//  Created by Randy Conant on 12/21/26.
//

extension PatternWriter {
  /// The whole shawl: cast on and place markers, every chart row once, the repeat, finishing, bind off.
  public static func shawl(spec: ShawlSpec, plan: ShawlPlan, chart: Chart<some ChartCell>)
    -> [PatternLine]
  {
    // The cast-on is edge, half, center, half, edge, so the center stitch is the middle one (1-based).
    // A plain cast-on stands in for the usual garter tab (to confirm).
    let center = plan.castOn / 2 + 1
    var lines: [PatternLine] = [
      .note("Cast on \(plan.castOn) sts. Place a marker each side of st \(center), the center stitch.")
    ]

    // Each pass of the box holds `added` more repeats per half than the last, so the repeat line
    // says so (to confirm).
    let times = plan.added == 1 ? "time" : "times"
    let note = "Each time, work the * repeat \(plan.added) more \(times) in each half."
    lines += chartLines(
      chart,
      firstLabel: 1,
      passes: plan.passes,
      construction: .flat,
      repeatNote: note,
    ) { r, label in
      shawlRow(r, of: chart, label: label, edgeStitches: spec.edgeStitches)
    }

    // Loosely: a lace edge has to stretch open when it's blocked (to confirm).
    lines.append(.note("\(plan.finalStitches) sts. Bind off loosely."))

    return lines
  }

  /// One shawl row: "Row 1 (RS): k2, yo, *k2; rep from * to m, yo, sm, k1, sm, yo, *k2; rep from * to last 2 sts, yo, k2."
  static func shawlRow(_ r: Int, of chart: Chart<some ChartCell>, label: Int, edgeStitches e: Int)
    -> String
  {
    let side = Construction.flat.side(ofRow: label - 1)
    // As in row(): a row with any color but A tags every run, the edges and the center included.
    let colored = chart.units(inRow: r).contains { $0.stitch != .noStitch && $0.color != 0 }
    let inA = colored ? " A" : ""
    let edge = e == 0 ? "" : "k\(e)\(inA)"  // garter edges: knit on both sides

    // The same chart row twice; only where the garter edge sits differs. On a WS row the halves come
    // in the other order, but they're the same chart row, so the line has the same shape.
    let first = rowParts(
      r,
      of: chart,
      side: side,
      colored: colored,
      lead: edge,
      trail: "",
      trailStitches: 0,
    )
    let second = rowParts(
      r,
      of: chart,
      side: side,
      colored: colored,
      lead: "",
      trail: edge,
      trailStitches: e,
    )

    // The first half's repeat runs up to the marker; the second's to the end of the row.
    let toMarker = first.afterStitches == 0 ? "to m" : "to \(first.afterStitches) sts before m"
    let toEnd = second.afterStitches == 0 ? "to end" : "to last \(second.afterStitches) sts"
    // The spine is stockinette: knit on RS rows, purled on WS rows (to confirm).
    let centerStitch = (side == .rs ? "k1" : "p1") + inA

    let parts = [
      first.before, "*\(first.body); rep from * \(toMarker)", first.after,
      "sm", centerStitch, "sm",
      second.before, "*\(second.body); rep from * \(toEnd)", second.after,
    ]
    let body = parts.filter { !$0.isEmpty }.joined(separator: ", ")
    return "Row \(label) (\(side.label)): \(body)."
  }
}
