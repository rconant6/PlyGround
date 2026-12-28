//
//  FabricView.swift
//  PlyKit
//
//  Created by Randy Conant on 12/14/26.
//

import OSLog
import PlyCore
import SwiftUI

/// A fabric, drawn. Pans, zooms and fits by itself; redraws only when something changes.
public struct FabricView {
  public let fabric: Fabric
  public let palette: Palette

  public init(fabric: Fabric, palette: Palette) {
    self.fabric = fabric
    self.palette = palette
  }

  public func makeCoordinator() -> Coordinator {
    Coordinator()
  }

  /// makeNSView's and makeUIView's shared body: the view and its renderer. On the main actor, as
  /// the representable methods are: a conformance in an extension doesn't lend the struct its
  /// isolation.
  @MainActor func makeView(coordinator: Coordinator) -> FabricMTKView {
    let device = MTLCreateSystemDefaultDevice()!
    let view = FabricMTKView(frame: .zero, device: device)
    view.colorPixelFormat = .bgra8Unorm
    view.isPaused = true
    view.enableSetNeedsDisplay = true  // only draw when told
    view.clearToBackground()  // the first clear color
    view.preferredFramesPerSecond = 120

    do {
      let r = try FabricRenderer(device: device, pixelFormat: view.colorPixelFormat)
      coordinator.renderer = r
      view.delegate = r
      view.renderer = r
    } catch {
      Logger(subsystem: "PlyRender", category: "shaders").error("\(error)")
      assertionFailure("FabricRenderer: \(error)")
    }

    return view
  }

  /// updateNSView's and updateUIView's shared body: a new fabric is rebuilt, a new palette only
  /// redrawn.
  @MainActor func update(_ view: FabricMTKView, coordinator: Coordinator) {
    guard let r = coordinator.renderer else { return }
    if coordinator.shown != fabric {
      r.show(FabricGeometry(fabric: fabric))
      coordinator.shown = fabric
    }

    r.palette = palette
    view.setNeedsDisplay(view.bounds)
  }

  /// What outlives each FabricView value: SwiftUI makes a new one on every update.
  @MainActor public final class Coordinator {
    var renderer: FabricRenderer?
    var shown: Fabric?  // what the renderer has: compared before rebuilding
  }
}

#if os(macOS)
  extension FabricView: NSViewRepresentable {
    public func makeNSView(context: Context) -> FabricMTKView {
      makeView(coordinator: context.coordinator)
    }

    public func updateNSView(_ view: FabricMTKView, context: Context) {
      update(view, coordinator: context.coordinator)
    }
  }
#else
  extension FabricView: UIViewRepresentable {
    public func makeUIView(context: Context) -> FabricMTKView {
      let view = makeView(coordinator: context.coordinator)
      view.installGestures()
      return view
    }

    public func updateUIView(_ view: FabricMTKView, context: Context) {
      update(view, coordinator: context.coordinator)
    }
  }
#endif
