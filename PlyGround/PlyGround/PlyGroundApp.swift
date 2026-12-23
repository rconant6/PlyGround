//
//  PlyGroundApp.swift
//  PlyGround
//
//  Created by Randy Conant on 12/6/26.
//

import SwiftUI

@main
struct PlyGroundApp: App {
  /// Keeps the running Dock tile in the system icon style (see AppDelegate.swift).
  @NSApplicationDelegateAdaptor(AppDelegate.self) private var appDelegate
  /// Knitting progress for every design: one store, so two windows on one design agree.
  @State private var progress = ProgressStore(folder: ProgressStore.standardFolder())

  var body: some Scene {
    DocumentGroup { document in
      ContentView(document: document)
        .environment(progress)
    } makeDocument: { _, _ in
      KnitDocument()
    }
    // A new window opens big enough for the sidebar, a full chart and readable pattern lines:
    // fits a 14" MacBook Pro's default 1512 × 982 pt screen, and is a comfortable start on a monitor.
    // macOS remembers each window's size after the user changes it.
    .defaultSize(width: 1440, height: 900)

    // The yarn renderer's window: one, not per document. A Window scene lists itself in the Window
    // menu, so it needs no command of its own; ⇧⌘Y opens it.
    Window("Yarn", id: "yarn") { YarnLab() }
      .defaultSize(width: 1100, height: 560)
      .keyboardShortcut("y", modifiers: [.command, .shift])
  }
}
