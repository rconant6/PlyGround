//
//  AppCommands.swift
//  PlyGround
//
//  Created by Randy Conant on 12/25/26.
//

import PlyCore
import SwiftUI

/// The menu bar: which items go in which menu. What each does is in its item's own view.
struct AppCommands: Commands {
  let progress: ProgressStore
  var body: some Commands {
    SidebarCommands()
    CommandGroup(replacing: .importExport) { ExportPatternItem() }  // File: ExportPatternItem
    CommandGroup(after: .pasteboard) { CopyPatternItem() }  //Edit: CopyPatternItem, under SelectAll
    CommandGroup(before: .toolbar) { ViewMenuItems() }  // View: ViewMenuItems
    CommandMenu("Chart") { ChartMenuItems() }
    CommandMenu("Knit") { KnitMenuItems(progress: progress) }
  }
}

/// File › Export Pattern…: opens the front window's save panel (ContentView's fileExporter).
fileprivate struct ExportPatternItem: View {
  @FocusedValue(\.window) private var window

  var body: some View {
    Button("Export Pattern…") { window?.exporting = true }
      .disabled(window?.document.derived.pattern.isEmpty ?? true)
  }
}

/// Edit › Copy Pattern: the same text as the pattern's own Copy button.
fileprivate struct CopyPatternItem: View {
  @FocusedValue(\.window) private var window

  var body: some View {
    Button("Copy Pattern") {
      if let window {
        Pasteboard.copy(PatternText(lines: window.document.derived.pattern).text)
      }
    }
    .keyboardShortcut("c", modifiers: [.command, .shift])
    .disabled(window?.document.derived.pattern.isEmpty ?? true)
  }
}
