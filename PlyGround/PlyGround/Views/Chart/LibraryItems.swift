//
//  LibraryItems.swift
//  PlyGround
//
//  Created by Randy Conant on 12/22/26.
//

import PlyCore
import SwiftUI

/// A button per library chart, for the chart toolbar's menu and the menu bar's.
struct LibraryItems: View {
  let document: KnitDocument
  let undo: UndoManager?  // passed in: in the menu bar the environment has none for this window

  var body: some View {
    ForEach(StitchLibrary.entries) { entry in
      // A growing chart only works in a growing template (the shawl), and a fixed one only in
      // the others: shown either way, so the knitter sees what's there, but only one kind can be picked.
      let fits = entry.growth == document.design.template.growth
      Button(fits ? entry.name : "\(entry.name) \(whereItFits(entry))") {
        document.insert(entry, undo: undo)
      }
      .disabled(!fits)
      .help(entry.notes)
    }
  }

  /// The note after a disabled entry's name: which side of the shawl it belongs on.
  private func whereItFits(_ entry: StitchLibrary.Entry) -> String {
    entry.growth == .growing ? "(for the shawl)" : "(not for the shawl)"
  }
}
