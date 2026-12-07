// Stitch and Side: what each stitch consumes and produces, how it is worked on each side. Step P4.

public enum Side: Hashable, Sendable {
  case rs, ws

  // flat: row 0 from the cast-on is RS, then they alternate
  public init(row: Int) {
    self = row.isMultiple(of: 2) ? .rs : .ws
  }

  public var label: String {
    switch self {
    case .rs: "RS"
    case .ws: "WS"
    }
  }
}

public enum Stitch: String, CaseIterable, Codable, Sendable {
  case knit, purl, yo, k2tog, ssk, noStitch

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
