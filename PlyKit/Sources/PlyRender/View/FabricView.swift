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
public struct FabricView: NSViewRepresentable {
  public let fabric: Fabric
  public let palette: Palette

  public init(fabric: Fabric, palette: Palette) {
    self.fabric = fabric
    self.palette = palette
  }

  public func makeCoordinator() -> Coordinator {
    Coordinator()
  }

  public func makeNSView(context: Context) -> FabricMTKView {
    let device = MTLCreateSystemDefaultDevice()!
    let view = FabricMTKView(frame: .zero, device: device)
    view.colorPixelFormat = .bgra8Unorm
    view.isPaused = true
    view.enableSetNeedsDisplay = true  // only draw when told
    view.viewDidChangeEffectiveAppearance()  // the first clear color gets set
    view.preferredFramesPerSecond = 120

    do {
      let r = try FabricRenderer(device: device, pixelFormat: view.colorPixelFormat)
      context.coordinator.renderer = r
      view.delegate = r
      view.renderer = r
    } catch {
      Logger(subsystem: "PlyRender", category: "shaders").error("\(error)")
      assertionFailure("FabricRenderer: \(error)")
    }

    return view as FabricMTKView
  }

  public func updateNSView(_ nsView: FabricMTKView, context: Context) {
    guard let r = context.coordinator.renderer else { return }
    if context.coordinator.shown != fabric {
      r.show(FabricGeometry(fabric: fabric))
      context.coordinator.shown = fabric
    }

    r.palette = palette
    nsView.needsDisplay = true
  }

  @MainActor public final class Coordinator {
    var renderer: FabricRenderer?
    var shown: Fabric?
  }
}
