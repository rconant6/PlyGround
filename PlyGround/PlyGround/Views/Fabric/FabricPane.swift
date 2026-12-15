//
//  FabricPane.swift
//  PlyGround
//
//  Created by Randy Conant on 12/14/26.
//

import PlyCore
import PlyRender
import SwiftUI

/// The center pane in fabric mode: the piece as fabric with its yarn color, or why it can't be sized.
struct FabricPane: View {
  let derived: Derived
  @State private var yarn = Color(red: 0.92, green: 0.88, blue: 0.80)  // undyed wool cream

  var body: some View {
    switch derived.plan {
    case .failure(let error):
      ContentUnavailableView(
        "Can't size this",
        systemImage: "exclamationmark.triangle",
        description: Text(error.errorDescription ?? ""),
      )
    case .success:
      if let fabric = derived.fabric {
        FabricView(fabric: fabric, palette: Palette(yarn: yarn.srgb))
          .overlay(alignment: .bottomLeading) {
            HStack {
              ColorPicker("Yarn", selection: $yarn, supportsOpacity: false)
              Text("Drag to move · pinch to zoom · double-click to fit").foregroundStyle(.secondary)
            }
            .padding(8)
            .background(.regularMaterial, in: .rect(cornerRadius: 8))
            .padding()
          }
      } else {
        // derive builds a fabric whenever the plan succeeds, so this shouldn't show
        ContentUnavailableView("Nothing to draw", systemImage: "square.dashed")
      }
    }
  }
}

// #Preview { KnitDocument().derived }

extension Color {
  /// The color as sRGB components with alpha 1, the form Palette takes. SwiftUI resolves it, so there's no
  /// NSColor/UIColor step; a picked color doesn't depend on the environment, so the default one serves.
  fileprivate var srgb: SIMD4<Float> {
    let c = resolve(in: EnvironmentValues())
    return SIMD4(c.red, c.green, c.blue, 1)
  }
}
