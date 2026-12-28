/// A yarn as its label sells it: the weight, and how long a skein (one ball) is.
public struct Yarn: Hashable, Codable, Sendable {
  public var weight: YarnWeight
  public var metersPerSkein: Double

  /// No real skein is shorter than 10 cm; 5000 m is a sanity limit, not a knitting rule.
  private static let okMeters = 0.1...5000.0

  public init(weight: YarnWeight, metersPerSkein: Double) {
    self.weight = weight
    self.metersPerSkein = metersPerSkein
  }

  /// Throws .invalidYarn when a skein's length is out of range.
  public func validate() throws(DesignError) {
    try Self.okMeters.require(metersPerSkein, or: .invalidYarn)
  }

  /// Whole skeins to buy, rounded up. Precondition: validated, so a skein isn't 0 m.
  public func skeins(forMeters meters: Double) -> Int {
    Int((meters / metersPerSkein).rounded(.up))
  }
}
