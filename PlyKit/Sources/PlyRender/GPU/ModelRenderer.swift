//
//  ModelRenderer.swift
//  PlyKit
//
//  Created by Randy Conant on 12/16/26.
//

import MetalKit

/// Draws a ModelScene: the figure, and the piece wearing its fabric as a texture. Owns the GPU objects and the
/// camera; the view owns the renderer.
@MainActor
public final class ModelRenderer: NSObject, MTKViewDelegate {
  /// The fragment shader's per-draw values. Same layout as `DrawParams` in ModelShaders.metal: 32 bytes.
  struct DrawParams {
    var tint: SIMD4<Float>
    var textured: UInt32
    var pad0: UInt32 = 0, pad1: UInt32 = 0, pad2: UInt32 = 0
  }
  /// One mesh on the GPU.
  struct Part {
    let vertices: MTLBuffer
    let indices: MTLBuffer
    let count: Int
    let params: DrawParams
  }

  public let device: MTLDevice
  private let queue: MTLCommandQueue
  private let pipeline: MTLRenderPipelineState
  private let depth: MTLDepthStencilState
  private let sampler: MTLSamplerState
  private let fabricRenderer: FabricRenderer  // its own, drawing the texture offscreen
  private var parts: [Part] = []  // the figure, then the piece; empty until show
  private var texture: MTLTexture?
  private var lo = SIMD3<Float>.zero, hi = SIMD3<Float>.zero
  private var aspect: Float = 1  // the last frame's: zoom's farthest is worked out from it
  public private(set) var camera: OrbitCamera
  public private(set) var followsFraming = true  // until an orbit or zoom; reset sets it again

  static let light = normalize(SIMD3<Float>(-0.4, 0.8, 0.6))  // upper front left (look)

  /// The formats and sample count must be those of every pass it draws into, or Metal rejects the draw.
  public init(
    device: MTLDevice,
    pixelFormat: MTLPixelFormat,
    depthFormat: MTLPixelFormat = .depth32Float,
    sampleCount: Int = 1,
  ) throws(RenderError) {
    self.device = device
    let library = try ShaderLibrary.make(device: device, named: "ModelShaders")
    guard let v = library.makeFunction(name: "modelVertex"),
      let f = library.makeFunction(name: "modelFragment")
    else { throw .pipeline("missing function") }

    let desc = MTLRenderPipelineDescriptor()
    desc.vertexFunction = v
    desc.fragmentFunction = f
    desc.colorAttachments[0].pixelFormat = pixelFormat
    desc.depthAttachmentPixelFormat = depthFormat
    desc.rasterSampleCount = sampleCount

    let depthDesc = MTLDepthStencilDescriptor()
    depthDesc.depthCompareFunction = .less
    depthDesc.isDepthWriteEnabled = true
    guard let depthState = device.makeDepthStencilState(descriptor: depthDesc) else {
      throw .pipeline(String("Failed to create DepthStencilState"))
    }
    self.depth = depthState

    do { self.pipeline = try device.makeRenderPipelineState(descriptor: desc) } catch {
      throw .pipeline(String(describing: error))
    }

    let samplerDesc = MTLSamplerDescriptor()
    samplerDesc.minFilter = .linear
    samplerDesc.magFilter = .linear
    samplerDesc.mipFilter = .linear
    samplerDesc.sAddressMode = .clampToEdge
    samplerDesc.tAddressMode = .clampToEdge

    guard let samplerState = device.makeSamplerState(descriptor: samplerDesc) else {
      throw .pipeline(String("Failed to create SamplerState"))
    }
    self.sampler = samplerState

    guard let queue = device.makeCommandQueue() else { throw .noQueue }
    self.queue = queue

    do { self.fabricRenderer = try .init(device: device, pixelFormat: .bgra8Unorm) } catch {
      throw .pipeline(String(describing: error))
    }
    self.camera = .framing(lo: [-20, -20, -20], hi: [20, 20, 20], aspect: 1)

  }

