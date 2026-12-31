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
    CommandGroup(after: .pasteboard) { CopyPatternItem() }  // Edit: CopyPatternItem, under Select All
    CommandGroup(before: .toolbar) { ViewMenuItems() }  // View: ViewMenuItems
    CommandMenu("Chart") { ChartMenuItems() }
    CommandMenu("Knit") { KnitMenuItems(progress: progress) }
    CommandGroup(replacing: .help) { SymbolKeyItem() }  // Help: there's no help book, so the key
    #if os(iOS)
      // On the Mac the Settings scene adds this item itself.
      CommandGroup(replacing: .appSettings) { SettingsItem() }
    #endif
  }
}

/// File › Export Pattern…: opens the front window's save panel (ContentView's fileExporter),
/// after asking when the chart has mistakes.
fileprivate struct ExportPatternItem: View {
  @FocusedValue(\.window) private var window

  var body: some View {
    Button("Export Pattern…") { window?.export() }
      .disabled(window?.document.derived.pattern.isEmpty ?? true)
  }
}

/// Edit › Copy Pattern: the same text as the pattern's own Copy button.
fileprivate struct CopyPatternItem: View {
  @FocusedValue(\.window) private var window

  var body: some View {
    Button("Copy Pattern") {
      if let window {
        Pasteboard.copy(PatternText(window.document.derived).text)
      }
    }
    .keyboardShortcut("c", modifiers: [.command, .shift])
    .disabled(window?.document.derived.pattern.isEmpty ?? true)
  }
}

#if os(iOS)
  /// Settings…: opens the front window's settings sheet (ContentView's).
  fileprivate struct SettingsItem: View {
    @FocusedValue(\.window) private var window

    var body: some View {
      Button("Settings…") { window?.sheet = .settings }
        .keyboardShortcut(",", modifiers: .command)
        .disabled(window == nil)
    }
  }
#endif

/// Help › Chart Symbols: the key's own window on the Mac, a sheet on the front window on the iPad.
fileprivate struct SymbolKeyItem: View {
  #if os(macOS)
    @Environment(\.openWindow) private var openWindow
  #else
    @FocusedValue(\.window) private var window
  #endif

  var body: some View {
    #if os(macOS)
      Button("Chart Symbols") { openWindow(id: "symbols") }
    #else
      Button("Chart Symbols") { window?.sheet = .symbols }
        .disabled(window == nil)
    #endif
  }
}
