// Shared helpers for the app's tests: no window, no clicks, just the app's types.
import Foundation
import PlyCore

@testable import PlyGround

/// An undo manager that groups by hand. The default groups by run-loop event, and tests don't
/// spin the run loop, so each edit gets its own explicit group, as one user action would.
@MainActor
final class TestUndo {
  let manager: UndoManager = {
    let u = UndoManager()
    u.groupsByEvent = false
    return u
  }()

  /// Run one user action inside its own undo group.
  func action(_ body: () -> Void) {
    manager.beginUndoGrouping()
    body()
    manager.endUndoGrouping()
  }
}

/// A document and an editor over it, starting on `kind`'s standard template.
@MainActor
func editing(_ kind: Template.Kind = .scarf) -> (KnitDocument, SetupEditor) {
  let doc = KnitDocument(design: Design(template: .standard(kind)))
  return (doc, SetupEditor(document: doc))
}
