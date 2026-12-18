//
//  ModelMTKView.swift
//  PlyKit
//
//  Created by Randy Conant on 12/17/26.
//

import MetalKit

#if os(macOS)
  import AppKit
#else
  import UIKit
#endif

/// The model's view: drag to turn, scroll or pinch to zoom, double-click (double-tap) to reset.
public final class ModelMTKView: MTKView {
  weak var renderer: ModelRenderer?

  #if os(macOS)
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
      clearToBackground()
      needsDisplay = true
    }
  #else
    /// Called once by ModelView: pan, pinch and double-tap, and the clear color following light and dark.
    func installGestures() {
      let pan = UIPanGestureRecognizer(target: self, action: #selector(panned))
      pan.maximumNumberOfTouches = 1
      let pinch = UIPinchGestureRecognizer(target: self, action: #selector(pinched))
      let tap = UITapGestureRecognizer(target: self, action: #selector(doubleTapped))
      tap.numberOfTapsRequired = 2

      pan.delegate = self
      pinch.delegate = self
      addGestureRecognizer(pan)
      addGestureRecognizer(pinch)
      addGestureRecognizer(tap)

      // Light and dark: UIKit has no viewDidChangeEffectiveAppearance, so ask to be told.
      registerForTraitChanges([UITraitUserInterfaceStyle.self]) { (view: ModelMTKView, _) in
        view.clearToBackground()
        view.setNeedsDisplay(view.bounds)
      }
      clearToBackground()
    }

    /// The change since the last call, then reset, so each call turns by one step.
    @objc private func panned(_ g: UIPanGestureRecognizer) {
      let t = g.translation(in: self)
      // A finger moving down is -y, as the Mac's drag passes it: the same turn on both.
      renderer?.orbit(byPoints: [Float(t.x), -Float(t.y)])
      g.setTranslation(.zero, in: self)
      setNeedsDisplay(bounds)
    }
    /// Scale is the spread since the last reset: above 1 the fingers moved apart, so zoom in.
    @objc private func pinched(_ g: UIPinchGestureRecognizer) {
      renderer?.zoom(by: Float(g.scale))
      g.scale = 1
      setNeedsDisplay(bounds)
    }
    @objc private func doubleTapped(_ g: UITapGestureRecognizer) {
      renderer?.reset()
      setNeedsDisplay(bounds)
    }
  #endif
}

#if os(iOS)
  /// Pan and pinch run together: two fingers can move and zoom in one motion.
  extension ModelMTKView: UIGestureRecognizerDelegate {
    public func gestureRecognizer(
      _ g: UIGestureRecognizer,
      shouldRecognizeSimultaneouslyWith other: UIGestureRecognizer,
    ) -> Bool {
      true
    }
  }
#endif
