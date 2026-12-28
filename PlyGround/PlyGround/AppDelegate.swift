//
//  AppDelegate.swift
//  PlyGround
//
// The Dock is a Mac thing: on the iPad this file compiles to nothing.
#if os(macOS)
  import AppKit

  /// Keeps the running app's Dock tile in the system icon style (light, dark, tinted).
  ///
  /// Why this exists: AppIcon.icon compiles into Assets.car with every appearance, and Finder and
  /// the Dock use those while the app isn't running (dark shows correctly there). A *running* app's
  /// Dock tile is instead NSApp.applicationIconImage, which AppKit loads from AppIcon.icns, a
  /// light-only fallback Xcode always writes for an .icon (no build setting removes it).
  /// So at launch, and whenever the app becomes active (the style may have changed), we ask Icon
  /// Services for the app's icon, which honors System Settings > Appearance > Icon & widget style,
  /// draw it into a fixed bitmap, and hand that to the Dock.
  final class AppDelegate: NSObject, NSApplicationDelegate {
    func applicationDidFinishLaunching(_ notification: Notification) {
      Self.syncDockIcon()
    }

    func applicationDidBecomeActive(_ notification: Notification) {
      Self.syncDockIcon()
    }

    /// Hands the Dock the icon in the current style.
    private static func syncDockIcon() {
      let styled = NSWorkspace.shared.icon(forFile: Bundle.main.bundlePath)
      // Draw once into a bitmap: the Dock gets fixed pixels, not an image it re-resolves later.
      let side = 1024
      let image = NSImage(size: NSSize(width: side, height: side), flipped: false) { rect in
        styled.draw(in: rect)
        return true
      }
      guard let rep = image.bitmapRepresentation(side: side) else { return }
      let flat = NSImage(size: NSSize(width: side, height: side))
      flat.addRepresentation(rep)
      NSApp.applicationIconImage = flat
    }
  }

  extension NSImage {
    /// Renders the image at `side` × `side` pixels.
    fileprivate func bitmapRepresentation(side: Int) -> NSBitmapImageRep? {
      guard
        let rep = NSBitmapImageRep(
          bitmapDataPlanes: nil,
          pixelsWide: side,
          pixelsHigh: side,
          bitsPerSample: 8,
          samplesPerPixel: 4,
          hasAlpha: true,
          isPlanar: false,
          colorSpaceName: .deviceRGB,
          bytesPerRow: 0,
          bitsPerPixel: 0,
        )
      else { return nil }
      NSGraphicsContext.saveGraphicsState()
      NSGraphicsContext.current = NSGraphicsContext(bitmapImageRep: rep)
      draw(in: NSRect(x: 0, y: 0, width: side, height: side))
      NSGraphicsContext.restoreGraphicsState()
      return rep
    }
  }
#endif
