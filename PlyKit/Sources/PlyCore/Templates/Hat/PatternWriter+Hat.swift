//
//  PatternWriter+Hat.swift
//  PlyKit
//
//  Created by Randy Conant on 12/12/26.
//

/// The whole hat, and its crown (only the hat has one; if the cowl ever needs it, crownLines moves to +Round).
extension PatternWriter {
  /// Cast on and join, rib brim, the chart rounds and repeat, then the crown and finishing.
  /// Rounds are numbered from 1.
  public static func hat(
    spec: HatSpec,
    plan: HatPlan,
    chart: Chart<some ChartCell>,
  ) -> [PatternLine] {
    let brim = plan.brimRounds
    var lines = castOnAndJoin(plan.castOn).map(PatternLine.note)

    if brim > 0 {
      // The brim wording comes from the rib, so a k1, p1 brim writes itself.
      let text = "Rnds 1–\(brim): *k\(spec.rib.knit), p\(spec.rib.purl); rep from * around."
      lines.append(PatternLine(text, rows: 1...brim))
    }
    lines += chartRounds(chart, from: brim + 1, repeatsUp: plan.repeatsUp)
    lines += crownLines(plan.crown, firstRound: brim + plan.bodyRounds + 1)
    return lines
  }

  /// One line per crown round, each shaping round with its stitch count: knitters check the count
  /// after every shaping round. Each covers its own round. Ends with the finishing line, a note.
  static func crownLines(_ c: HatPlan.Crown, firstRound: Int) -> [PatternLine] {
    let s = c.sections
    var lines: [PatternLine] = []
    var r = firstRound

    // One crown round's line, covering round r.
    func round(_ text: String) {
      lines.append(PatternLine(text, rows: r...r))
      r += 1
    }

    if let setup = c.setup {
      round("Rnd \(r): \(spread(setup)) — \(setup.to) sts.")
    }
    // j = stitches per section after this round. A section of j + 1 knits j − 1, then joins the last two.
    for j in stride(from: c.perSection - 1, through: 1, by: -1) {
      let body = j > 1 ? "k\(j - 1), k2tog" : "k2tog"
      round("Rnd \(r): *\(body); rep from * around — \(s * j) sts.")
      // A plain round between decreases lets the crown lie flat; none after the last.
      if j > 1 { round("Rnd \(r): knit.") }
    }

    lines.append(
      .note(
        "Cut yarn, leaving a \(tailText) tail. Thread it through the remaining \(c.endStitches) sts and pull tight."
      )
    )
    return lines
  }
}
