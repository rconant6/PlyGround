//
//  MTKView+Background.swift
//  PlyKit
//
//  Created by Randy Conant on 12/16/26.
//

import MetalKit

extension MTKView {
  /// Clears to the window's background color in the current light or dark mode, so the view sits in
  /// its window without a frame.
  func clearToBackground() {
    #if os(macOS)
      effectiveAppearance.performAsCurrentDrawingAppearance {
        guard let c = NSColor.windowBackgroundColor.usingColorSpace(.sRGB) else { return }
        clearColor = MTKView.clear(from: c.cgColor)
      }
    #else
      let c = UIColor.systemBackground.resolvedColor(with: traitCollection)
      clearColor = MTKView.clear(from: c.cgColor)
    #endif
  }
  /// The same color, as Metal wants it.
  private static func clear(from c: CGColor) -> MTLClearColor {
    let s =
      c.converted(to: CGColorSpace(name: CGColorSpace.sRGB)!, intent: .defaultIntent, options: nil)
      ?? c
    let comps = s.components!

    return MTLClearColor(red: comps[0], green: comps[1], blue: comps[2], alpha: 1)
  }
}
