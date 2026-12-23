//
//  LibraryMenu.swift
//  PlyGround
//
//  Created by Randy Conant on 12/22/26.
//
// The stitch library's menu: start the chart from a named pattern.
import PlyCore
import SwiftUI

/// "Library" menu: replaces the chart with a library entry's, in A.
struct LibraryMenu: View {
  @Bindable var document: KnitDocument
  @Environment(\.undoManager) private var undo

  var body: some View {
    Menu("Library") {
      ForEach(StitchLibrary.entries) { entry in
        // A growing chart only works in a growing template (the shawl), and a fixed one only in
        // the others: shown either way, so the knitter sees what's there, but only one kind can be picked.
        let fits = entry.growth == document.design.template.growth
        Button(fits ? entry.name : "\(entry.name) \(whereItFits(entry))") { insert(entry) }
          .disabled(!fits)
          .help(entry.notes)
      }
    }
    .fixedSize()
  }

  /// The note after a disabled entry's name. The page's wording covers the wedge; a fixed chart in
  /// the shawl gets the other half.
  private func whereItFits(_ entry: StitchLibrary.Entry) -> String {
    entry.growth == .growing ? "(for the shawl)" : "(not for the shawl)"
  }

  private func insert(_ entry: StitchLibrary.Entry) {
    try? document.edit("Insert \(entry.name)", undo: undo) { design in
      design.chart = Chart(entry.chart)  // every cell in A; the box comes with it
    }
  }
}

#Preview {
  LibraryMenu(document: KnitDocument()).padding()
}
