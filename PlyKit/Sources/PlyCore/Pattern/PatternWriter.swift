// PatternWriter: chart rows as written instructions, shared by every template.
// Each template's whole pattern is an extension in its own folder: Templates/<Name>/PatternWriter+<Name>.swift.

/// Charts and plans as written instructions.
/// TODO: update wording for knitter preference
public enum PatternWriter {
  /// Neighbouring stitches written as one: the same abbreviation in the same color, `count` times.
  struct Run: Hashable {
    let abbreviation: String
    let color: Int?  // nil when the row isn't written in colors
    var count: Int
    /// "k3", "p1", "yo", "[k2tog] 2 times", with the color's letter when there is one: "k3 B".
    var text: String {
      let tag = color.map { " " + PatternWriter.letter($0) } ?? ""

      return switch (abbreviation, count) {
      case ("k", _), ("p", _): "\(abbreviation)\(count)\(tag)"
      case (_, 1): "\(abbreviation)\(tag)"
      default: "[\(abbreviation)\(tag)] \(count) times"
      }
    }
  }

  /// One chart row as written, numbered `label` (from 1), which also decides its side. A row that's all A
  /// reads as before; any other color tags every run, and the flat edges, with its letter.
  public static func row(
    _ r: Int,
    of chart: Chart<some ChartCell>,
    label: Int,
    edgeStitches e: Int,
    construction: Construction = .flat,
  ) -> String {
    let side = construction.side(ofRow: label - 1)
    let colored = chart.units(inRow: r).contains { $0.stitch != .noStitch && $0.color != 0 }
    // The edges are garter, so they're knit on both sides. No edges: nothing before or after the *.
    let edge = e == 0 ? "" : colored ? "k\(e) A" : "k\(e)"

    let parts = rowParts(
      r,
      of: chart,
      side: side,
      colored: colored,
      lead: edge,
      trail: edge,
      trailStitches: e,
    )
    switch construction {
    case .flat:
      // "Row 1 (RS):": the side matters, because the knitter turns the work each row.
      let head = "\(construction.rowWord) \(label) (\(side.label)):"
      let tail =
        parts.afterStitches > 0
        ? "rep from * to last \(parts.afterStitches) sts" : "rep from * to end"
      let before = parts.before.isEmpty ? "" : "\(parts.before), "
      let after = parts.after.isEmpty ? "" : ", \(parts.after)"
      return "\(head) \(before)*\(parts.body); \(tail)\(after)."
    case .round:
      // "Rnd 7:": no side tag, the work is never turned. No edges either: a tube has none,
      // so the repeat runs all the way around and `e` is ignored. The box spans every column.
      return "\(construction.rowWord) \(label): *\(parts.body); rep from * around."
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

extension PatternWriter {
  /// A row's words in the order they're worked, around the repeat: `before` and `after` are the edge
  /// regions (template edges included), `body` the box. afterStitches is what `after` consumes: the
  /// "to last n sts" count.
  struct RowParts: Hashable {
    let before: String  // "" when there's nothing before the *
    let body: String
    let after: String  // "" when there's nothing after the repeat
    let afterStitches: Int
  }

  /// Row r's words on `side`. `lead` and `trail` are the template's own edges, already worded, and
  /// `trailStitches` is how many stitches `trail` takes.
  static func rowParts(
    _ r: Int,
    of chart: Chart<some ChartCell>,
    side: Side,
    colored: Bool,
    lead: String,
    trail: String,
    trailStitches: Int,
  ) -> RowParts {
    let (left, box, right) = chart.regions
    let leftUnits = chart.units(inRow: r, cols: left)
    let repeatedUnits = chart.units(inRow: r, cols: box)
    let rightUnits = chart.units(inRow: r, cols: right)

    // RS reads right to left, so each region's units are reversed and the right edge comes first.
    let (first, last) =
      side == .rs ? (rightUnits.reversed(), leftUnits.reversed()) : (leftUnits, rightUnits)
    let body = side == .rs ? Array(repeatedUnits.reversed()) : repeatedUnits

    let textFirst = runs(of: first, on: side, colored: colored).map(\.text).joined(separator: ", ")
    let textRepeated = runs(of: body, on: side, colored: colored).map(\.text).joined(
      separator: ", "
    )
    let textLast = runs(of: last, on: side, colored: colored).map(\.text).joined(separator: ", ")

    return RowParts(
      before: [lead, textFirst].filter { !$0.isEmpty }.joined(separator: ", "),
      body: textRepeated,
      after: [textLast, trail].filter { !$0.isEmpty }.joined(separator: ", "),
      afterStitches: chart.consumed(inRow: r, cols: side == .rs ? left : right) + trailStitches,
    )
  }
  /// The set-up and box rows once each, then the repeat line when there's more than one pass, then the
  /// finishing rows. `line` words one row from its chart row and its label. Each line
  /// carries the row it covers and the chart row it writes; the repeat line carries the rows it adds and
  /// the box rows it repeats.
  static func chartLines(
    _ chart: Chart<some ChartCell>,
    firstLabel: Int,
    passes: Int,
    construction: Construction,
    repeatNote: String? = nil,
    line: (Int, Int) -> String,
  ) -> [PatternLine] {
    var res = [PatternLine]()
    var label = firstLabel

    // One chart row worked once: its line covers its own row.
    func once(_ r: Int) {
      res.append(PatternLine(line(r, label), rows: label...label, chartRow: r))
      label += 1
    }

    for r in 0..<chart.setupRows { once(r) }

    let boxFirst = label
    for r in chart.box.rows { once(r) }
    if passes > 1 {
      // "rows 7–8", or "row 8" for a box of one row
      let which =
        boxFirst == label - 1
        ? "\(construction.rowWord.lowercased()) \(boxFirst)"
        : "\(construction.rowsWord.lowercased()) \(boxFirst)–\(label - 1)"
      let howOften = passes == 2 ? "once more" : "\(passes - 1) more times"
      var text = "Repeat \(which) \(howOften)."
      if let note = repeatNote { text += " " + note }  // the shawl's: how the repeat grows
      // The rows it adds: every later pass of the box, numbered on from its first pass.
      let added = (passes - 1) * chart.box.rows.count
      res.append(
        PatternLine(text, rows: label...(label + added - 1), repeating: boxFirst...(label - 1))
      )
      label += added
    }

    for r in chart.box.rows.upperBound..<chart.height { once(r) }

    return res
  }
}
