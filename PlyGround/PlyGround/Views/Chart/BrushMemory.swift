//
//  BrushMemory.swift
//  PlyGround
//
//  Created by Randy Conant on 12/17/26.
//

import SwiftUI

/// The brush and the one before it, and what the Pencil's double-tap and squeeze do to them.
/// A value, so the tests run it without a view.
struct BrushMemory: Equatable {
  private(set) var current: ChartBrush
  private(set) var previous: ChartBrush

  init(_ brush: ChartBrush) {
    self.current = brush
    self.previous = brush
  }

  /// A new brush from the bar: the old one becomes previous.
  /// Picking the current brush changes nothing.
  mutating func pick(_ brush: ChartBrush) {
    guard brush != current else { return }
    previous = current
    current = brush
  }

  /// The Pencil's double-tap, by the user's setting. Returns true when the brush palette should open.
  mutating func doubleTap(_ action: PencilPreferredAction) -> Bool {
    switch action {
    case .switchPrevious:
      swap(&current, &previous)
      return false
    case .switchEraser:
      if current == .eraser { swap(&current, &previous) } else { pick(.eraser) }
      return false
    default:
      return Self.opensPalette(action)
    }
  }

  /// Whether a squeeze, by the user's setting, opens the brush palette.
  static func squeezeOpensPalette(_ action: PencilPreferredAction) -> Bool {
    opensPalette(action)
  }

  /// Whether this action opens a palette: color, ink attributes or the contextual one.
  private static func opensPalette(_ action: PencilPreferredAction) -> Bool {
    action == .showColorPalette
      || action == .showInkAttributes
      || action == .showContextualPalette
  }
}
