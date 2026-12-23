// SetupForm: the template, yarn, gauge and the template's sizes. M1's form, generalized in M2.
//
// The form owns the editor and the focus, nothing else. Every edit goes through the editor's one
// commit path, so each finished edit is one undo step and a bad value never lands.
import PlyCore
import SwiftUI

struct SetupForm: View {
  let document: KnitDocument  // ColorsSection edits it directly
  @State private var editor: SetupEditor
  let units: Units
  /// One focus for the whole form, so moving from a size into the gauge commits the size.
  @FocusState private var focus: SetupField?
  @Environment(\.undoManager) private var undo

  /// @State keeps the first editor for the view's lifetime; each window has its own form.
  init(document: KnitDocument, units: Units) {
    self.document = document
    _editor = State(initialValue: SetupEditor(document: document))
    self.units = units
  }

  var body: some View {
    Form {
      Section("Template") {
        Picker("Template", selection: editor.kind(undo: undo)) {
          ForEach(Template.Kind.allCases, id: \.self) { Text($0.name) }
        }
      }

      MaterialsSection(editor: editor, units: units, focus: $focus)
      ColorsSection(document: document)

      // Exhaustive: a new template won't build until it has a case here. S is inferred from
      // the payload, and S.caseKey comes with it, so a section can't meet the wrong case.
      switch editor.draft.template {
      case .scarf(let s): SizeSection(spec: s, editor: editor, units: units, focus: $focus)
      case .cowl(let c): SizeSection(spec: c, editor: editor, units: units, focus: $focus)
      case .hat(let h): SizeSection(spec: h, editor: editor, units: units, focus: $focus)
      case .shawl(let s): SizeSection(spec: s, editor: editor, units: units, focus: $focus)
      }
    }
    .formStyle(.grouped)
    #if os(iOS)
      // The decimal pad has no Return key, so onSubmit never fires there. Done clears the focus,
      // and the onChange below commits the field, the same as leaving it.
      .toolbar {
        ToolbarItemGroup(placement: .keyboard) {
          Spacer()
          Button("Done") { focus = nil }
        }
      }
    #endif
    // Leaving a field commits it, the same as Return.
    .onChange(of: focus) { left, _ in
      if let left { editor.commit(left, undo: undo) }
    }
    // Undo, redo and opening a file change the design underneath us: show what's stored.
    // Only materials and template: a chart paint mustn't throw away a half-typed size.
    .onChange(of: editor.stored.materials) { editor.resync() }
    .onChange(of: editor.stored.template) { editor.resync() }
  }
}

#Preview {
  SetupForm(document: KnitDocument(), units: .metric)
    .frame(width: 320, height: 700)
}
