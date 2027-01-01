/// A stitch, as its chart cell shows it from the right side: what it consumes and produces, how it is worked
/// on each side, its chart symbol. Saved by its code, which is the case's
/// name unless it's a cable, so a case is never renamed.
public enum Stitch: Hashable, Sendable {
  case knit, purl, yo, k2tog, ssk, noStitch, ktbl, slip
  case p2tog, ssp, k3tog, sssk, sk2p, cdd  // decreases
  case m1L, m1R, kfb  // increases
  case cable(Cable)
  case bobble(Bobble)
  case wrap(Wrap)

  /// The way a decrease tilts, seen from the right side.
  public enum Lean: Hashable, Sendable {
    case left, right
  }

  /// The cable it is. Nil when it isn't one.
  public var cable: Cable? {
    switch self {
    case .cable(let c): c
    default: nil
    }
  }
  /// The wrap it is. Nil when it isn't one.
  public var wrap: Wrap? {
    switch self {
    case .wrap(let w): w
    default: nil
    }
  }

  /// Which way a decrease tilts. The stitch on top decides it. Nil for a centered one,
  /// and when it isn't a decrease.
  public var lean: Lean? {
    switch self {
    case .k2tog, .p2tog, .k3tog: .right
    case .ssk, .ssp, .sssk, .sk2p: .left
    case .knit, .purl, .yo, .noStitch, .ktbl, .slip, .cdd, .m1L, .m1R, .kfb, .cable, .bobble, .wrap:
      nil
    }
  }

  /// Chart cells one stitch of this kind covers: all of a cable's or a wrap's, else 1.
  public var span: Int { cable?.span ?? wrap?.stitches ?? 1 }

  /// Stitches one cell takes off the left needle. A cable or a wrap counts 1 in each of its cells.
  public var consumes: Int {
    switch self {
    case .yo, .noStitch, .m1L, .m1R: 0  // a make-one lifts the strand between two stitches
    case .knit, .purl, .ktbl, .slip, .kfb, .cable, .bobble, .wrap: 1
    case .k2tog, .ssk, .p2tog, .ssp: 2
    case .k3tog, .sssk, .sk2p, .cdd: 3
    }
  }
  /// Stitches one cell puts on the right needle.
  public var produces: Int {
    switch self {
    case .noStitch: 0
    case .kfb: 2  // knit into the front and the back of one stitch
    case .knit, .purl, .yo, .k2tog, .ssk, .ktbl, .slip, .p2tog, .ssp, .k3tog, .sssk, .sk2p, .cdd,
      .m1L, .m1R,
      .cable, .bobble, .wrap:
      1
    }
  }

  // The four plain cables by their short names.
  public static let c2f: Stitch = .cable(Cable(over: 1, under: 1, cross: .front))
  public static let c2b: Stitch = .cable(Cable(over: 1, under: 1, cross: .back))
  public static let c4f: Stitch = .cable(Cable(over: 2, under: 2, cross: .front))
  public static let c4b: Stitch = .cable(Cable(over: 2, under: 2, cross: .back))

  /// Every stitch that isn't a cable, in the order above.
  public static let simple: [Stitch] = [
    knit, purl, yo, k2tog, ssk, noStitch, ktbl, slip,
    p2tog, ssp, k3tog, sssk, sk2p, cdd, m1L, m1R, kfb,
  ]
  /// simple by code, for reading files.
  private static let byCode: [String: Stitch] = Dictionary(
    uniqueKeysWithValues: simple.map { ($0.code, $0) }
  )

