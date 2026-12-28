//
//  FabricMTKView.swift
//  PlyKit
//
//  Created by Randy Conant on 12/14/26.
//
import MetalKit

#if os(macOS)
  import AppKit
#else
  import UIKit
#endif

/// The fabric's view: drag or scroll to move, pinch or ⌘-scroll (or a plain mouse wheel) to zoom, double-click
/// (double-tap) to fit. It owns nothing; the renderer it points at does the work.
public final class FabricMTKView: MTKView {
  weak var renderer: FabricRenderer?
  private var viewSize: SIMD2<Float> { SIMD2(Float(bounds.width), Float(bounds.height)) }

  #if os(macOS)
    /// The pointer in view points. A Mac view's y is already up, FabricCamera's way.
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
      clearToBackground()
      needsDisplay = true
    }
  #else
    /// Called once by FabricView: pan, pinch and double-tap, and the clear color following light and dark.
    func installGestures() {
      let pan = UIPanGestureRecognizer(target: self, action: #selector(panned))
      pan.maximumNumberOfTouches = 2
      let pinch = UIPinchGestureRecognizer(target: self, action: #selector(pinched))
      let tap = UITapGestureRecognizer(target: self, action: #selector(doubleTapped))
      tap.numberOfTapsRequired = 2

      pan.delegate = self
      pinch.delegate = self
      addGestureRecognizer(pan)
      addGestureRecognizer(pinch)
      addGestureRecognizer(tap)

      // Light and dark: UIKit has no viewDidChangeEffectiveAppearance, so ask to be told.
      registerForTraitChanges([UITraitUserInterfaceStyle.self]) { (view: FabricMTKView, _) in
        view.clearToBackground()
        view.setNeedsDisplay(view.bounds)
      }
      clearToBackground()
    }
    /// A touch point, flipped to y up: FabricCamera's way up.
    private func point(_ p: CGPoint) -> SIMD2<Float> {
      [Float(p.x), Float(bounds.height - p.y)]
    }
    /// The change since the last call, then reset, so each call moves by one step.
    @objc private func panned(_ g: UIPanGestureRecognizer) {
      let t = g.translation(in: self)
      renderer?.pan(byPoints: [Float(t.x), -Float(t.y)])
      g.setTranslation(.zero, in: self)
      setNeedsDisplay(bounds)
    }
    /// Scale is the spread since the last reset: above 1 the fingers moved apart, so zoom in.
    @objc private func pinched(_ g: UIPinchGestureRecognizer) {
      renderer?.zoom(by: Float(g.scale), around: point(g.location(in: self)), viewSize: viewSize)
      g.scale = 1
      setNeedsDisplay(bounds)
    }
    @objc private func doubleTapped(_ g: UITapGestureRecognizer) {
      renderer?.fit()
      setNeedsDisplay(bounds)
    }
  #endif
}

#if os(iOS)
  /// Pan and pinch run together: two fingers can move and zoom in one motion.
  extension FabricMTKView: UIGestureRecognizerDelegate {
    public func gestureRecognizer(
      _ g: UIGestureRecognizer,
      shouldRecognizeSimultaneouslyWith other: UIGestureRecognizer,
    ) -> Bool {
      true
    }
  }
#endif
