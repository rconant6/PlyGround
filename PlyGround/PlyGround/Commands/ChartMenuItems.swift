//
//  ChartMenuItems.swift
//  PlyGround
//
//  Created by Randy Conant on 12/25/26.
//

import SwiftUI

/// The Chart menu: the brush, the library and the repeat box, for the front window. Greyed out unless its Chart
/// tab is showing.
struct ChartMenuItems: View {
  @FocusedValue(\.window) private var window  // WindowModel?

  var body: some View {
    Group {
      Button(window?.brush.current == .eraser ? "Back to Brush" : "Eraser") {
        window?.brush.toggleEraser()
      }
      .keyboardShortcut("E", modifiers: .command)
      Button("Previous Brush") {
        window?.brush.swapPrevious()
      }
      .keyboardShortcut("B", modifiers: .command)

      Divider()

      Menu("Insert from Library") {
        if let window {
          LibraryItems(document: window.document, undo: window.undo)
        }
      }
      Button("Repeat Whole Chart") {
        if let window { window.document.repeatWholeChart(undo: window.undo) }
      }
      .disabled(window?.document.repeatsWholeChart == true)
    }
    .disabled(window?.center != .chart)
  }
}
