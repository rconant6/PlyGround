// PatternWriter+Scarf: the whole flat scarf as written instructions. Step P7, moved here in M2.

extension PatternWriter {
  /// The whole scarf, line by line: cast on, border, the chart rows once,
  /// the repeat, border, bind off. Rows are numbered from 1.
  public static func scarf(
    spec: ScarfSpec,
    plan: ScarfPlan,
    chart: Chart<some ChartCell>,
  ) -> [String] {
    let b = plan.borderRows
    let h = plan.chartHeight
    var lines = ["Cast on \(plan.castOn) sts."]

    if b > 0 { lines.append("Rows 1–\(b): knit.") }  // en dash
    for r in 0..<h {
      lines.append(row(r, of: chart, label: b + r + 1, edgeStitches: spec.edgeStitches))
    }
    if plan.repeatsUp > 1 {
      lines.append("Repeat rows \(b + 1)–\(b + h) \(plan.repeatsUp - 1) more times.")
    }
    if b > 0 { lines.append("Rows \(b + h * plan.repeatsUp + 1)–\(plan.totalRows): knit.") }

    lines.append("Bind off all sts knitwise.")
    return lines
  }
}
