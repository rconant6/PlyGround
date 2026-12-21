/// Stitch: what each stitch consumes and produces, how it is worked on each side, its chart symbol. Step P4.
public enum Stitch: String, CaseIterable, Codable, Sendable {
  case knit, purl, yo, k2tog, ssk, noStitch
  case ktbl, slip, c2f, c2b, c4f, c4b

  public enum Lean: Hashable, Sendable {
    case left, right
  }
  public enum Cross: Hashable, Sendable {
    case front, back
  }

  /// Which way a decrease tilts. The stitch on top decides it
  public var lean: Lean? {
    switch self {
    case .k2tog: .right
    case .ssk: .left
    case .knit, .purl, .yo, .noStitch, .ktbl, .slip, .c2f, .c2b, .c4f, .c4b: nil
    }
  }
  public var cross: Cross? {
    switch self {
    case .c2f, .c4f: .front
    case .c2b, .c4b: .back
    case .knit, .purl, .yo, .k2tog, .ssk, .noStitch, .ktbl, .slip: nil
    }
  }

  // Cells one stitch of this kind covers
  public var span: Int {
    switch self {
    case .c2f, .c2b: 2
    case .c4f, .c4b: 4
    case .knit, .purl, .yo, .k2tog, .ssk, .noStitch, .ktbl, .slip: 1
    }
  }

  /// stitches taken off the left needle
  public var consumes: Int {
    switch self {
    case .knit, .purl, .ktbl, .slip, .c2f, .c2b, .c4f, .c4b: 1
    case .k2tog, .ssk: 2
    case .yo, .noStitch: 0
    }
  }
  /// stitches put on the right needle
  public var produces: Int {
    self == .noStitch ? 0 : 1
  }

  /// How it is worked on that side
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

  /// The CYC chart symbol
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
/// the tests' charts, and stitch library are Chart<Stitch>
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
