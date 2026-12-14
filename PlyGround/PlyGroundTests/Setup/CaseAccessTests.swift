// Template+CaseAccess: the first hop of every form binding.
import PlyCore
import Testing

@testable import PlyGround

@MainActor
@Suite("Template case access") struct CaseAccessTests {
  @Test func readsOnlyItsOwnCase() {
    let t = Template.standard(.hat)
    #expect(t.hat == .standard)
    #expect(t.scarf == nil)
    #expect(t.cowl == nil)
  }

  @Test func writesItsOwnCase() {
    var t = Template.standard(.hat)
    t.hat?.headCm = 50
    #expect(t.hat?.headCm == 50)
  }

  @Test func neverChangesWhichCaseItIs() {
    // A binding left over from the previous template must not corrupt the design.
    var t = Template.standard(.scarf)
    t.hat = .standard
    t.hat?.headCm = 50
    #expect(t == .standard(.scarf))
  }
}