  /// A new scene: uploads both meshes and draws the fabric's texture. The camera stays where it is.
  public func show(_ scene: ModelScene) throws(RenderError) {
    let figure = try self.upload(
      scene.figure,
      params: DrawParams(tint: Mannequin.tint, textured: 0),
    )
    let piece = try self.upload(
      scene.piece,
      params: DrawParams(tint: [1, 1, 1, 1], textured: 1),
    )
    texture = try FabricTexture.make(
      scene.fabric,
      palette: scene.palette,
      with: fabricRenderer,
      queue: queue,
    )
    parts = [figure, piece]
    (lo, hi) = (scene.lo, scene.hi)
  }

  /// Turns the model by a drag in points, y up. The camera stops following the framing.
  public func orbit(byPoints d: SIMD2<Float>) {
    followsFraming = false
    camera.orbit(byPoints: d)
  }
  /// Zooms in by `factor` (> 1 is closer). The camera stops following the framing.
  public func zoom(by factor: Float) {
    followsFraming = false
    // Out to four times the framed distance: far enough to see the piece small, not lose it.
    let far = 4 * OrbitCamera.framing(lo: lo, hi: hi, aspect: aspect).distance
    camera.zoom(by: factor, farthest: far)
  }
  /// Back to the framed view, and following the view's shape, from the next draw.
  public func reset() {
    followsFraming = true
  }

  /// Encodes one frame into a pass with a color and a depth attachment: the view's, or the tests'.
  func encode(
    _ pass: MTLRenderPassDescriptor,
    viewSize: SIMD2<Float>,
    into commands: MTLCommandBuffer,
  ) {
    aspect = viewSize.x / max(viewSize.y, 1)  // kept, for zoom
    if followsFraming { camera = .framing(lo: lo, hi: hi, aspect: aspect) }

    guard let enc = commands.makeRenderCommandEncoder(descriptor: pass) else { return }
    if !parts.isEmpty, let texture {
      var u = ModelUniforms(
        viewProjection: camera.viewProjection(aspect: aspect),
        eye: camera.eye,
        light: Self.light,
      )
      enc.setRenderPipelineState(pipeline)
      enc.setDepthStencilState(depth)
      enc.setCullMode(.none)  // fabric has two sides
      // Both shaders read the uniforms at buffer 1; the whole struct, all 96 bytes.
      enc.setVertexBytes(&u, length: MemoryLayout<ModelUniforms>.stride, index: 1)
      enc.setFragmentBytes(&u, length: MemoryLayout<ModelUniforms>.stride, index: 1)
      // The figure's draw binds these too but never samples them (textured is 0): one pipeline for both.
      enc.setFragmentTexture(texture, index: 0)
      enc.setFragmentSamplerState(sampler, index: 0)

      for part in parts {
        // setFragmentBytes takes a pointer, which needs a var: a copy, since Part's is a let.
        var params = part.params
        enc.setVertexBuffer(part.vertices, offset: 0, index: 0)
        enc.setFragmentBytes(&params, length: MemoryLayout<DrawParams>.stride, index: 0)
        enc.drawIndexedPrimitives(
          type: .triangle,
          indexCount: part.count,
          indexType: .uint32,
          indexBuffer: part.indices,
          indexBufferOffset: 0,
        )
      }
    }
    enc.endEncoding()  // always: the pass's clear runs even with nothing to draw
  }

  /// The mesh in GPU buffers, with its draw's values. Throws .noBuffer, for an empty mesh too.
  private func upload(_ mesh: Mesh, params: DrawParams) throws(RenderError) -> Part {
    // Copied once into shared memory the GPU reads directly (Apple silicon: one memory for both).
    guard !mesh.vertices.isEmpty, !mesh.indices.isEmpty,
      let vertices = device.makeBuffer(
        bytes: mesh.vertices,
        length: mesh.vertices.count * MemoryLayout<ModelVertex>.stride,
        options: .storageModeShared,
      ),
      let indices = device.makeBuffer(
        bytes: mesh.indices,
        length: mesh.indices.count * MemoryLayout<UInt32>.stride,
        options: .storageModeShared,
      )
    else { throw .noBuffer }
    return Part(vertices: vertices, indices: indices, count: mesh.indices.count, params: params)
  }
}

/// MTKViewDelegate: a draw when the view asks for one, and another when its size changes.
extension ModelRenderer {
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
