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
public struct ModelView {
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

  /// makeNSView's and makeUIView's shared body: the view and its renderer. On the main actor, as
  /// the representable methods are: a conformance in an extension doesn't lend the struct its
  /// isolation.
  @MainActor func makeView(coordinator: Coordinator) -> ModelMTKView {
    let device = MTLCreateSystemDefaultDevice()!
    let view = ModelMTKView(frame: .zero, device: device)
    view.colorPixelFormat = .bgra8Unorm
    view.depthStencilPixelFormat = .depth32Float  // nearer surfaces hide farther ones
    view.sampleCount = 4  // 4× multisampling: smooth silhouettes
    view.isPaused = true
    view.enableSetNeedsDisplay = true  // only draw when told
    view.clearToBackground()  // the first clear color
    view.preferredFramesPerSecond = 120

    do {
      // The pipeline must match the view's formats and sample count, or Metal rejects the draw.
      let r = try ModelRenderer(
        device: device,
        pixelFormat: view.colorPixelFormat,
        depthFormat: view.depthStencilPixelFormat,
        sampleCount: view.sampleCount,
      )
      coordinator.renderer = r
      view.delegate = r
      view.renderer = r
    } catch {
      Logger(subsystem: "PlyRender", category: "shaders").error("\(error)")
      assertionFailure("ModelRenderer: \(error)")
    }

    return view
  }

  /// updateNSView's and updateUIView's shared body.
  @MainActor func update(_ view: ModelMTKView, coordinator: Coordinator) {
    guard let r = coordinator.renderer else { return }
    // Building the scene drapes the meshes and draws the fabric's texture: only when something
    // changed.
    let now = Shown(fabric: fabric, plan: plan, palette: palette, figure: figure)
    if coordinator.shown != now {
      do {
        try r.show(ModelScene(fabric: fabric, plan: plan, palette: palette, figure: figure))
      } catch {
        Logger(subsystem: "PlyRender", category: "model").error("\(error)")
      }
      coordinator.shown = now
    }
    view.setNeedsDisplay(view.bounds)
  }

  /// What outlives each ModelView value: SwiftUI makes a new one on every update.
  @MainActor public final class Coordinator {
    var renderer: ModelRenderer?
    var shown: Shown?  // what the renderer has: compared before rebuilding
  }

  /// Everything a scene is built from, as one value to compare.
  struct Shown: Hashable {
    let fabric: Fabric
    let plan: Plan
    let palette: Palette
    let figure: Figure
  }
}

#if os(macOS)
  extension ModelView: NSViewRepresentable {
    public func makeNSView(context: Context) -> ModelMTKView {
      makeView(coordinator: context.coordinator)
    }

    public func updateNSView(_ view: ModelMTKView, context: Context) {
      update(view, coordinator: context.coordinator)
    }
  }
#else
  extension ModelView: UIViewRepresentable {
    public func makeUIView(context: Context) -> ModelMTKView {
      let view = makeView(coordinator: context.coordinator)
      view.installGestures()
      return view
    }

    public func updateUIView(_ view: ModelMTKView, context: Context) {
      update(view, coordinator: context.coordinator)
    }
  }
#endif
