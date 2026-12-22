// PatternWriter+Scarf: the whole flat scarf as written instructions. Step P7, moved here in M2.

extension PatternWriter {
  /// The whole scarf, line by line: cast on, border, the chart's set-up rows, its box rows once and the
  /// repeat, its finishing rows, border, bind off. Rows are numbered from 1.
  public static func scarf(
    spec: ScarfSpec,
    plan: ScarfPlan,
    chart: Chart<some ChartCell>,
  ) -> [String] {
    let b = plan.borderRows
    var lines = ["Cast on \(plan.castOn) sts."]

    if b > 0 { lines.append("Rows 1–\(b): knit.") }  // en dash
    lines += chartLines(chart, firstLabel: b + 1, passes: plan.repeatsUp, construction: .flat) {
      r, label in
      row(r, of: chart, label: label, edgeStitches: spec.edgeStitches)
    }
    if b > 0 { lines.append("Rows \(b + plan.bodyRows + 1)–\(plan.totalRows): knit.") }

    lines.append("Bind off all sts knitwise.")
    return lines
  }
}
