//
//  ContentView.swift
//  PlyGround
//
//  Created by Randy Conant on 12/6/26.
//

import PlyCore
import SwiftUI

// MARK: View

/// The window: the chart fills the centre. On the left, a collapsible sidebar with the piece's
/// shape over the written pattern; on the right, the setup form as a collapsible inspector.
struct ContentView: View {
  @Bindable var document: KnitDocument

  @AppStorage("units") private var units: Units = .metric
  /// Per window, and restored with it.
  @SceneStorage("showSetup") private var showSetup = true
  @State private var showSpread = false

  var body: some View {
    NavigationSplitView {
      VSplitView {
        SchematicView(design: document.design, plan: document.derived.plan, units: units)
          .frame(minHeight: 220, idealHeight: 300)
        PatternView(lines: document.derived.pattern)
          .frame(minHeight: 200)
      }
      .navigationSplitViewColumnWidth(min: 300, ideal: 380, max: 560)
    } detail: {
      ChartEditor(document: document)
        .inspector(isPresented: $showSetup) {
          SetupForm(document: document, units: units)
            .inspectorColumnWidth(min: 260, ideal: 300, max: 400)
        }
    }
    .toolbar {
      ToolbarItem {
        Picker("Units", selection: $units) {
          ForEach(Units.allCases, id: \.self) { Text($0.lengthLabel) }
        }
        .pickerStyle(.segmented)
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
}

#Preview {
  ContentView(document: KnitDocument())
}
