//
//  PatternWriter+Round.swift
//  PlyKit
//
//  Created by Randy Conant on 12/12/26.
//

// Wording every round template uses (the cowl and the hat), so it lives with the writer, not in one template.
extension PatternWriter {
  /// The yarn tail left when cutting: long enough to thread through the last stitches and weave in.
  /// 15 cm is about 6 in, the length beanie patterns commonly give (to confirm).
  static let tailCm = 15.0

  /// The tail in both units, "15 cm (6 in)", so the written pattern doesn't depend on the display units.
  static var tailText: String {
    let inches = Int(Units.imperial.show(tailCm).rounded())
    return "\(Int(tailCm)) cm (\(inches) in)"
  }

  /// Cast on and join. Twisting the cast-on when joining makes a Möbius strip that can't be undone
  /// without ripping back, so patterns always warn about it.
  static func castOnAndJoin(_ stitches: Int) -> [String] {
    [
      "Cast on \(stitches) sts.",
      "Join to work in the round, being careful not to twist; place marker for beginning of round.",
    ]
  }

  /// Garter in the round: knit one round, purl the next. Flat garter is "knit every row" because the
  /// work turns; in the round it never turns, so the purl rounds have to be written out.
  static func garterRounds(_ first: Int, _ last: Int) -> String {
    "Rnds \(first)–\(last): alternate knit and purl rounds, starting with knit."
  }

  /// The chart's rounds once, from round `first`, then the repeat line when there's more than one repeat.
  static func chartRounds(
    _ chart: Chart<some ChartCell>,
    from first: Int,
    repeatsUp: Int,
  ) -> [String] {
    let h = chart.height
    var lines = (0..<h).map { r in
      row(r, of: chart, label: first + r, edgeStitches: 0, construction: .round)
    }
    if repeatsUp > 1 {
      // lowercase mid-sentence, like the scarf's "Repeat rows"
      lines.append("Repeat rnds \(first)–\(first + h - 1) \(repeatsUp - 1) more times.")
    }
    return lines
  }

  /// An even spread as words, grouping repeats:
  ///   all the same       "*k8, k2tog; rep from * around"  (round) / "… to end" (flat)
  ///   mixed              "[k12, k2tog] 3 times, k13, k2tog, [k12, k2tog] 2 times, k13, k2tog"
  ///   no change at all   "k40"
  /// The grouping is the same idea as `runs(of:on:)`, applied to (plain, change) pairs instead of stitches.
  public static func spread(_ s: EvenSpread) -> String {
    let units = SpreadUnit.units(of: s.steps)

    // One pair repeated across the whole row, with nothing left over: the classic "*…; rep from *".
    if units.count > 1, case .pair = units[0], units.allSatisfy({ $0 == units[0] }) {
      let tail =
        switch s.construction {
        case .round: "around"
        case .flat: "to end"
        }
      return "*\(units[0].text); rep from * \(tail)"
    }

    // Otherwise run-length group identical neighbours.
    var groups: [(unit: SpreadUnit, count: Int)] = []
    for u in units {
      if groups.last?.unit == u {
        groups[groups.count - 1].count += 1
      } else {
        groups.append((u, 1))
      }
    }
    return groups.map { $0.count > 1 ? "[\($0.unit.text)] \($0.count) times" : $0.unit.text }
      .joined(separator: ", ")
  }
}

/// One piece of a written spread: some plain stitches and the change after them, or plain stitches
/// left over at the end. Serves only `spread`, so it stays here.
fileprivate enum SpreadUnit: Hashable {
  case pair(plain: Int, change: String)  // plain may be 0: "k2tog" alone
  case plain(Int)  // trailing knits after the last change, or the whole row when nothing changes

  var text: String {
    switch self {
    case .pair(0, let change): change
    case .pair(let n, let change): "k\(n), \(change)"
    case .plain(let n): "k\(n)"
    }
  }

  /// Steps → units: each change closes a pair with the knits before it; knits after the last change stay alone.
  static func units(of steps: [EvenSpread.Step]) -> [SpreadUnit] {
    var units: [SpreadUnit] = []
    var plain = 0
    for step in steps {
      switch step {
      case .knit(let n): plain += n
      case .decrease:
        units.append(.pair(plain: plain, change: "k2tog"))
        plain = 0
      case .increase:
        units.append(.pair(plain: plain, change: "m1"))
        plain = 0
      }
    }
    if plain > 0 { units.append(.plain(plain)) }
    return units
  }
}
