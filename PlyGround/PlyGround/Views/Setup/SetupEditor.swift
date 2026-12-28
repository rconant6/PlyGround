//
//  SetupEditor.swift
//  PlyGround
//
//  Created by Randy Conant on 12/13/26.
//
import PlyCore
import SwiftUI

/// The setup form's draft and its one commit path. The form owns it (@State); every section shares it.
///
/// Typing changes only `draft`. A commit validates the draft inside the document's edit, so a bad
/// value is refused before anything changes, and each commit is one undo step. Numbers are shown and
/// typed in the chosen Units; PlyCore converts them back to cm, per-10 cm gauge and meters.
@Observable @MainActor
final class SetupEditor {
  /// A working copy of the design. The chart rides along but is never edited or committed from here.
  private(set) var draft: Design
  /// The field whose last commit was refused, and why (shown under that field).
  private(set) var rejected: (field: SetupField, message: String)?
  @ObservationIgnored private let document: KnitDocument

  init(document: KnitDocument) {
    self.document = document
    self.draft = document.design
  }

  /// What's stored, for the form's onChange (undo, redo, open).
  var stored: Design { document.design }

  /// The refusal message for this field, if its last commit was refused.
  func message(for field: SetupField) -> String? {
    guard let rejected, rejected.field == field else { return nil }
    return rejected.message
  }

  /// Show what's stored: after undo, redo and open change the design underneath the form.
  func resync() {
    draft = stored
  }

  // MARK: bindings

  /// A materials value shown in the current units. Writing only changes the draft;
  /// the commit happens on Return or when the field loses focus.
  func material(
    _ key: WritableKeyPath<Materials, Double> & Sendable,
    show: @escaping @Sendable (Double) -> Double,
    store: @escaping @Sendable (Double) -> Double,
  ) -> Binding<Double> {
    Binding(
      get: { show(self.draft.materials[keyPath: key]) },
      set: { self.draft.materials[keyPath: key] = store($0) },
    )
  }

  /// A spec value, through two hops: `spec` picks the template's case (\.hat), `key` the field in it.
  /// If the template isn't that case, reading gives 0 and writing does nothing: `?` stops the chain.
  /// That covers the one stale read SwiftUI can make right after the template switches.
  func spec<S>(
    _ spec: WritableKeyPath<Template, S?> & Sendable,
    _ key: WritableKeyPath<S, Double> & Sendable,
    show: @escaping @Sendable (Double) -> Double,
    store: @escaping @Sendable (Double) -> Double,
  ) -> Binding<Double> {
    Binding(
      get: { show(self.draft.template[keyPath: spec]?[keyPath: key] ?? 0) },
      set: { self.draft.template[keyPath: spec]?[keyPath: key] = store($0) },
    )
  }

  /// As `spec`, for a stepper: each click commits, so each click is its own undo step.
  func step<S>(
    _ spec: WritableKeyPath<Template, S?> & Sendable,
    _ key: WritableKeyPath<S, Int> & Sendable,
    _ actionName: String,
    undo: UndoManager?,
  ) -> Binding<Int> {
    Binding(
      get: { self.draft.template[keyPath: spec]?[keyPath: key] ?? 0 },
      set: {
        self.draft.template[keyPath: spec]?[keyPath: key] = $0
        self.commit(actionName, undo: undo)
      },
    )
  }

  /// Picking a weight also resets the gauge to that weight's typical one, so the piece
  /// re-sizes on the spot. One undo step puts both back.
  func weight(undo: UndoManager?) -> Binding<YarnWeight> {
    Binding(
      get: { self.draft.materials.yarn.weight },
      set: { weight in
        self.draft.materials.yarn.weight = weight
        self.draft.materials.gauge = weight.typicalGauge
        self.commit("Change Yarn", undo: undo)
      },
    )
  }

  /// Switching template replaces it with that kind's standard: a scarf's width means nothing
  /// to a hat. Materials stay, and so does a chart she drew. One undo step brings it all back.
  func kind(undo: UndoManager?) -> Binding<Template.Kind> {
    Binding(
      get: { self.draft.template.kind },
      set: { kind in
        guard kind != self.draft.template.kind else { return }
        self.draft.template = .standard(kind)
        self.commit("Change Template", undo: undo)
      },
    )
  }

  // MARK: commit

  /// Commits the draft for a typed field, under that field's undo name.
  func commit(_ field: SetupField, undo: UndoManager?) {
    commit(field.actionName, from: field, undo: undo)
  }

  /// The one path into the document. On a refusal the draft goes back to what's stored,
  /// and the message shows under the field it came from.
  func commit(_ actionName: String, from field: SetupField? = nil, undo: UndoManager?) {
    do {
      try document.edit(actionName, undo: undo) { design throws(DesignError) in
        try draft.validate()
        // Never the colors: ColorsSection edits them straight into the document, so the draft's copy may be stale.
        design.materials.gauge = draft.materials.gauge
        design.materials.yarn = draft.materials.yarn
        // Never the draft's chart: the editor may have painted since the copy. Switching to or from the
        // shawl may swap an untouched library chart for one that fits.
        design.replaceTemplate(with: draft.template)
      }
      if rejected?.field == field { rejected = nil }
    } catch {
      draft = document.design
      if let field {
        rejected = (field, error.errorDescription ?? "That value can't be used.")
      }
    }
  }
}
