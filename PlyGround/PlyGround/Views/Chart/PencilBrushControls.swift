//
//  PencilBrushControls.swift
//  PlyGround
//
//  Created by Randy Conant on 12/18/26.
//

import PlyCore
import SwiftUI

/// The Pencil's double-tap and squeeze on the chart, and the brush palette they open at the tip.
struct PencilBrushControls: ViewModifier {
  @Binding var memory: BrushMemory

  let colors: [YarnColor]

  @Environment(\.preferredPencilDoubleTapAction) private var doubleTapAction
  @Environment(\.preferredPencilSqueezeAction) private var squeezeAction

  @State private var showPalette = false

  // where the palette points: the Pencil's tip
  @State private var anchor: UnitPoint = .bottom

  func body(content: Content) -> some View {
    content
      .onPencilDoubleTap { v in if memory.doubleTap(doubleTapAction) { open(at: v.hoverPose) } }
      .onPencilSqueeze { phase in
        if case .ended(let v) = phase, BrushMemory.squeezeOpensPalette(squeezeAction) {
          open(at: v.hoverPose)
        }
      }
      .popover(isPresented: $showPalette, attachmentAnchor: .point(anchor)) {
        BrushBar(
          brush: Binding(
            get: { memory.current },
            set: {
              memory.pick($0)
              showPalette = false  // a pick closes it
            },
          ),
          colors: colors,
        )
        .padding()
      }
  }

  /// Opens the palette at the Pencil's tip, or at the bottom when it isn't hovering.
  private func open(at pose: PencilHoverPose?) {
    anchor = pose?.anchor ?? .bottom
    showPalette = true
  }
}
