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
    /// The letter a plain cable's abbreviation ends in: C4F, C4B.
    public var label: String {
      switch self {
      case .front: "f"
      case .back: "b"
      }
    }
  }

  /// One group of its stitches: the places it starts in, and the places it ends in.
  /// Places count from the cable's left cell, 0..<span, seen from the RS.
  public struct Strand: Hashable, Sendable {
    public let from: Range<Int>
    public let to: Range<Int>
    public let purled: Bool
  }

  public var over: Int  // stitches that cross on top
  public var middle: Int  // stitches held in the middle, between the two; 0 for most cables
  public var under: Int  // stitches that pass underneath
  public var cross: Cross
  public var purled: Bool  // the background is purled: the middle if any, else the underneath
  public var twisted: Bool  // the stitches it knits are worked through the back loop

  /// Each side. A sanity limit, not a knitting rule (to confirm).
  public static let okSide = 1...6
  /// Books hold 1, sometimes 2 (to confirm); 3 leaves room
  public static let okMiddle = 0...3

  public init(
    over: Int,
    middle: Int = 0,
    under: Int,
    cross: Cross,
    purled: Bool = false,
    twisted: Bool = false,
  ) {
    self.over = over
    self.middle = middle
    self.under = under
    self.cross = cross
    self.purled = purled
    self.twisted = twisted
  }

  /// Reads what `code` writes. Nil for anything else.
  public init?(code: String) {
    guard let match = code.wholeMatch(of: /(\d+)\/(?:(\d+)\/)?(\d+)([lr])(p?)([ct])/),
      let over = Int(match.output.1), let under = Int(match.output.3),
      Self.okSide.contains(over), Self.okSide.contains(under)
    else { return nil }

    let raw = match.output.2 != nil ? Int(match.output.2!) : 0
    guard let mid = raw, Self.okMiddle.contains(mid) else { return nil }

    self = Cable(
      over: over,
      middle: mid,
      under: under,
      cross: match.output.4 == "l" ? .front : .back,
      purled: match.output.5 == "p",
      twisted: match.output.6 == "t",
    )

  }

  /// Chart cells it covers.
  public var span: Int { over + middle + under }
  /// bottom to top: under, middle (if exists), over
  public var strands: [Strand] {
    let a = under + middle
    let b = over + middle

    let all =
      switch cross {
      case .front:
        [
          Strand(from: 0..<under, to: b..<span, purled: middle == 0 ? purled : false),  // under
          Strand(from: under..<a, to: over..<b, purled: purled),  // middle
          Strand(from: a..<span, to: 0..<over, purled: false),  // over
        ]
      case .back:
        [
          Strand(from: b..<span, to: 0..<under, purled: middle == 0 ? purled : false),  // under
          Strand(from: over..<b, to: under..<a, purled: purled),  // middle
          Strand(from: 0..<over, to: a..<span, purled: false),  // over
        ]
      }

    return all.filter { !$0.from.isEmpty }
  }

  /// How the file spells it: "2/2lc", "2/1lpc".
  public var code: String {
    "\(size)\(cross == .front ? "l" : "r")\(purled ? "p" : "")\(twisted ? "t" : "c")"
  }
  /// How the pattern writes it: "C4F", "2/1 LPC".
  public var abbreviation: String {
    if isPlain { return "C\(span)\(cross.label.uppercased())" }
    return "\(size) \(cross == .front ? "L" : "R")\(purled ? "P" : "")\(twisted ? "T" : "C")"
  }
  /// "2/1 left purl cross"
  public var name: String {
    "\(size) \(cross == .front ? "left" : "right")\(purled ? " purl" : "") \(twisted ? "twist" : "cross")"
  }
  /// How it's worked on a row of that side, in one sentence. The group reached first goes on the cable needle:
  /// the bottom right of the picture on an RS row, the bottom left on a WS row, where knits and purls also
  /// swap. The wording is to confirm.
  public func howTo(on side: Side) -> String {
    func words(_ count: Int, purled: Bool) -> String {
      let purl = purled == (side == .ws) ? "k" : "p"
      let tbl = !purled && twisted ? " tbl" : ""

      return "\(purl)\(count)\(tbl)"
    }

    let top = words(over, purled: false)
    let bottom = words(under, purled: purled && middle == 0)
    let (waits, first, last) =
      (cross == .front) == (side == .rs) ? (over, bottom, top) : (under, top, bottom)
    let hold = cross == .front ? "hold in front" : "hold in back"

    return middle == 0
      ? "Slip \(waits) to a cable needle, \(hold), \(first), then \(last) from the cable needle."
      : "Slip \(waits + middle) to a cable needle, \(hold), \(first), slip the last \(middle) from the cable needle back to the left needle, \(words(middle, purled: purled)), then \(last) from the cable needle."
  }
  /// Knit throughout with equal sides, no middle and no twist: these are named by their total, C4F for 2 over 2.
  private var isPlain: Bool { over == under && middle == 0 && !purled && !twisted }
  private var size: String {
    middle == 0 ? "\(over)/\(under)" : "\(over)/\(middle)/\(under)"
  }
}
