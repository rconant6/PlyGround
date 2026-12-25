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
  let document: KnitDocument
  @Environment(\.undoManager) private var undo

  var body: some View {
    Menu("Library") {
      LibraryItems(document: document, undo: undo)
    }
    .fixedSize()
  }
}

#Preview {
  LibraryMenu(document: KnitDocument()).padding()
}
