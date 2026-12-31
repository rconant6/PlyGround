//
//  FabricRenderer.swift
//  PlyKit
//
//  Created by Randy Conant on 12/14/26.
//

import MetalKit

/// Draws FabricGeometry. Owns the GPU objects and the camera; the view owns the renderer.
@MainActor
public final class FabricRenderer: NSObject, MTKViewDelegate {
  public let device: MTLDevice
  private let queue: MTLCommandQueue
  private let pipeline: MTLRenderPipelineState
  private let markPipeline: MTLRenderPipelineState  // blends, so the stitches show around a mark
  private var instances: MTLBuffer?  // nil while there is nothing to draw
  private var instanceCount: Int
  private var marks: MTLBuffer?  // nil when the fabric has none
  private var markCount: Int
  private var stitchSize: SIMD2<Float>
  public private(set) var pieceSize: SIMD2<Float>
  public private(set) var camera: FabricCamera
  public private(set) var followsFit: Bool  // true until a pan or zoom; fit and a new size set it again
  public var palette: Palette  // read at each draw, so changing it only needs a redraw

  static let cream = SIMD4<Float>(0.92, 0.88, 0.80, 1)  // undyed wool, until the app sets the palette

  /// `pixelFormat` must be the format of every target it draws into.
  public init(device: MTLDevice, pixelFormat: MTLPixelFormat) throws(RenderError) {
    let library = try Self.makeLibrary(device: device)
    guard let v = library.makeFunction(name: "stitchVertex"),
      let f = library.makeFunction(name: "stitchFragment"),
      let markV = library.makeFunction(name: "markVertex"),
      let markF = library.makeFunction(name: "markFragment")
    else { throw .pipeline("missing function") }

    let desc = MTLRenderPipelineDescriptor()
    desc.vertexFunction = v
    desc.fragmentFunction = f
    desc.colorAttachments[0].pixelFormat = pixelFormat  // no blending: cells are opaque

    let markDesc = MTLRenderPipelineDescriptor()
    markDesc.vertexFunction = markV
    markDesc.fragmentFunction = markF
    // new · alpha + old · (1 − alpha): where a mark's alpha is 0, the stitches stay
    let target = markDesc.colorAttachments[0]!
    target.pixelFormat = pixelFormat
    target.isBlendingEnabled = true
    target.sourceRGBBlendFactor = .sourceAlpha
    target.destinationRGBBlendFactor = .oneMinusSourceAlpha
    target.sourceAlphaBlendFactor = .one
    target.destinationAlphaBlendFactor = .oneMinusSourceAlpha

    do {
      self.pipeline = try device.makeRenderPipelineState(descriptor: desc)
      self.markPipeline = try device.makeRenderPipelineState(descriptor: markDesc)
    } catch {
      throw .pipeline(String(describing: error))
    }

    guard let queue = device.makeCommandQueue() else { throw .noQueue }
    self.device = device
    self.queue = queue  // the guard's queue is a new local
    self.stitchSize = .zero
    self.pieceSize = .zero
    self.palette = Palette(yarn: Self.cream)
    self.camera = .fit(.zero, in: .zero)
    self.followsFit = true
    self.instanceCount = 0
    self.markCount = 0
  }

  /// The compiled fabric shaders. Apart from init so the tests can compile them alone.
  static func makeLibrary(device: MTLDevice) throws(RenderError) -> MTLLibrary {
    try ShaderLibrary.make(device: device, named: "FabricShaders")
  }

  /// A new fabric. Rebuilds the instance and mark buffers; a different size makes the camera follow the fit again.
  public func show(_ geometry: FabricGeometry) {
    if geometry.size != pieceSize { followsFit = true }
    pieceSize = geometry.size
    stitchSize = geometry.stitchSize
    instanceCount = geometry.instances.count
    instances = buffer(of: geometry.instances)
    markCount = geometry.marks.count
    marks = buffer(of: geometry.marks)
  }

  /// The array's bytes in a shared buffer. Nil for an empty array: Metal refuses a length of 0.
  private func buffer<T>(of values: [T]) -> MTLBuffer? {
    guard !values.isEmpty else { return nil }
    return values.withUnsafeBytes {
      device.makeBuffer(bytes: $0.baseAddress!, length: $0.count, options: .storageModeShared)
    }
  }

  /// Moves the piece with the pointer, y up. The camera stops following the fit.
  public func pan(byPoints d: SIMD2<Float>) {
    followsFit = false
    camera.pan(byPoints: d)
  }
  /// Zooms in by `factor` (> 1 is closer) around a view point, and out to at most twice the fitted view. The
  /// camera stops following the fit.
  public func zoom(
    by factor: Float,
    around point: SIMD2<Float>,
    viewSize: SIMD2<Float>,
  ) {
    followsFit = false
    let farthest = 2 * FabricCamera.fit(pieceSize, in: viewSize).cmPerPoint
    camera.zoom(by: factor, around: point, viewSize: viewSize, farthest: farthest)
  }
  /// Back to the whole piece in view, and following the view's size, from the next draw.
  public func fit() {
    followsFit = true
  }
  /// Encodes one frame with the camera it follows: the fit, or where the user panned and zoomed.
  func encode(
    _ pass: MTLRenderPassDescriptor,
    viewSize: SIMD2<Float>,
    into commands: MTLCommandBuffer,
  ) {
    if followsFit { camera = .fit(pieceSize, in: viewSize) }
    encode(pass, camera: camera, viewSize: viewSize, into: commands)
  }

  /// Encodes one frame through the given camera: the fabric texture's exact framing.
  func encode(
    _ pass: MTLRenderPassDescriptor,
    camera: FabricCamera,
    viewSize: SIMD2<Float>,
    into commands: MTLCommandBuffer,
  ) {
    guard let enc = commands.makeRenderCommandEncoder(descriptor: pass) else { return }
    if let instances, instanceCount > 0 {
      var u = FabricUniforms(
        viewProjection: camera.viewProjection(viewSize: viewSize),
        stitchSize: stitchSize,
      )
      enc.setRenderPipelineState(pipeline)
      enc.setVertexBuffer(instances, offset: 0, index: 0)
      enc.setVertexBytes(&u, length: MemoryLayout<FabricUniforms>.stride, index: 1)
      enc.setFragmentBytes(palette.padded, length: Palette.capacity * 16, index: 0)
      enc.drawPrimitives(
        type: .triangleStrip,
        vertexStart: 0,
        vertexCount: 4,
        instanceCount: instanceCount,
      )

      // The uniforms and the palette stay set. Instances draw in order, so a later mark covers an earlier one.
      if let marks, markCount > 0 {
        enc.setRenderPipelineState(markPipeline)
        enc.setVertexBuffer(marks, offset: 0, index: 0)
        enc.drawPrimitives(
          type: .triangleStrip,
          vertexStart: 0,
          vertexCount: 4,
          instanceCount: markCount,
        )
      }
    }
    enc.endEncoding()  // always: the pass's clear runs even with nothing to draw
  }
}

/// MTKViewDelegate: a draw when the view asks for one, and another when its size changes.
extension FabricRenderer {
  public func draw(in view: MTKView) {
    guard let pass = view.currentRenderPassDescriptor, let drawable = view.currentDrawable,
      let commands = queue.makeCommandBuffer()
    else { return }
    encode(
      pass,
      viewSize: SIMD2(Float(view.bounds.width), Float(view.bounds.height)),
      into: commands,
    )
    commands.present(drawable)
    commands.commit()
  }

  public func mtkView(_ view: MTKView, drawableSizeWillChange size: CGSize) {
    view.setNeedsDisplay(view.bounds)
  }
}
