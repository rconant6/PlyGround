// Yarn: a yarn's weight and meters per skein; skeins needed. Step P3.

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
