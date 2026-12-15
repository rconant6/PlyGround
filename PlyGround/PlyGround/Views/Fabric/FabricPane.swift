//
//  FabricPane.swift
//  PlyGround
//
//  Created by Randy Conant on 12/14/26.
//

import PlyCore
import PlyRender
import SwiftUI

/// The center pane in fabric mode: the piece as fabric in the design's colors, or why it can't be sized.
struct FabricPane: View {
  let derived: Derived
  let colors: [YarnColor]  // the design's palette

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
        FabricView(fabric: fabric, palette: Palette(colors: colors))
          .overlay(alignment: .bottomLeading) {
            Text("Drag to move · pinch to zoom · double-click to fit")
              .foregroundStyle(.secondary)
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

#Preview {
  let design = Design()
  FabricPane(derived: design.derive(), colors: design.materials.colors)
    .frame(width: 600, height: 500)
}
