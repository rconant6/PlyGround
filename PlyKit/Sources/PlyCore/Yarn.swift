// YarnWeight and Yarn: standard weights, typical gauge, needles, skeins. Step P3.

/// The Craft Yarn Council's standard weights, ordered. Saved by name.
public enum YarnWeight: String, CaseIterable, Codable, Sendable {
  case lace, fingering, sport, dk, worsted, bulky, superBulky, jumbo

  /// Translate name to Int 0..7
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
}

public struct Yarn: Hashable, Codable, Sendable {
  public var weight: YarnWeight
  public var metersPerSkein: Double

  public init(weight: YarnWeight, metersPerSkein: Double) {
    self.weight = weight
    self.metersPerSkein = metersPerSkein
  }

  public func validate() throws(DesignError) {
    let ok = 0.0...5000.0
    guard ok.contains(metersPerSkein), metersPerSkein > 0.0 else { throw .invalidYarn }
  }

  public func skeins(forMeters meters: Double) -> Int {
    Int((meters / metersPerSkein).rounded(.up))
  }
}
