import PlyCore
import Testing

@testable import PlyGround

// What the app says for PlyCore's errors.

@Suite("Design errors") struct DesignErrorTests {
  // Wording to confirm with the knitter.
  @Test func movesThatDontWorkSaySo() {
    #expect(DesignError.unworkable.errorDescription == "These stitches can't be worked in this order.")
  }
}
