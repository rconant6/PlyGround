// SetupEditor: the draft, the binding factories, and the one commit path. No window needed:
// a binding is just a getter and a setter, so the tests call them as the form would.
import PlyCore
import SwiftUI
import Testing

@testable import PlyGround

@MainActor
@Suite("Setup editor") struct SetupEditorTests {
  @Test func typingChangesOnlyTheDraft() {
    let (doc, editor) = editing(.hat)
    editor.spec(\.hat, \.headCm, show: { $0 }, store: { $0 }).wrappedValue = 50
    #expect(editor.draft.template.hat?.headCm == 50)
    #expect(doc.design.template.hat?.headCm == 56)  // nothing committed yet
  }

  @Test func showAndStoreConvertUnits() {
    let (_, editor) = editing(.hat)
    let head = editor.spec(\.hat, \.headCm, show: Units.imperial.show, store: Units.imperial.store)
    head.wrappedValue = 20  // typed in inches
    #expect(abs((editor.draft.template.hat?.headCm ?? 0) - 50.8) < 0.001)
    #expect(abs(head.wrappedValue - 20) < 0.001)
  }

  @Test func aCommitIsOneNamedUndoStep() {
    let (doc, editor) = editing(.hat)
    let undo = TestUndo()
    editor.spec(\.hat, \.headCm, show: { $0 }, store: { $0 }).wrappedValue = 50
    undo.action { editor.commit(.head, undo: undo.manager) }
    #expect(doc.design.template.hat?.headCm == 50)
    #expect(undo.manager.undoActionName == "Change Head Size")
    undo.manager.undo()
    #expect(doc.design.template.hat?.headCm == 56)
  }

  @Test func aRefusedValueRevertsAndSaysWhy() {
    let (doc, editor) = editing(.hat)
    editor.spec(\.hat, \.headCm, show: { $0 }, store: { $0 }).wrappedValue = 200  // no head is 2 m around
    editor.commit(.head, undo: nil)
    #expect(doc.design.template.hat?.headCm == 56)
    #expect(editor.draft.template.hat?.headCm == 56)  // the box snaps back
    #expect(editor.message(for: .head) != nil)
    #expect(editor.message(for: .height) == nil)  // only under the field it came from
    // A good value clears it.
    editor.spec(\.hat, \.headCm, show: { $0 }, store: { $0 }).wrappedValue = 54
    editor.commit(.head, undo: nil)
    #expect(editor.message(for: .head) == nil)
  }

  @Test func aStepperCommitsEachClick() {
    let (doc, editor) = editing(.hat)
    let undo = TestUndo()
    undo.action {
      editor.step(\.hat, \.rib.knit, "Change Rib", undo: undo.manager).wrappedValue = 3
    }
    #expect(doc.design.template.hat?.rib.knit == 3)
    #expect(undo.manager.undoActionName == "Change Rib")
  }

  @Test func aWrongCaseBindingDoesNothing() {
    // The stale read and write SwiftUI can make right after a template switch.
    let (doc, editor) = editing(.scarf)
    let head = editor.spec(\.hat, \.headCm, show: { $0 }, store: { $0 })
    #expect(head.wrappedValue == 0)
    head.wrappedValue = 50
    #expect(editor.draft == doc.design)
  }

  @Test func switchingTemplateKeepsMaterialsAndUndoesWhole() {
    let (doc, editor) = editing(.scarf)
    let undo = TestUndo()
    undo.action { editor.weight(undo: undo.manager).wrappedValue = .bulky }
    var scarf = ScarfSpec.standard
    scarf.widthCm = 30
    editor.spec(\.scarf, \.widthCm, show: { $0 }, store: { $0 }).wrappedValue = 30
    undo.action { editor.commit(.width, undo: undo.manager) }

    undo.action { editor.kind(undo: undo.manager).wrappedValue = .hat }
    #expect(doc.design.template == .standard(.hat))
    #expect(doc.design.materials.yarn.weight == .bulky)  // yarn and gauge survive the switch
    #expect(undo.manager.undoActionName == "Change Template")

    undo.manager.undo()
    #expect(doc.design.template == .scarf(spec: scarf))  // back with its sizes
  }

  @Test func aNewDesignSwitchedToAShawlSizesAndUndoesWhole() {
    let (doc, editor) = editing(.scarf)
    let undo = TestUndo()
    let before = doc.design
    undo.action { editor.kind(undo: undo.manager).wrappedValue = .shawl }
    #expect((try? doc.derived.plan.get()) != nil)
    undo.manager.undo()
    #expect(doc.design == before)  // the template and the chart, in one step
  }

  @Test func pickingAWeightResetsTheGauge() {
    let (doc, editor) = editing()
    editor.weight(undo: nil).wrappedValue = .bulky
    #expect(doc.design.materials.gauge == YarnWeight.bulky.typicalGauge)
  }

  @Test func aCommitNeverWritesTheChart() {
    // The chart editor may paint after the form's draft was taken; committing a size keeps the paint.
    let (doc, editor) = editing()
    let painted = Chart<ColorStitch>(try! Chart<Stitch>(rows: [[.yo, .knit], [.knit, .knit]]))
    try! doc.edit("Paint", undo: nil) { $0.chart = painted }
    editor.spec(\.scarf, \.widthCm, show: { $0 }, store: { $0 }).wrappedValue = 25
    editor.commit(.width, undo: nil)
    #expect(doc.design.chart == painted)
    #expect(doc.design.template.scarf?.widthCm == 25)
  }

  @Test func resyncShowsWhatsStored() {
    let (doc, editor) = editing(.hat)
    try! doc.edit("Elsewhere", undo: nil) { $0.template = .standard(.cowl) }
    editor.resync()
    #expect(editor.draft == doc.design)
  }
}
