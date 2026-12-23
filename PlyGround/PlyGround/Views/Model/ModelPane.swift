//
//  ModelPane.swift
//  PlyGround
//
//  Created by Randy Conant on 12/17/26.
//

import PlyCore
import PlyRender
import SwiftUI

/// The Model tab: the piece on the figure, or why it can't be shown.
struct ModelPane: View {
  let derived: Derived
  let colors: [YarnColor]  // the design's palette
  let template: Template  // a hat's head size sets the figure's

  var body: some View {
    switch derived.plan {
    case .failure(let error):
      ContentUnavailableView(
        "Can't size this",
        systemImage: "exclamationmark.triangle",
        description: Text(error.errorDescription ?? ""),
      )
    case .success(let plan):
      // PieceMesh has no shawl drape yet (it traps on one), so this check must come first.
      if case .shawl = plan {
        ContentUnavailableView(
          "No model for a shawl yet",
          systemImage: "triangle",
          description: Text("A shawl drapes over the shoulders; the figure can't wear one yet."),
        )
      } else if let fabric = derived.fabric {
        ModelView(fabric: fabric, plan: plan, palette: Palette(colors: colors), figure: figure)
          .overlay(alignment: .bottomLeading) {
            Text("Drag to turn · scroll or pinch to zoom · double-click to reset")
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

  /// A hat is shown on a head of the size it was designed for; every other piece on the standard figure.
  private var figure: Figure {
    if case .hat(let spec) = template { Figure(headCm: Float(spec.headCm)) } else { .standard }
  }
}

#Preview {
  let design = Design()
  ModelPane(derived: design.derive(), colors: design.materials.colors, template: design.template)
    .frame(width: 600, height: 500)
}
