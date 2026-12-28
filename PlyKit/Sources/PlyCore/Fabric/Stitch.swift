/// A stitch, as its chart cell shows it from the right side: what it consumes and produces, how it is worked
/// on each side, its chart symbol. Saved by name, so a case is never renamed.
public enum Stitch: String, CaseIterable, Codable, Sendable {
  case knit, purl, yo, k2tog, ssk, noStitch
  case ktbl, slip, c2f, c2b, c4f, c4b

  /// The way a decrease tilts, seen from the right side.
  public enum Lean: Hashable, Sendable {
    case left, right
  }
  /// Where a cable holds its first stitches while the next are worked: in front of the work or behind it.
  public enum Cross: Hashable, Sendable {
    case front, back
  }

  /// Which way a decrease tilts. The stitch on top decides it. Nil when it isn't a decrease.
  public var lean: Lean? {
    switch self {
    case .k2tog: .right
    case .ssk: .left
    case .knit, .purl, .yo, .noStitch, .ktbl, .slip, .c2f, .c2b, .c4f, .c4b: nil
    }
  }
  /// Which way a cable crosses. Nil when it isn't a cable.
  public var cross: Cross? {
    switch self {
    case .c2f, .c4f: .front
    case .c2b, .c4b: .back
    case .knit, .purl, .yo, .k2tog, .ssk, .noStitch, .ktbl, .slip: nil
    }
  }

  /// Chart cells one stitch of this kind covers: a cable's 2 or 4, else 1.
  public var span: Int {
    switch self {
    case .c2f, .c2b: 2
    case .c4f, .c4b: 4
    case .knit, .purl, .yo, .k2tog, .ssk, .noStitch, .ktbl, .slip: 1
    }
  }

  /// Stitches one cell takes off the left needle. A cable counts 1 in each of its cells.
  public var consumes: Int {
    switch self {
    case .knit, .purl, .ktbl, .slip, .c2f, .c2b, .c4f, .c4b: 1
    case .k2tog, .ssk: 2
    case .yo, .noStitch: 0
    }
  }
  /// Stitches one cell puts on the right needle.
  public var produces: Int {
    self == .noStitch ? 0 : 1
  }

  /// How it is written when worked on that side, so that it shows as its chart cell from the RS.
  public func abbreviation(on side: Side) -> String {
    switch (self, side) {
    case (.knit, .rs), (.purl, .ws): "k"
    case (.purl, .rs), (.knit, .ws): "p"
    case (.yo, _): "yo"
    case (.k2tog, .rs): "k2tog"
    case (.k2tog, .ws): "p2tog"
    case (.ssk, .rs): "ssk"
    case (.ssk, .ws): "ssp"
    case (.ktbl, .rs): "k1tbl"
    case (.ktbl, .ws): "p1tbl"
    case (.slip, .rs): "sl1 wyib"
    case (.slip, .ws): "sl1 wyif"
    case (.c2f, _): "C2F"
    case (.c2b, _): "C2B"
    case (.c4f, _): "C4F"
    case (.c4b, _): "C4B"
    case (.noStitch, _): ""
    }
  }

  /// The Craft Yarn Council (CYC) chart symbol. Empty for a knit (a blank cell), a no-stitch (a grey one) and
  /// a cable (the chart draws its crossing over all its cells).
  public var symbol: String {
    switch self {
    case .knit, .noStitch: ""
    case .purl: "\u{2022}"  // •
    case .yo: "\u{25CB}"  // ○
    case .k2tog: "\u{27CB}"  // ⟋
    case .ssk: "\u{27CD}"  // ⟍
    case .ktbl: "Q"
    case .slip: "V"
    case .c2f, .c2b, .c4f, .c4b: ""
    }
  }

  public var name: String {
    switch self {
    case .knit: "Knit"
    case .purl: "Purl"
    case .yo: "Yarn over"
    case .k2tog: "Knit two together"
    case .ssk: "Slip, slip, knit"
    case .noStitch: "No stitch"
    case .ktbl: "Knit through the back loop"
    case .slip: "Slip one"
    case .c2f: "Cross 2 front (C2F)"
    case .c2b: "Cross 2 back (C2B)"
    case .c4f: "Cross 4 front (C4F)"
    case .c4b: "Cross 4 back (C4B)"
    }
  }
}

/// A stitch on its own is the cell of a stitch-only chart: a one-color chart, all in A. v1 and v2 files,
/// the tests' charts, and the stitch library are Chart<Stitch>.
extension Stitch: ChartCell {
  public init(_ stitch: Stitch) {
    self = stitch
  }
  public var stitch: Stitch {
    get { self }
    set { self = newValue }
  }
  public var color: Int {
    0
  }
}
