//
//  Cable.swift
//  PlyKit
//
//  Created by Randy Conant on 12/27/26.
//

/// A cable: two groups of stitches that trade places. The ones on top are always knit.
public struct Cable: Hashable, Sendable {
  /// Where the cable needle waits: in front (the top strand leans left) or behind (it leans right).
  public enum Cross: Hashable, Sendable {
    case front, back
    /// The letter an equal-sided cable's code ends in: C4F, C4B.
    public var label: String {
      switch self {
      case .front: "f"
      case .back: "b"
      }
    }
  }

  public var over: Int  // stitches that cross on top
  public var under: Int  // stitches that pass underneath
  public var cross: Cross
  public var purled: Bool  // the stitches underneath are purled: a cable moving over a purl background

  /// Each side. A sanity limit, not a knitting rule (to confirm).
  public static let okSide = 1...6

  public init(over: Int, under: Int, cross: Cross, purled: Bool = false) {
    self.over = over
    self.under = under
    self.cross = cross
    self.purled = purled
  }

  /// Reads what `code` writes. Nil for anything else.
  public init?(code: String) {
    guard let cable = Self.spellingOne(code: code) ?? Self.spellingTwo(code: code) else {
      return nil
    }
    self = cable
  }

  /// Chart cells it covers.
  public var span: Int { over + under }
  /// Knit throughout with equal sides: these are named by their total, C4F for 2 over 2.
  private var isPlain: Bool { over == under && !purled }

  /// How the file spells it: "c4f", "2/1lpc".
  public var code: String {
    if isPlain { return "c\(span)\(cross.label)" }
    return "\(over)/\(under)\(cross == .front ? "l" : "r")\(purled ? "p" : "")c"
  }
  /// How the pattern writes it: "C4F", "2/1 LPC".
  public var abbreviation: String {
    if isPlain { return code.uppercased() }
    return "\(over)/\(under) \(cross == .front ? "L" : "R")\(purled ? "P" : "")C"
  }
  /// "2/1 left purl cross"
  public var name: String {
    "\(over)/\(under) \(cross == .front ? "left" : "right")\(purled ? " purl" : "") cross"
  }
  /// How it's worked on the RS, in one sentence. An RS row runs right to left, so the group at the bottom right
  /// of the picture is reached first and goes on the cable needle. The wording is to confirm.
  public var howTo: String {
    let below = "\(purled ? "p" : "k")\(under)"
    return switch cross {
    case .front:
      "Slip \(over) to a cable needle, hold in front, \(below), then k\(over) from the cable needle."
    case .back:
      "Slip \(under) to a cable needle, hold in back, k\(over), then \(below) from the cable needle."
    }
  }

  /// "c4f": the total, then front or back. The sides are equal, so the total is even.
  private static func spellingOne(code: String) -> Cable? {
    guard let match = code.wholeMatch(of: /c(\d+)([fb])/),
      let count = Int(match.output.1), count.isMultiple(of: 2), okSide.contains(count / 2)
    else { return nil }
    return Cable(over: count / 2, under: count / 2, cross: match.output.2 == "f" ? .front : .back)
  }
  /// "2/1lpc": over/under, left (front) or right (back), p if the stitches underneath are purled.
  private static func spellingTwo(code: String) -> Cable? {
    // output.0 is the whole match; the captured pieces start at .1
    guard let match = code.wholeMatch(of: /(\d+)\/(\d+)([lr])(p?)c/),
      let over = Int(match.output.1), let under = Int(match.output.2),
      okSide.contains(over), okSide.contains(under)
    else { return nil }
    return Cable(
      over: over,
      under: under,
      cross: match.output.3 == "l" ? .front : .back,
      purled: match.output.4 == "p",
    )
  }
}
