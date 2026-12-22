//
//  Fabric+Scarf.swift
//  PlyKit
//
//  Created by Randy Conant on 12/13/26.
//

extension Fabric {
  /// The whole flat scarf, cast-on row first: garter border, then the body (garter edges around the
  /// chart's repeats), then garter border. Garter is knit every row, so its face follows the row's side.
  public static func scarf(
    spec: ScarfSpec,
    plan: ScarfPlan,
    chart: Chart<some ChartCell>,
    gauge: Gauge,
  ) -> Fabric {
    let e = spec.edgeStitches

    let rows = (0..<plan.totalRows).map { r -> [ColorStitch] in
      let face = Side(row: r).rsFace(ofWorked: .knit)  // garter: knit every row → V on RS rows, bump on WS rows
      let edge = inMain(Array(repeating: face, count: e))  // borders and edges are knit in A

      return switch plan.row(at: r) {
      case .border: inMain(Array(repeating: face, count: plan.castOn))
      case .body(let i):
        // which chart row body row i is: set-up, a pass of the box, or finishing
        edge + chartRow(chart.chartRow(forBodyRow: i, passes: plan.repeatsUp).row, of: chart,
          repeats: plan.repeatsAcross) + edge
      }
    }

    return Fabric(rows: rows, gauge: gauge)
  }
}
