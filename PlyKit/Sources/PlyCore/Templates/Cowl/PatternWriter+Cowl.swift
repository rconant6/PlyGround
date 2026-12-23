//
//  PatternWriter+Cowl.swift
//  PlyKit
//
//  Created by Randy Conant on 12/12/26.
//

extension PatternWriter {
  /// The whole cowl, line by line: cast on and join, garter border, the chart rounds and repeat,
  /// garter border, bind off. Rounds are numbered from 1.
  public static func cowl(
    spec: CowlSpec,
    plan: CowlPlan,
    chart: Chart<some ChartCell>,
  ) -> [PatternLine] {
    let b = plan.borderRounds
    var lines = castOnAndJoin(plan.castOn).map(PatternLine.note)

    if b > 0 { lines.append(PatternLine(garterRounds(1, b), rows: 1...b)) }
    lines += chartRounds(chart, from: b + 1, repeatsUp: plan.repeatsUp)
    if b > 0 {
      let top = plan.totalRounds - b + 1
      lines.append(PatternLine(garterRounds(top, plan.totalRounds), rows: top...plan.totalRounds))
    }

    // Loosely: a tight bind-off won't stretch over the head like the rest of the tube.
    lines.append(.note("Bind off loosely."))
    return lines
  }
}
