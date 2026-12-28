//
//  ViewMenuItems.swift
//  PlyGround
//
//  Created by Randy Conant on 12/25/26.
//

import SwiftUI

/// The View menu's items, for the front window: the four tabs (⌘1 to ⌘4), the setup inspector and the chart's
/// zoom.
struct ViewMenuItems: View {
  @FocusedValue(\.window) private var window  // WindowModel?
  @AppStorage(.chartZoom) private var defaultZoom

  var body: some View {
    ForEach(Center.allCases.enumerated(), id: \.element) { i, tab in
      Toggle(tab.name, isOn: showing(tab))
        .keyboardShortcut(KeyEquivalent(Character("\(i+1)")))
    }
    .disabled(window == nil)

    Divider()

    Button(window?.showSetup == true ? "Hide Setup" : "Show Setup") {
      window?.showSetup.toggle()
    }
    .keyboardShortcut("i", modifiers: [.command, .option])
    .disabled(window == nil)

    Divider()

    Group {
      Button("Zoom In") { window?.zoomIn() }
        .keyboardShortcut("+")
        .disabled(window?.canZoomIn != true)
      Button("Zoom Out") { window?.zoomOut() }
        .keyboardShortcut("-")
        .disabled(window?.canZoomOut != true)
      Button("Default Size") { window?.setZoom(defaultZoom) }
        .keyboardShortcut("0")
    }
    .disabled(window?.center != .chart)

  }
  /// Checked while `tab` is the one showing; choosing it shows it.
  private func showing(_ tab: Center) -> Binding<Bool> {
    Binding(
      get: { window?.center == tab },
      set: { _ in window?.center = tab },
    )
  }
}
