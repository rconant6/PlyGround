//
//  ModelMTKView.swift
//  PlyKit
//
//  Created by Randy Conant on 12/17/26.
//

import AppKit
import MetalKit

/// The model's view: drag to turn, scroll or pinch to zoom, double-click to reset.
public final class ModelMTKView: MTKView {
  weak var renderer: ModelRenderer?

  override public func mouseDragged(with event: NSEvent) {
    // deltaY is + going down; orbit wants + going up.
    renderer?.orbit(byPoints: [Float(event.deltaX), Float(-event.deltaY)])
    needsDisplay = true
  }
  override public func scrollWheel(with event: NSEvent) {
    // A factor, never 0 or negative: scrolling up (+) is closer, down is farther, and equal
    // scrolls each way cancel out.
    renderer?.zoom(by: exp(Float(event.scrollingDeltaY) * 0.01))
    needsDisplay = true
  }
  override public func magnify(with event: NSEvent) {
    renderer?.zoom(by: 1 + Float(event.magnification))
    needsDisplay = true
  }
  override public func mouseDown(with event: NSEvent) {
    if event.clickCount == 2 {
      renderer?.reset()
      needsDisplay = true
    } else {
      super.mouseDown(with: event)
    }
  }

  override public func viewDidChangeEffectiveAppearance() {
    super.viewDidChangeEffectiveAppearance()
    effectiveAppearance.performAsCurrentDrawingAppearance {
      guard let c = NSColor.windowBackgroundColor.usingColorSpace(.sRGB) else { return }
      clearColor = MTLClearColor(
        red: c.redComponent,
        green: c.greenComponent,
        blue: c.blueComponent,
        alpha: 1,
      )
    }
    needsDisplay = true
  }
}
