// PatternWriter: chart rows as written instructions, shared by every template. Step P7.
// Each template's whole pattern is an extension in its own folder: Templates/<Name>/PatternWriter+<Name>.swift.

///  Charts and plans as written instructions
///  TODO: update working for knitter preference
public enum PatternWriter {
  struct Run: Hashable {
    let abbreviation: String
    let color: Int?  // nil when the row isn't written in colors
    var count: Int
    // "k3", "p1", "yo", "[k2tog] 2 times"
    var text: String {
      let tag = color.map { " " + PatternWriter.letter($0) } ?? ""

      return switch (abbreviation, count) {
      case ("k", _), ("p", _): "\(abbreviation)\(count)\(tag)"
      case (_, 1): "\(abbreviation)\(tag)"
      default: "[\(abbreviation)\(tag)] \(count) times"
      }
    }
  }

  /// One chart row as written. A row that's all A reads as before; any other color tags every run, and the
  /// flat edges, with its letter.
  public static func row(
    _ r: Int,
    of chart: Chart<some ChartCell>,
    label: Int,
    edgeStitches e: Int,
    construction: Construction = .flat,
  ) -> String {
    let side = construction.side(ofRow: label - 1)
    // RS reads right to left. `reversed()` is a lazy view, so wrap it in Array to get [StitchUnit].
    // In the round every row is RS, so a round chart row is always reversed.
    let us = chart.units(inRow: r)
    let colored = us.contains { $0.stitch != .noStitch && $0.color != 0 }
    let ordered = side == .rs ? Array(us.reversed()) : us
    let body = runs(of: ordered, on: side, colored: colored).map(\.text).joined(separator: ", ")
    let edge = colored ? "k\(e) A" : "k\(e)"

    switch construction {
    case .flat:
      // "Row 1 (RS):": the side matters, because the knitter turns the work each row.
      let head = "\(construction.rowWord) \(label) (\(side.label)):"
      // The edges are garter, so they're knit on both sides.
      return e > 0
        ? "\(head) \(edge), *\(body); rep from * to last \(e) sts, \(edge)."
        : "\(head) *\(body); rep from * to end."
    case .round:
      // "Rnd 7:": no side tag, the work is never turned. No edges either: a tube has none,
      // so the repeat runs all the way around and `e` is ignored.
      return "\(construction.rowWord) \(label): *\(body); rep from * around."
    }
  }

  /// Neighbouring units with the same abbreviation and color merge into one run, in the order they're
  /// worked. A broken cable cell is written as a knit. `colored` false drops colors.
  static func runs(of units: [StitchUnit], on side: Side, colored: Bool) -> [Run] {
    var runs: [Run] = []

    for unit in units where unit.stitch != .noStitch {
      let abbr = unit.broken ? "k" : unit.stitch.abbreviation(on: side)
      let color = colored ? unit.color : nil  // a cable takes its first cell's color

      if runs.last?.abbreviation == abbr, runs.last?.color == color {
        runs[runs.count - 1].count += 1
      } else {
        runs.append(Run(abbreviation: abbr, color: color, count: 1))
      }
    }
    return runs
  }
}
