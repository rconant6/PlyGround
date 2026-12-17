//
//  ModelView.swift
//  PlyKit
//
//  Created by Randy Conant on 12/17/26.
//

import OSLog
import PlyCore
import SwiftUI

/// The piece on the figure, in SwiftUI. Rebuilds the scene only when what it shows changes.
public struct ModelView: NSViewRepresentable {
  public let fabric: Fabric
  public let plan: Plan
  public let palette: Palette
  public let figure: Figure

  public init(fabric: Fabric, plan: Plan, palette: Palette, figure: Figure) {
    self.fabric = fabric
    self.plan = plan
    self.palette = palette
    self.figure = figure
  }

  public func makeCoordinator() -> Coordinator {
    Coordinator()
  }

  public func makeNSView(context: Context) -> ModelMTKView {
    let device = MTLCreateSystemDefaultDevice()!
    let view = ModelMTKView(frame: .zero, device: device)
    view.colorPixelFormat = .bgra8Unorm
    view.depthStencilPixelFormat = .depth32Float  // nearer surfaces hide farther ones
    view.sampleCount = 4  // 4× multisampling: smooth silhouettes
    view.isPaused = true
    view.enableSetNeedsDisplay = true  // only draw when told
    view.viewDidChangeEffectiveAppearance()  // the first clear color gets set
    view.preferredFramesPerSecond = 120

    do {
      // The pipeline must match the view's formats and sample count, or Metal rejects the draw.
      let r = try ModelRenderer(
        device: device,
        pixelFormat: view.colorPixelFormat,
        depthFormat: view.depthStencilPixelFormat,
        sampleCount: view.sampleCount,
      )
      context.coordinator.renderer = r
      view.delegate = r
      view.renderer = r
    } catch {
      Logger(subsystem: "PlyRender", category: "shaders").error("\(error)")
      assertionFailure("ModelRenderer: \(error)")
    }

    return view
  }

  public func updateNSView(_ nsView: ModelMTKView, context: Context) {
    guard let r = context.coordinator.renderer else { return }
    // Building the scene drapes the meshes and draws the fabric's texture: only when something changed.
    let now = Shown(fabric: fabric, plan: plan, palette: palette, figure: figure)
    if context.coordinator.shown != now {
      do {
        try r.show(ModelScene(fabric: fabric, plan: plan, palette: palette, figure: figure))
      } catch {
        Logger(subsystem: "PlyRender", category: "model").error("\(error)")
      }
      context.coordinator.shown = now
    }
    nsView.needsDisplay = true
  }

  @MainActor public final class Coordinator {
    var renderer: ModelRenderer?
    var shown: Shown?  // what the renderer has: compared before rebuilding
  }

  struct Shown: Hashable {
    let fabric: Fabric
    let plan: Plan
    let palette: Palette
    let figure: Figure
  }
}
