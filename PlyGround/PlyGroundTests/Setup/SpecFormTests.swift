// Each spec's form(), as data: checks that don't need a window to draw it.
import PlyCore
import Testing

@testable import PlyGround

// MainActor: the app target defaults to it, so its types are only usable from there.
@MainActor
@Suite("Spec forms") struct SpecFormTests {
  /// Every row of a form: length fields and stepper ranges, flattened.
  static func check<S: SpecForm>(_: S.Type) {
    let groups = S.form()
    // ForEach ids: group titles unique in a form, row titles unique in a group.
    #expect(Set(groups.map(\.title)).count == groups.count)
    for g in groups { #expect(Set(g.rows.map(\.title)).count == g.rows.count, "\(g.title)") }

    var fields: [SetupField] = []
    for row in groups.flatMap(\.rows) {
      switch row {
      case .length(_, let key, let field):
        fields.append(field)
        #expect(S.standard[keyPath: key] > 0)
      case .count(let title, let key, let range, let action, _):
        // The standard must sit inside the stepper's range, and each click names its undo.
        #expect(range.contains(S.standard[keyPath: key]), "\(title)")
        #expect(!action.isEmpty, "\(title)")
      }
    }
    // One focus value per typed box on screen.
    #expect(Set(fields).count == fields.count)
    // The case key reaches this spec in its own template.
    #expect(
      Template.standard(.scarf)[keyPath: S.caseKey] != nil
        || Template.standard(.cowl)[keyPath: S.caseKey] != nil
        || Template.standard(.hat)[keyPath: S.caseKey] != nil
    )
  }

  @Test func scarf() { Self.check(ScarfSpec.self) }
  @Test func cowl() { Self.check(CowlSpec.self) }
  @Test func hat() { Self.check(HatSpec.self) }

  @Test func theRibIsOfferedOnlyWithABrim() {
    let rib = HatSpec.form().first { $0.title == "Brim rib" }!
    var hat = HatSpec.standard
    #expect(rib.enabled(hat))
    hat.brimCm = 0
    #expect(!rib.enabled(hat))
  }

  @Test func everyFieldNamesItsUndoStep() {
    let all: [SetupField] = [
      .skein, .stitches, .rows, .width, .length, .circumference, .height, .head, .brim,
    ]
    #expect(Set(all.map(\.actionName)).count == all.count)
    #expect(all.allSatisfy { $0.actionName.hasPrefix("Change ") })
  }
}
