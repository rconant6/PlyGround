// Step A1's tests (M4): coalesced edits, and a setup commit that leaves the colors alone.
// The app's test target doesn't see PlyKit's m4Steps: when you start A1, delete the #if M4_A1 line
// and its #endif, keeping what's between them.
#if M4_A1
  import PlyCore
  import SwiftUI
  import Testing

  @testable import PlyGround

  @MainActor
  @Suite("Knit document") struct KnitDocumentTests {
    /// Color A's red, through the coalescing edit the Colors section uses. `merges`: the edit joins
    /// the run before it, so it registers nothing and runs outside an undo group. That's what the app
    /// does: its undo manager groups by event, and opens a group only when something registers.
    /// TestUndo always opens one, and an empty group would be an undo step of its own.
    private func setRed(_ red: Double, _ doc: KnitDocument, _ undo: TestUndo, merges: Bool = false)
    {
      let edit: () -> Void = {
        try? doc.edit("Change Color", undo: undo.manager, coalescing: true) { design in
          design.materials.colors[0].red = red
        }
      }
      if merges { edit() } else { undo.action(edit) }
    }

    @Test func aRunOfTheSameEditIsOneUndoStep() {
      let doc = KnitDocument()
      let undo = TestUndo()
      setRed(0.1, doc, undo)
      setRed(0.2, doc, undo, merges: true)
      setRed(0.3, doc, undo, merges: true)
      #expect(doc.design.materials.colors[0].red == 0.3)
      #expect(doc.derived == doc.design.derive())  // a merged edit still re-derives
      #expect(undo.manager.undoActionName == "Change Color")
      undo.manager.undo()
      #expect(doc.design.materials.colors[0] == .natural)  // back to before the run
      #expect(!undo.manager.canUndo)
    }

    @Test func aDifferentNameStartsANewStep() {
      let doc = KnitDocument()
      let undo = TestUndo()
      setRed(0.1, doc, undo)
      undo.action {
        try? doc.edit("Rename Color", undo: undo.manager, coalescing: true) { design in
          design.materials.colors[0].name = "Oat"
        }
      }
      undo.manager.undo()
      #expect(doc.design.materials.colors[0].name == "Natural")
      #expect(doc.design.materials.colors[0].red == 0.1)
      undo.manager.undo()
      #expect(doc.design.materials.colors[0] == .natural)
    }

    @Test func undoEndsTheRun() {
      let doc = KnitDocument()
      let undo = TestUndo()
      setRed(0.1, doc, undo)
      undo.manager.undo()
      setRed(0.2, doc, undo)  // a new step, not a merge into the undone one
      #expect(!undo.manager.canRedo)  // a new edit clears redo, as always
      undo.manager.undo()
      #expect(doc.design.materials.colors[0] == .natural)
      #expect(!undo.manager.canUndo)
    }

    @Test func plainEditsNeverMerge() {
      let doc = KnitDocument()
      let undo = TestUndo()
      for red in [0.1, 0.2] {
        undo.action {
          try? doc.edit("Change Color", undo: undo.manager) { $0.materials.colors[0].red = red }
        }
      }
      undo.manager.undo()
      #expect(doc.design.materials.colors[0].red == 0.1)
    }

    @Test func aPlainEditBetweenEndsTheRun() {
      let doc = KnitDocument()
      let undo = TestUndo()
      setRed(0.1, doc, undo)
      undo.action {
        try? doc.edit("Add Color", undo: undo.manager) { design throws(DesignError) in
          try design.addColor()
        }
      }
      setRed(0.2, doc, undo)
      undo.manager.undo()
      #expect(doc.design.materials.colors[0].red == 0.1)
      #expect(doc.design.materials.colors.count == 2)
    }

    @Test func aSetupCommitKeepsTheColors() {
      // The editor's draft was copied before the color changed, and nothing resynced it.
      let (doc, editor) = editing(.scarf)
      try? doc.edit("Change Color", undo: nil, coalescing: true) {
        $0.materials.colors[0].red = 0.1
      }
      editor.material(\.gauge.stitchesPer10cm, show: { $0 }, store: { $0 }).wrappedValue = 20
      editor.commit(.stitches, undo: nil)
      #expect(doc.design.materials.gauge.stitchesPer10cm == 20)
      #expect(doc.design.materials.colors[0].red == 0.1)
    }
  }
#endif
