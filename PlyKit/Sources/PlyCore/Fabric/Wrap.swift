//
//  Wrap.swift
//  PlyKit
//
//  Created by Randy Conant on 12/30/26.
//

// TODO: Confirm Wrap details

/// Stitches with yarn wrapped around them, from its numbers.
public struct Wrap: Hashable, Sendable {
  public var stitches: Int  // stitches wrapped together: its cells in the chart
  public var turns: Int  // times the yarn goes around

  public static let okStitches = 2...6  // one alone has nothing to tie to; 6 is a sanity limit (to confirm)
  public static let okTurns = 1...4  // a sanity limit (to confirm)

  public init(stitches: Int = 3, turns: Int = 2) {
    self.stitches = stitches
    self.turns = turns
  }
  public init?(code: String) {
    guard let match = code.wholeMatch(of: /w(\d+)x(\d+)/),
      let stitches = Int(match.output.1), Self.okStitches.contains(stitches),
      let turns = Int(match.output.2), Self.okTurns.contains(turns)
    else { return nil }

    self = Wrap(stitches: stitches, turns: turns)
  }

  /// How the file spells it: "w3x2".
  public var code: String { "w\(stitches)x\(turns)" }
  /// How the pattern writes it: "W3x2". W is "wrap" (to confirm).
  public var abbreviation: String { "W\(stitches)x\(turns)" }
  /// "3 stitches wrapped, 2 turns"
  public var name: String {
    let t = turns == 1 ? "turn" : "turns"
    return "\(stitches) stitches wrapped, \(turns) \(t)"
  }
  /// Yarn around the stitches, in stitch widths: each turn crosses the front and the back. An estimate: it
  /// leaves out the fabric's thickness, and how far a snug wrap pulls the stitches in (to confirm).
  public var yarnWidths: Int { turns * 2 * stitches }

  /// How it's worked on a row of that side, in one sentence. The stitches show as knits on the RS,
  /// so they're purled on a WS row. The wording is to confirm.
  public func howTo(on side: Side) -> String {
    let st = side == .rs ? "k" : "p"
    let t = turns == 1 ? "time" : "times"
    return
      "Slip \(stitches) to a cable needle, wrap the yarn around them \(turns) \(t), then \(st)\(stitches) from the cable needle."
  }
}
