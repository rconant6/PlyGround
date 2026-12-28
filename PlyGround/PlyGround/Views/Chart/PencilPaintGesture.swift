//
//  PencilPaintGesture.swift
//  PlyGround
//
//  Created by Randy Conant on 12/18/26.
//

#if os(iOS)
  import SwiftUI
  import UIKit

  /// A UIKit recognizer in SwiftUI that sees only the touch types that paint, so a finger still scrolls.
  /// A long press of zero duration: it starts the moment the Pencil lands, where a pan waits for movement.
  struct PencilPaintGesture: UIGestureRecognizerRepresentable {
    let fingerPaints: Bool
    let paint: (CGPoint) -> Void
    let end: () -> Void

    /// What paints: the Pencil and a pointer, and a finger when it's allowed.
    private var touchTypes: [NSNumber] {
      let types: [UITouch.TouchType] =
        [.pencil, .indirectPointer] + (fingerPaints ? [.direct] : [])
      return types.map { NSNumber(value: $0.rawValue) }
    }

    func makeUIGestureRecognizer(context: Context) -> UILongPressGestureRecognizer {
      let g = UILongPressGestureRecognizer()
      g.minimumPressDuration = 0
      g.allowableMovement = .greatestFiniteMagnitude
      g.allowedTouchTypes = touchTypes

      return g
    }

    func updateUIGestureRecognizer(_ g: UILongPressGestureRecognizer, context: Context) {
      g.allowedTouchTypes = touchTypes
    }

    func handleUIGestureRecognizerAction(_ g: UILongPressGestureRecognizer, context: Context) {
      switch g.state {
      case .began, .changed: paint(context.converter.localLocation)  // in the canvas's space
      case .ended, .cancelled, .failed: end()
      default: break
      }
    }
  }

#endif  // os(iOS)
