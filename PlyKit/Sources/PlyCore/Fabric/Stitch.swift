/// Stitch: what each stitch consumes and produces, how it is worked on each side, its chart symbol. Step P4.
public enum Stitch: String, CaseIterable, Codable, Sendable {
  case knit, purl, yo, k2tog, ssk, noStitch

  public enum Lean: Hashable, Sendable {
    case left, right

  }

  /// Which way a decrease tilts. The stitch on top decides it
  public var lean: Lean? {
    switch self {
    case .k2tog: .right
    case .ssk: .left
    case .knit, .purl, .yo, .noStitch: nil
    }
  }

  /// stitches taken off the left needle
  public var consumes: Int {
    switch self {
    case .knit, .purl: 1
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
    self
  }
  public var color: Int {
    0
  }
}
