//
//  FabricMTKView.swift
//  PlyKit
//
//  Created by Randy Conant on 12/14/26.
//

import AppKit
import MetalKit

/// The Metal view that takes the gestures. It owns nothing; the renderer it points at does the work.
public final class FabricMTKView: MTKView {
  weak var renderer: FabricRenderer?

  private var viewSize: SIMD2<Float> { SIMD2(Float(bounds.width), Float(bounds.height)) }

  private func point(_ e: NSEvent) -> SIMD2<Float> {
    let p = convert(e.locationInWindow, from: nil)
    return SIMD2(Float(p.x), Float(p.y))
  }

  override public func scrollWheel(with event: NSEvent) {
    guard let renderer else { return }
    if event.modifierFlags.contains(.command) || !event.hasPreciseScrollingDeltas {
      renderer.zoom(
        by: exp(Float(event.scrollingDeltaY) * 0.01),
        around: point(event),
        viewSize: viewSize,
      )
    } else {
      renderer.pan(byPoints: SIMD2(Float(event.scrollingDeltaX), -Float(event.scrollingDeltaY)))
    }
    needsDisplay = true
  }

  override public func magnify(with event: NSEvent) {
    renderer?.zoom(by: 1 + Float(event.magnification), around: point(event), viewSize: viewSize)
    needsDisplay = true
  }

  override public func mouseDragged(with event: NSEvent) {
    renderer?.pan(byPoints: SIMD2(Float(event.deltaX), -Float(event.deltaY)))
    needsDisplay = true
  }

  override public func mouseDown(with event: NSEvent) {
    if event.clickCount == 2 {
      renderer?.fit()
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
