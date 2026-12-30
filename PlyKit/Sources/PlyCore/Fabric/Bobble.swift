//
//  Bobble.swift
//  PlyKit
//
//  Created by Randy Conant on 12/30/26.
//

// TODO: Confirm Bobble details

/// A bobble, from its numbers. There are many ways to make one; this is a common one (to confirm).
public struct Bobble: Hashable, Sendable {
  public var stitches: Int  // stitches made out of the one
  public var rows: Int  // short rows worked on just those before gathering them in

  public static let okStitches = 3...7  // odd only: "k1, yo, k1, ..." starts and ends with k1 (to confirm)
  public static let okRows = 0...6  // even only: you turn, and turn back (to confirm)
  public static let step = 2  // both go up in twos, for those two reasons

  public init(stitches: Int = 5, rows: Int = 2) {
    self.stitches = stitches
    self.rows = rows
  }
  public init?(code: String) {
    guard let match = code.wholeMatch(of: /mb(\d+)x(\d+)/),
      let stitches = Int(match.output.1), Self.okStitches.contains(stitches),
      !stitches.isMultiple(of: 2),
      let rows = Int(match.output.2), Self.okRows.contains(rows), rows.isMultiple(of: 2)
    else { return nil }

    self = Bobble(stitches: stitches, rows: rows)
  }

  /// How the file spells it: "mb5x2".
  public var code: String { "mb\(stitches)x\(rows)" }
  /// What the chart shows: "5" for the usual 2 rows, else "5x4".
  public var size: String { rows == 2 ? "\(stitches)" : "\(stitches)x\(rows)" }
  /// How the pattern writes it: "MB5", "MB5x4". MB is "make bobble" (to confirm).
  public var abbreviation: String { "MB\(size)" }
  /// "Bobble, 5 stitches, 2 rows"
  public var name: String { "Bobble, \(stitches) stitches, \(rows) rows" }
  /// Stitches worked beyond the one it leaves, for the yarn: the increase makes `stitches`, each row works
  /// them again, and the fabric's row already counts 1.
  public var extraStitches: Int {
    stitches * (1 + rows) - 1
  }

  /// How it's worked on a row of that side, in one sentence. Knits and purls swap on a WS row, so the ball is
  /// smooth on the RS either way. The wording is to confirm.
  public func howTo(on side: Side) -> String {
    let (front, back) = side == .rs ? ("k", "p") : ("p", "k")

    let increase = Array(repeating: "\(front)1", count: (stitches + 1) / 2).joined(separator: ", yo, ")
    let short = String(
      repeating: "turn, \(back)\(stitches), turn, \(front)\(stitches), ",
      count: rows / 2,
    )

    return
      "(\(increase)) into one stitch, \(short)then pass the other \(stitches - 1) over the last one worked."
  }
}
