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

  /// One chart row as written. `label` is the 1-based row number the knitter sees.
  /// Flat, it decides the side (odd labels are RS); in the round every row is RS.
  public static func row(
    _ r: Int,
    of chart: Chart<some ChartCell>,
    label: Int,
    edgeStitches e: Int,
    construction: Construction = .flat,
  ) -> String {
    let side = construction.side(ofRow: label - 1)
    // RS reads right to left. `reversed()` is a lazy view, so wrap it in Array to get [Stitch].
    // In the round every row is RS, so a round chart row is always reversed.
    let stitches = chart.row(r).map(\.stitch)
    let cells = side == .rs ? stitches.reversed() : stitches
    let body = runs(of: cells, on: side).map(\.text).joined(separator: ", ")

    switch construction {
    case .flat:
      // "Row 1 (RS):": the side matters, because the knitter turns the work each row.
      let head = "\(construction.rowWord) \(label) (\(side.label)):"
      // The edges are garter, so they're knit on both sides.
      return e > 0
        ? "\(head) k\(e), *\(body); rep from * to last \(e) sts, k\(e)."
        : "\(head) *\(body); rep from * to end."
    case .round:
      // "Rnd 7:": no side tag, the work is never turned. No edges either: a tube has none,
      // so the repeat runs all the way around and `e` is ignored.
      return "\(construction.rowWord) \(label): *\(body); rep from * around."
    }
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
