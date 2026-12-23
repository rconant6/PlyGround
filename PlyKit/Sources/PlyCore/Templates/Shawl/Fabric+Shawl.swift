//
//  Fabric+Shawl.swift
//  PlyKit
//
//  Created by Randy Conant on 12/21/26.
//

extension Fabric {
  /// The whole shawl, cast-on row first. Each row as seen from the RS: edge, half, center, half, edge.
  public static func shawl(
    spec: ShawlSpec,
    plan: ShawlPlan,
    chart: Chart<some ChartCell>,
    gauge: Gauge,
  ) -> Fabric {
    let rows = (0..<plan.totalRows).map { i -> [ColorStitch] in
      // The side comes from the knitted row i, not the chart row: the chart row jumps back to the
      // box's bottom every pass, so with an odd box height it stops agreeing on RS/WS.
      let face = Side(row: i).rsFace(ofWorked: .knit)  // garter: knit every row → V on RS rows, bump on WS rows
      let edge = inMain(Array(repeating: face, count: spec.edgeStitches))  // edges are knit in A
      // The spine is stockinette: knit on RS rows, purled on WS rows, so it always shows a V (to confirm).
      let center = inMain([.knit])

      // Which chart row this is, and in which pass: each pass works the box more times per half.
      let (r, p) = chart.chartRow(forBodyRow: i, passes: plan.passes)
      // The chart shows the RS, so both halves read left to right the same: the lace isn't mirrored.
      let half = chartRow(r, of: chart, repeats: plan.repeats(inPass: p))

      return edge + half + center + half + edge
    }

    return Fabric(rows: rows, gauge: gauge)
  }
}
