//
//  ContentView.swift
//  PlyGround
//
//  Created by Randy Conant on 12/6/26.
//

import PlyCore
import SwiftUI

// MARK: View

/// The window: setup on the left; chart on top, schematic and pattern below.
struct ContentView: View {
  @Bindable var document: KnitDocument

  @AppStorage("units") private var units: Units = .metric

  var body: some View {
    HSplitView {
      SetupForm(document: document, units: units)
        .frame(minWidth: 260, idealWidth: 300, maxWidth: 400)

      VSplitView {
        ChartEditor(document: document)
          .frame(minHeight: 240)

        HSplitView {
          SchematicView(spec: document.design.spec, plan: document.derived.plan, units: units)
            .frame(minWidth: 240)
          PatternView(lines: document.derived.pattern)
            .frame(minWidth: 280)
        }
        .frame(minHeight: 200)
      }
    }
    .toolbar {
      ToolbarItem {
        Picker("Units", selection: $units) {
          ForEach(Units.allCases, id: \.self) { Text($0.lengthLabel) }
        }
        .pickerStyle(.segmented)
      }
    }
  }
}

#Preview {
  ContentView(document: KnitDocument())
}
