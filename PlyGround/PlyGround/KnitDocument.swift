//
//  KnitDocument.swift
//  PlyGround
//
//  Created by Randy Conant on 12/6/26.
//
import PlyCore
import SwiftUI
import UniformTypeIdentifiers

/// The .plyknit file type. Only KnitDocument needs it, so it stays here (fileprivate).
/// Matches the exported type in Info.plist.
extension UTType {
  fileprivate static let plyknit: UTType = UTType(exportedAs: "jp.2815SARrd.PlyGround.plyknit")
}

/// One open design. The only place the app changes a Design: every edit goes through `edit`,
/// which recomputes `derived` and registers undo.
@Observable final class KnitDocument: Document {
  static let readableContentTypes: [UTType] = [.plyknit]

  /// The last coalescing edit: its name and when. A later one with the same name inside the window joins it.
  @ObservationIgnored private var lastCoalesced: (name: String, at: ContinuousClock.Instant)?
  /// How long a pause ends a run: long enough to cover a drag in the color panel, short enough that two
  /// deliberate changes are two undo steps.
  static let coalesceWindow: Duration = .seconds(1)

  private(set) var design: Design
  private(set) var derived: Derived

  init(design: Design = Design()) {
    self.design = design
    self.derived = design.derive()
  }

  // MARK: files (background: bytes ↔ Design, never touches self)

  /// Opening: the file's bytes to a Design. A file that isn't one throws, and the alert says why.
  nonisolated func reader(
    configuration: sending ReadConfiguration
  ) -> sending FileWrapperDocumentReader<Design> {
    FileWrapperDocumentReader(configuration) { fileWrapper in
      guard let data = fileWrapper.regularFileContents else {
        throw CocoaError(.fileReadCorruptFile)
      }
      return try Design(fileData: data)
    }
  }

  /// Saving: the snapshot's Design to bytes, always in the current file version.
  nonisolated func writer(
    configuration: sending WriteConfiguration
  ) -> sending FileWrapperDocumentWriter<Design> {
    FileWrapperDocumentWriter(configuration) { snapshot, _ in
      FileWrapper(regularFileWithContents: try snapshot.fileData())
    }
  }

  // MARK: snapshots (main actor: the value handed to and from the file side)

  /// Saving: a Design is a value, so returning it is already a snapshot.
  @MainActor
  func snapshot(contentType: UTType) async throws -> sending Design {
    design
  }

  /// Opening and reverting: install what the reader produced.
  @MainActor
  func apply(snapshot: sending Design, previous: sending Design?) async throws {
    design = snapshot
    derived = snapshot.derive()
  }

  // MARK: editing

  /// The one edit door. `change` works on a copy; a throw or a no-op changes nothing. Each edit is one undo step,
  /// except that a `coalescing` one joins a coalescing edit of the same name made less than coalesceWindow ago.
  func edit(
    _ actionName: String,
    undo: UndoManager?,
    coalescing: Bool = false,
    _ change: (inout Design) throws(DesignError) -> Void,
  ) throws(DesignError) {
    var next = design
    try change(&next)
    guard next != design else { return }
    let now = ContinuousClock.now
    if coalescing, let last = lastCoalesced, last.name == actionName,
      now - last.at < Self.coalesceWindow
    {
      design = next
      derived = next.derive()
      lastCoalesced = (actionName, now)
      return
    }

    replace(with: next, actionName: actionName, undo: undo)
    if coalescing { lastCoalesced = (actionName, now) }
  }

  /// Swap in a new value and register the way back. Undo calls this too,
  /// so redo is registered for free.
  private func replace(with new: Design, actionName: String, undo: UndoManager?) {
    lastCoalesced = nil
    let old = design
    design = new
    derived = new.derive()
    undo?.registerUndo(withTarget: self) { doc in
      doc.replace(with: old, actionName: actionName, undo: undo)
    }
    undo?.setActionName(actionName)
  }
}
