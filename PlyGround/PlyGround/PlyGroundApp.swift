//
//  PlyGroundApp.swift
//  PlyGround
//
//  Created by Randy Conant on 12/6/26.
//

import PlyCore
import SwiftUI

/// The app: a window per design, and on the Mac the Yarn, Chart Symbols and Settings windows.
@main
struct PlyGroundApp: App {
  #if os(macOS)
    /// Keeps the running Dock tile in the system icon style (see AppDelegate.swift).
    @NSApplicationDelegateAdaptor(AppDelegate.self) private var appDelegate
  #endif
  /// Knitting progress for every design: one store, so two windows on one design agree.
  @State private var progress = ProgressStore(folder: ProgressStore.standardFolder())

  var body: some Scene {
    DocumentGroup { document in
      ContentView(document: document)
        .environment(progress)
        .task { await progress.useICloud() }
    } makeDocument: { _, _ in
      KnitDocument(
        design: .starting(
          Setting.newTemplate.value(),
          weight: Setting.newWeight.value(),
        )
      )
    }
    .commands { AppCommands(progress: progress) }
    #if os(macOS)
      // A new window opens big enough for the sidebar, a full chart and readable pattern lines:
      // fits a 14" MacBook Pro's default 1512 × 982 pt screen, and is a comfortable start on a
      // monitor. macOS remembers each window's size after the user changes it. The iPad's windows
      // are sized by the system.
      .defaultSize(width: 1440, height: 900)
    #endif

    // The yarn renderer's window: one, not per document, and on the Mac only. A Window scene lists itself
    // in the Window menu, so it needs no command of its own; ⇧⌘Y opens it.
    #if os(macOS)
      Window("Yarn", id: "yarn") { YarnLab() }
        .defaultSize(width: 1100, height: 560)
        .keyboardShortcut("y", modifiers: [.command, .shift])
      // The key to the chart, in its own window so it can sit beside the chart. Help opens it too.
      // Tall enough to show every stitch at once; most of the chart's marks are a scroll below.
      Window("Chart Symbols", id: "symbols") { SymbolKey() }
        .defaultSize(width: 460, height: 620)
      Settings {
        SettingsForm().frame(width: 420)
      }
    #endif
  }
}
