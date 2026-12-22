//
//  Fabric+Hat.swift
//  PlyKit
//
//  Created by Randy Conant on 12/13/26.
//

extension Fabric {
  /// The whole hat, first round first: the rib brim, the chart body, then the crown's rounds, narrowing.
  public static func hat(
    spec: HatSpec,
    plan: HatPlan,
    chart: Chart<some ChartCell>,
    gauge: Gauge,
  ) -> Fabric {
    var rows: [[ColorStitch]] = []

    // no brim, no rib: the cast-on needn't be a multiple of the rib then
    if plan.brimRounds > 0 {
      let brim = inMain(seenFromRS(round: spec.rib.worked(count: plan.castOn)))
      rows += Array(repeating: brim, count: plan.brimRounds)
    }

    rows += (0..<plan.bodyRounds).map {
      chartRow(
        chart.chartRow(forBodyRow: $0, passes: plan.repeatsUp).row,
        of: chart,
        repeats: plan.repeatsAround,
      )
    }
    rows += plan.crown.workedRounds.map { inMain(seenFromRS(round: $0)) }

    return Fabric(rows: rows, gauge: gauge)
  }
}

extension HatPlan.Crown {  // serves only this file
  /// Each crown round's stitches in worked order, in step with PatternWriter.crownLines:
  /// the setup round if any, then decrease and plain rounds alternating, with no plain round after the last.
  fileprivate var workedRounds: [[Stitch]] {
    var out: [[Stitch]] = []

    // the even decrease down to a multiple of sections
    if let setup {
      out.append(setup.worked)
    }

    // j = stitches per section after this round
    for j in stride(from: perSection - 1, through: 1, by: -1) {
      // "*k(j−1), k2tog; rep from * around"
      let knits = Array(repeating: Stitch.knit, count: j - 1)
      out.append(Array(repeating: knits + [.k2tog], count: sections).flatMap { $0 })
      // the plain round
      if j > 1 { out.append(Array(repeating: .knit, count: sections * j)) }
    }

    return out
  }
}
