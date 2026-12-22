//
//  Fabric+Cowl.swift
//  PlyKit
//
//  Created by Randy Conant on 12/13/26.
//

extension Fabric {
  /// The whole cowl, first round first: garter rounds (knit, purl, knit…), the chart's body, garter rounds.
  /// Every round is RS, so a purl round shows as bumps; no rsFace needed.
  public static func cowl(
    spec: CowlSpec,
    plan: CowlPlan,
    chart: Chart<some ChartCell>,
    gauge: Gauge,
  ) -> Fabric {
    let b = plan.borderRounds
    let n = plan.totalRounds

    func garter(_ k: Int) -> [ColorStitch] {
      inMain(
        Array(
          repeating: (k.isMultiple(of: 2) ? Stitch.knit : Stitch.purl),
          count: plan.castOn,
        )
      )
    }

    let rows = (0..<n).map { i in
      if i < b {
        garter(i)
      } else if i >= n - b {
        garter(i - (n - b))
      } else {
        chartRow(
          chart.chartRow(forBodyRow: i - b, passes: plan.repeatsUp).row,
          of: chart,
          repeats: plan.repeatsAround,
        )
      }
    }

    return Fabric(rows: rows, gauge: gauge)
  }
}
