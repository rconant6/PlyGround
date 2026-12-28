// YarnWeight: the standard yarn weights, each with a typical gauge, needle range and name.

/// The Craft Yarn Council's standard weights, ordered. Saved by name.
public enum YarnWeight: String, CaseIterable, Codable, Sendable {
  case lace, fingering, sport, dk, worsted, bulky, superBulky, jumbo

  /// The council's number for the weight, 0 to 7, as printed on yarn labels.
  public var cycNumber: Int {
    switch self {
    case .lace: 0
    case .fingering: 1
    case .sport: 2
    case .dk: 3
    case .worsted: 4
    case .bulky: 5
    case .superBulky: 6
    case .jumbo: 7
    }
  }

  /// The gauge a label in this weight usually gives. Stitches are the middles of the Craft Yarn Council's
  /// ranges in stockinette (worsted 16–20 → 18); it counts them over 4 in, taken here as 10 cm. Rows are 4 for
  /// every 3 stitches, a usual stockinette proportion (to confirm).
  public var typicalGauge: Gauge {

    let stitches: Double =
      switch self {
      case .lace: 36.5
      case .fingering: 29.5
      case .sport: 24.5
      case .dk: 22.5
      case .worsted: 18
      case .bulky: 13.5
      case .superBulky: 9
      case .jumbo: 6
      }
    let rows = stitches * 4 / 3

    return .init(stitchesPer10cm: stitches, rowsPer10cm: rows)
  }
  /// The needle sizes usually used with the weight, in mm: the Craft Yarn Council's ranges. Its jumbo range
  /// is open-ended; 25 mm (US 50) closes it here (to confirm).
  public var needlesMm: ClosedRange<Double> {
    switch self {
    case .lace: 1.5...2.25
    case .fingering: 2.25...3.25
    case .sport: 3.25...3.75
    case .dk: 3.75...4.5
    case .worsted: 4.5...5.5
    case .bulky: 5.5...8
    case .superBulky: 8...12.75
    case .jumbo: 12.75...25
    }
  }

  public var name: String {
    switch self {
    case .lace: "Lace"
    case .fingering: "Fingering"
    case .sport: "Sport"
    case .dk: "DK"
    case .worsted: "Worsted"
    case .bulky: "Bulky"
    case .superBulky: "Super bulky"
    case .jumbo: "Jumbo"
    }
  }
  /// Wraps per inch, as a knitter measures thickness: lace 22, fingering 16, sport 13, DK 11, worsted 9,
  /// bulky 7, super bulky 5.5, jumbo 4. Middles of the usual WPI ranges for each weight (to confirm).
  public var wrapsPerInch: Double {
    switch self {
    case .lace: 22
    case .fingering: 16
    case .sport: 13
    case .dk: 11
    case .worsted: 9
    case .bulky: 7
    case .superBulky: 5.5
    case .jumbo: 4
    }
  }
  /// The yarn's diameter: one wrap's width, 25.4 mm / WPI. Wrapped yarn touches without squashing,
  /// so this is a fair diameter for drawing.
  public var diameterMm: Double {
    10 * Measure.cmPerInch / wrapsPerInch
  }
}
