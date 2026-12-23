//
//  ContentView.swift
//  PlyGround
//
//  Created by Randy Conant on 12/6/26.
//

import PlyCore
import SwiftUI

// MARK: View

/// The window: the chart, the fabric, the piece on the model or knitting mode fills the center. On the left, a collapsible sidebar with the piece's
/// shape over the written pattern; on the right, the setup form as a collapsible inspector.
struct ContentView: View {
  @Bindable var document: KnitDocument
  @Environment(ProgressStore.self) private var progress
  /// What fills the center, per window and restored with it.
  @SceneStorage("center") private var center: Center = .chart

  @AppStorage("units") private var units: Units = .metric
  /// Per window, and restored with it.
  @SceneStorage("showSetup") private var showSetup = true
  @State private var showSpread = false

  var body: some View {
    NavigationSplitView {
      SidebarSplit {
        SchematicView(
          design: document.design,
          plan: document.derived.plan,
          yarn: document.derived.yarn,
          units: units,
        )
        // Room for the drawing's 180-point floor, the numbers under it (up to ~8 lines with
        // several colors) and the padding; less and the last lines are cut off.
        .frame(minHeight: 340, idealHeight: 380)
      } bottom: {
        PatternView(lines: document.derived.pattern, current: currentLines)
          .frame(minHeight: 200)
      }
      .navigationSplitViewColumnWidth(min: 300, ideal: 380, max: 560)
    } detail: {
      Group {
        switch center {
        case .chart: ChartEditor(document: document)
        case .knit: KnitPane(document: document)
        case .fabric:
          FabricPane(derived: document.derived, colors: document.design.materials.colors)
        case .model:
          ModelPane(
            derived: document.derived,
            colors: document.design.materials.colors,
            template: document.design.template,
          )
        }
      }
      .inspector(isPresented: $showSetup) {
        SetupForm(document: document, units: units)
          .inspectorColumnWidth(min: 260, ideal: 300, max: 400)
      }
    }
    .toolbar {
      ToolbarItem(placement: Self.centerPlacement) {
        Picker("View", selection: $center) {
          ForEach(Center.allCases, id: \.self) { Text($0.name) }
        }
        .pickerStyle(.segmented)
        .fixedSize()
      }
      ToolbarItem {
        Picker("Units", selection: $units) {
          ForEach(Units.allCases, id: \.self) { Text($0.lengthLabel) }
        }
        .pickerStyle(.segmented)
        .fixedSize()  // on the iPad a segmented picker in the bar otherwise stretches to fill it
      }
      ToolbarItem {
        Button {
          showSpread.toggle()
        } label: {
          Label("Spread evenly", systemImage: "plusminus")
        }
        .help("Increase or decrease evenly across a row")
        .popover(isPresented: $showSpread) { SpreadCalculator() }
      }
      ToolbarItem {
        Button {
          showSetup.toggle()
        } label: {
          Label("Setup", systemImage: "sidebar.trailing")
        }
        .help(showSetup ? "Hide setup" : "Show setup")
      }
    }
  }

  /// The pattern lines to highlight: the ones being read at the knitter's row. None on a fresh start
  /// unless the Knit tab is showing, so a design being drawn isn't marked up.
  private var currentLines: Set<Int> {
    guard let guide = document.derived.guide else { return [] }
    let row = progress.progress(for: document.design.id).clamped(to: guide).row
    guard row > 1 || center == .knit else { return [] }
    return Set(guide.lines(atRow: row))
  }
}

extension ContentView {
  /// Where the Chart / Fabric / Model switch sits. The Mac's title bar centers it. On the iPad the
  /// principal spot is the document's title, whose tap opens rename: there it goes leading instead.
  fileprivate static var centerPlacement: ToolbarItemPlacement {
    #if os(macOS)
      .principal
    #else
      .topBarLeading
    #endif
  }
}

#Preview {
  ContentView(document: KnitDocument())
    .environment(ProgressStore(folder: FileManager.default.temporaryDirectory))
}

/// The sidebar's two parts, one above the other: a draggable split on the Mac, a plain stack on the
/// iPad (VSplitView is AppKit's). Serves only ContentView.
fileprivate struct SidebarSplit<Top: View, Bottom: View>: View {
  @ViewBuilder let top: Top
  @ViewBuilder let bottom: Bottom

  var body: some View {
    #if os(macOS)
      VSplitView {
        top
        bottom
      }
    #else
      VStack(spacing: 0) {
        top
        Divider()
        bottom
      }
    #endif
  }
}

/// What fills the center: serves only ContentView.
fileprivate enum Center: String, CaseIterable {
  case chart, fabric, model, knit

  var name: String {
    switch self {
    case .chart: "Chart"
    case .fabric: "Fabric"
    case .model: "Model"
    case .knit: "Knit"
    }
  }
}
