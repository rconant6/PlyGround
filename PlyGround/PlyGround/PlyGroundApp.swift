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

  var body: some Scene {
    DocumentGroup { document in
      ContentView(document: document)
    } makeDocument: { _, _ in
      KnitDocument()
    }
  }
}
