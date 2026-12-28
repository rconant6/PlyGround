//
//  GPUSwatchRenderer.swift
//  PlyKit
//
//  Created by Randy Conant on 12/18/26.
//

import Metal
import PlyCore

/// The GPU engines: the scene's arrays in GPU buffers, one dispatch per pass, the sum kept on the GPU.
/// An actor, because its sum buffer changes with every pass and only one pass may run at a time.
public actor GPUSwatchRenderer: SwatchRendering {
  /// How the GPU finds what a ray hits: the hand-built BVH, or Metal's ray-tracing API.
  public enum Traversal: Sendable { case bvh, rayTracing }

  public nonisolated let width: Int
  public nonisolated let height: Int
  let traversal: Traversal
  let queue: MTLCommandQueue
  let pipeline: MTLComputePipelineState  // tracePassBVH or tracePassRT
  var params: GPUParams  // .pass changes each dispatch
  let segments: MTLBuffer  // [FiberSegment] as is
  let nodes: MTLBuffer  // BVH.nodes as is (a 48-byte dummy when empty: Metal refuses length 0)
  let order: MTLBuffer  // BVH.order as is
  let sum: MTLBuffer  // width · height float3s, zeroed
  let accelerator: StrandAccelerator?  // .rayTracing only
  let functions: MTLIntersectionFunctionTable?  // .rayTracing only: the ribbon test for the boxes

  /// Compiles the shaders and copies the scene to the GPU. The tests' way in; the app calls `make`.
  init(
    scene: YarnScene,
    camera: SwatchCamera,
    width: Int,
    height: Int,
    seed: UInt64,
    traversal: Traversal,
  )
    async throws(TraceError)
  {
    guard let device = MTLCreateSystemDefaultDevice() else { throw .noDevice }
    guard let queue = device.makeCommandQueue() else { throw .noQueue }
    let library = try YarnShaders.library(device: device)
    let pipeline = try YarnShaders.pipeline(
      traversal == .bvh ? "tracePassBVH" : "tracePassRT",
      in: library,
      device: device,
      linking: traversal == .rayTracing ? [StrandAccelerator.ribbonFunction] : [],
    )

    let segments = try Self.buffer(scene.segments, device)
    guard let sum = device.makeBuffer(length: width * height * 16, options: .storageModeShared)
    else { throw .noBuffer }
    memset(sum.contents(), 0, sum.length)  // 16 = MemoryLayout<SIMD3<Float>>.stride, a float3

    // Locals first: an actor's init can't read self until every stored property is set.
    if traversal == .rayTracing {
      self.accelerator = try await StrandAccelerator(segments: scene.segments, device: device, queue: queue)
      self.functions = try StrandAccelerator.functionTable(
        pipeline: pipeline,
        library: library,
        segments: segments,
      )
    } else {
      self.accelerator = nil
      self.functions = nil
    }

    self.width = width
    self.height = height
    self.traversal = traversal
    self.queue = queue
    self.pipeline = pipeline
    self.params = GPUParams(scene: scene, camera: camera, width: width, height: height, seed: seed)
    self.segments = segments
    self.nodes = try Self.buffer(scene.bvh.nodes, device)
    self.order = try Self.buffer(scene.bvh.order, device)
    self.sum = sum
  }

  /// The swatch card, as SwatchRenderer.make builds it, then the GPU side. The scene is built off the
  /// caller's actor: building the fibers and the BVH is slow.
  @concurrent public static func make(
    yarn: YarnStructure,
    color: YarnColor,
    width: Int,
    height: Int,
    traversal: Traversal,
  ) async throws(TraceError) -> GPUSwatchRenderer {
    let look = FiberLook.standard(yarn.fiber)
    let path = StrandPath(radiusMm: Float(yarn.diameterMm) / 2)
    let scene = YarnScene(
      yarn: yarn,
      color: color,
      look: look,
      path: path,
      studio: .standard,
      seed: 1,
    )
    let camera = SwatchCamera(width: width, height: height)
    return try await GPUSwatchRenderer(
      scene: scene,
      camera: camera,
      width: width,
      height: height,
      seed: 1,
      traversal: traversal,
    )
  }

  /// One more sample per pixel: one dispatch adds it onto the GPU's sum, and the film takes a copy.
  public func render(pass n: Int, onto film: consuming Film) async throws(TraceError) -> Film {
    params.pass = UInt32(n)
    guard let cb = queue.makeCommandBuffer() else { throw .commandFailed("no command buffer") }
    guard let enc = cb.makeComputeCommandEncoder() else { throw .commandFailed("no compute encoder") }

    enc.setComputePipelineState(pipeline)
    enc.setBytes(&params, length: MemoryLayout<GPUParams>.stride, index: 0)  // small: copied into the command
    enc.setBuffer(segments, offset: 0, index: 1)
    enc.setBuffer(nodes, offset: 0, index: 2)
    enc.setBuffer(order, offset: 0, index: 3)
    enc.setBuffer(sum, offset: 0, index: 4)
    if let accelerator, let functions {
      enc.setAccelerationStructure(accelerator.structure, bufferIndex: 5)
      enc.setIntersectionFunctionTable(functions, bufferIndex: 6)
    }
    // dispatchThreads covers the grid exactly, edges included; 8 × 8 = 64 threads, two SIMD-groups a group.
    enc.dispatchThreads(
      MTLSize(width: width, height: height, depth: 1),
      threadsPerThreadgroup: MTLSize(width: 8, height: 8, depth: 1),
    )
    enc.endEncoding()

    // The handler is added before the commit, so it can't miss the completion.
    await withCheckedContinuation { (c: CheckedContinuation<Void, Never>) in
      cb.addCompletedHandler { _ in c.resume() }
      cb.commit()
    }
    if cb.status == .error {
      throw .commandFailed(cb.error.map { String(describing: $0) } ?? "the command buffer failed")
    }

    var film = film
    film.replaceSum(from: sum.contents())
    return film
  }

  /// The array's bytes as they are, in memory the CPU and GPU share. An empty array's baseAddress is nil,
  /// and Metal refuses a length of 0, so an empty one gets a 48-byte buffer: a scene with no fibers still
  /// needs something bound.
  private static func buffer<T>(_ array: [T], _ device: MTLDevice) throws(TraceError) -> MTLBuffer {
    let made =
      array.isEmpty
      ? device.makeBuffer(length: 48, options: .storageModeShared)
      : array.withUnsafeBytes {
        device.makeBuffer(bytes: $0.baseAddress!, length: $0.count, options: .storageModeShared)
      }
    guard let made else { throw .noBuffer }
    return made
  }
}
