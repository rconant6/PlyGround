// PatternWriter: chart rows as written instructions, shared by every template. Step P7.
// Each template's whole pattern is an extension in its own folder: Templates/<Name>/PatternWriter+<Name>.swift.

///  Charts and plans as written instructions
///  TODO: update working for knitter preference
public enum PatternWriter {
  struct Run: Hashable {
    let abbreviation: String
    var count: Int
    // "k3", "p1", "yo", "[k2tog] 2 times"
    var text: String {
      switch (abbreviation, count) {
      case ("k", _), ("p", _): "\(abbreviation)\(count)"
      case (_, 1): abbreviation
      default: "[\(abbreviation)] \(count) times"
      }
    }
  }

  /// One chart row as written. `label` is the 1-based row number the knitter sees,
  /// and it decides the side: odd labels are RS.
  public static func row(_ r: Int, of chart: Chart, label: Int,
  edgeStitches e: Int, construction: Construction = .flat) -> String {
    let side = Side(row: label - 1)
    // RS reads right to left. `reversed()` is a lazy view, so wrap it in Array to get [Stitch].
    let cells = side == .rs ? Array(chart.row(r).reversed()) : Array(chart.row(r))
    let body = runs(of: cells, on: side).map(\.text).joined(separator: ", ")
    let head = "Row \(label) (\(side.label)):"
    // The edges are garter, so they're knit on both sides.
    return e > 0
      ? "\(head) k\(e), *\(body); rep from * to last \(e) sts, k\(e)."
      : "\(head) *\(body); rep from * to end."
  }

  static func runs(of cells: [Stitch], on side: Side) -> [Run] {
    var runs: [Run] = []

    for cell in cells {
      if cell == .noStitch { continue }
      let abbr = cell.abbreviation(on: side)
      if runs.last?.abbreviation == abbr {
        runs[runs.count - 1].count += 1
      } else {
        runs.append(Run(abbreviation: abbr, count: 1))
      }
    }
    return runs
  }
}
