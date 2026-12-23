//
//  PaintInput.swift
//  PlyGround
//
//  Created by Randy Conant on 12/18/26.
//

import SwiftUI

/// How a drag paints the chart: the mouse on the Mac; on the iPad the Pencil and a pointer, and a finger
/// only when `fingerPaints`. Points are in the chart canvas's own space.
struct PaintInput: ViewModifier {
  let fingerPaints: Bool  // iPad only; ignored on the Mac
  let paint: (CGPoint) -> Void  // each point of a stroke
  let end: () -> Void  // the stroke is over: commit it

  func body(content: Content) -> some View {
    #if os(macOS)
      content.gesture(
        DragGesture(minimumDistance: 0, coordinateSpace: .local)
          .onChanged { paint($0.location) }
          .onEnded { _ in end() }
      )
    #else
      content.gesture(PencilPaintGesture(fingerPaints: fingerPaints, paint: paint, end: end))
    #endif
  }
}