  /// How it is written when worked on that side, so that it shows as its chart cell from the RS. The words are
  /// common US usage; the WS ones for the double decreases are to confirm.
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
    case (.p2tog, .rs): "p2tog"
    case (.p2tog, .ws): "k2tog"
    case (.ssp, .rs): "ssp"
    case (.ssp, .ws): "ssk"
    case (.k3tog, .rs): "k3tog"
    case (.k3tog, .ws): "p3tog"
    case (.sssk, .rs): "sssk"
    case (.sk2p, .rs): "sk2p"
    case (.sssk, .ws), (.sk2p, .ws): "sssp"
    case (.cdd, .rs): "s2kp"
    case (.cdd, .ws): "s2pp"
    case (.m1L, .rs): "m1L"
    case (.m1L, .ws): "m1Lp"
    case (.m1R, .rs): "m1R"
    case (.m1R, .ws): "m1Rp"
    case (.kfb, .rs): "kfb"
    case (.kfb, .ws): "pfb"
    case (.bobble(let b), _): b.abbreviation
    case (.cable(let c), _): c.abbreviation
    case (.wrap(let w), _): w.abbreviation
    case (.noStitch, _): ""
    }
  }

  /// The chart symbol: the Craft Yarn Council's (CYC) for the basic stitches, to confirm for the rest. Empty
  /// for a knit (a blank cell), a no-stitch (a grey one), and a cable, a bobble or a wrap (the chart draws those
  /// as shapes, over all their cells).
  public var symbol: String {
    switch self {
    case .knit, .noStitch, .cable, .bobble, .wrap: ""
    case .purl: "\u{2022}"  // •
    case .yo: "\u{25CB}"  // ○
    case .k2tog: "\u{27CB}"  // ⟋
    case .ssk: "\u{27CD}"  // ⟍
    case .ktbl: "Q"
    case .slip: "V"
    case .p2tog: "\u{27CB}\u{2022}"  // ⟋•
    case .ssp: "\u{2022}\u{27CD}"  // •⟍
    case .k3tog: "\u{27CB}3"  // ⟋3
    case .sssk: "3\u{27CD}"  // 3⟍
    case .sk2p: "\u{03BB}"  // λ
    case .cdd: "\u{22C0}"  // ⋀
    case .m1L: "ML"
    case .m1R: "MR"
    case .kfb: "Y"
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
    case .p2tog: "Purl two together"
    case .ssp: "Slip, slip, purl"
    case .k3tog: "Knit three together"
    case .sssk: "Slip, slip, slip, knit"
    case .sk2p: "Slip one, knit two together, pass over"
    case .cdd: "Centered double decrease"
    case .m1L: "Make one left"
    case .m1R: "Make one right"
    case .kfb: "Knit front and back"
    case .bobble(let b): b.name
    case .cable(let c): c.name
    case .wrap(let w): w.name
    }
  }

  /// How to work it, on the side it's worked from. Nil for a stitch its name already explains.
  public func howTo(on side: Side) -> String? {
    switch self {
    case .bobble(let b): b.howTo(on: side)
    case .cable(let c): c.howTo(on: side)
    case .wrap(let w): w.howTo(on: side)
    default: nil
    }
  }
}

/// In a file a stitch is one bare string, its code.
extension Stitch: Codable {
  /// "k2tog", "2/2lc", "2/1lpc". A case without a payload prints as its own name.
  public var code: String {
    switch self {
    case .bobble(let b): b.code
    case .cable(let c): c.code
    case .wrap(let w): w.code
    default: "\(self)"
    }
  }
  /// Reads what `code` writes. Nil for anything else.
  public init?(code: String) {
    if let simple = Self.byCode[code] {
      self = simple
    } else if let cable = Cable(code: code) {
      self = .cable(cable)
    } else if let bobble = Bobble(code: code) {
      self = .bobble(bobble)
    } else if let wrap = Wrap(code: code) {
      self = .wrap(wrap)
    } else {
      return nil
    }
  }

  public init(from decoder: Decoder) throws {
    let container = try decoder.singleValueContainer()
    let code = try container.decode(String.self)
    guard let stitch = Stitch(code: code) else {
      throw DecodingError.dataCorruptedError(
        in: container,
        debugDescription: "Unknown stitch \"\(code)\"",
      )
    }
    self = stitch
  }
  public func encode(to encoder: Encoder) throws {
    var container = encoder.singleValueContainer()
    try container.encode(code)
  }
}

/// A stitch on its own is the cell of a stitch-only chart: a one-color chart, all in A. The stitch
/// library and the tests' charts are Chart<Stitch>.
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

extension Stitch {
  public var shown: [Stitch] {
    switch self {
    case .noStitch: []
    case .kfb: [.purl, .knit]
    default: Array(repeating: stitch, count: span)
    }
  }
}
