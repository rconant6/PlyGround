//
//  SizeSection.swift
//  PlyGround
//
//  Created by Randy Conant on 12/13/26.
//
import PlyCore
import SwiftUI

/// Every template's size section: draws a spec's form() as Form sections.
///
/// Two sources, two jobs. The labels and `enabled` rules read `spec`, the value the form's switch
/// passed in: the switch only builds this view for a matching case, so it's never optional. The
/// bindings go through the editor and S.caseKey: they're read and written later than this body
/// runs, so they check the live draft each time.
struct SizeSection<S: SpecForm>: View {
  /// Known: the form's switch matched the case. For the labels and the enabled rules.
  let spec: S
  let editor: SetupEditor
  let units: Units
  let focus: FocusState<SetupField?>.Binding
  @Environment(\.undoManager) private var undo

  var body: some View {
    ForEach(S.form(), id: \.title) { group in
      Section(group.title) {
        ForEach(group.rows, id: \.title) { row in
          switch row {
          case .length(let title, let key, let field):
            NumberRow(
              title: title,
              unit: units.lengthLabel,
              field: field,
              value: editor.spec(S.caseKey, key, show: units.show, store: units.store),
              focus: focus,
              editor: editor,
            )
          case .count(let title, let key, let range, let action, let suffix):
            Stepper(
              "\(title): \(spec[keyPath: key])\(suffix)",
              value: editor.step(S.caseKey, key, action, undo: undo),
              in: range,
            )
          }
        }
      }
      .disabled(!group.enabled(spec))
    }
  }
}

// MARK: previews

/// @FocusState must live in a view, so each preview wraps the section in one.
/// It starts on a document whose template is `kind`, which must hold a `T`.
fileprivate struct Preview<T: SpecForm>: View {
  @FocusState private var focus: SetupField?
  @State private var editor: SetupEditor

  init(_ kind: Template.Kind) {
    _editor = State(
      initialValue: SetupEditor(document: KnitDocument(design: Design(template: .standard(kind))))
    )
  }

  var body: some View {
    Form {
      // No switch here, so the preview matches the case itself.
      SizeSection(
        spec: editor.draft.template[keyPath: T.caseKey] ?? .standard,
        editor: editor,
        units: .metric,
        focus: $focus,
      )
    }
    .formStyle(.grouped)
    .frame(width: 320)
  }
}

#Preview("Scarf") { Preview<ScarfSpec>(.scarf) }
#Preview("Cowl") { Preview<CowlSpec>(.cowl) }
#Preview("Hat") { Preview<HatSpec>(.hat) }
