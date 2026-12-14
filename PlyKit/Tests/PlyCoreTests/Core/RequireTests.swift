// Step G1's tests (M2): the shared range check, and Yarn using it.
import Testing

@testable import PlyCore

@Suite("Require") struct RequireTests {
  @Test func insideARangePasses() throws {
    try (1.0...5.0).require(3, or: .invalidSize)
    try (1...4).require(4, or: .invalidSize)
  }

  @Test func theBoundsAreInside() throws {
    try (0.5...2.0).require(0.5, or: .invalidSize)
    try (0.5...2.0).require(2.0, or: .invalidSize)
  }

  @Test func outsideThrowsTheGivenError() {
    #expect(throws: DesignError.invalidYarn) { try (1.0...5.0).require(5.5, or: .invalidYarn) }
    #expect(throws: DesignError.invalidGauge) { try (1...4).require(0, or: .invalidGauge) }
  }

  @Test func nanIsNeverInside() {
    // NaN compares false with everything, so `contains` is false: finiteness comes free.
    #expect(throws: DesignError.invalidSize) { try (0.0...100.0).require(.nan, or: .invalidSize) }
    #expect(throws: DesignError.invalidSize) {
      try (0.0...100.0).require(.infinity, or: .invalidSize)
    }
  }

  @Test func yarnNeedsAtLeastATenthOfAMeter() throws {
    // 0.1 m replaces M1's separate "> 0" check; no real skein is shorter than 10 cm.
    try Yarn(weight: .lace, metersPerSkein: 0.1).validate()
    #expect(throws: DesignError.invalidYarn) {
      try Yarn(weight: .lace, metersPerSkein: 0.05).validate()
    }
  }
}
