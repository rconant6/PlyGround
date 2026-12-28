//
//  StrandAccelerator.swift
//  PlyKit
//

import Metal

/// The fibers for Metal's ray tracing: one box per segment, around its capsule, with the ribbon test as
/// the intersection function that decides what in a box is hit. Box k is segment k, so an intersection's
/// primitive_id indexes the segment buffer directly. The GPU's version of BVH.init: the same job (a tree
/// over boxes around the segments), chosen and laid out by the driver.
struct StrandAccelerator {
  /// The intersection function in YarnTracerRT.metal.
  static let ribbonFunction = "ribbonIntersection"

  let structure: MTLAccelerationStructure
  let boxes: MTLBuffer  // kept alive with the structure

  /// Segment k's capsule in a box. The ribbon test clamps to the segment's ends, so a hit is at most one
  /// radius from the segment, on any axis.
  static func boxes(_ segments: [FiberSegment]) -> [MTLAxisAlignedBoundingBox] {
    segments.map { s in
      let lo = pointwiseMin(s.a, s.b) - s.radius
      let hi = pointwiseMax(s.a, s.b) + s.radius
      return MTLAxisAlignedBoundingBox(
        min: MTLPackedFloat3Make(lo.x, lo.y, lo.z),
        max: MTLPackedFloat3Make(hi.x, hi.y, hi.z),
      )
    }
  }

  /// Builds the structure on the GPU, and returns once it's done.
  init(segments: [FiberSegment], device: MTLDevice, queue: MTLCommandQueue) async throws(TraceError) {
    // 1. The boxes, in a buffer the build reads. 24 bytes each: two packed float3s.
    let list = Self.boxes(segments)
    let stride = MemoryLayout<MTLAxisAlignedBoundingBox>.stride
    let made =
      list.isEmpty
      ? device.makeBuffer(length: stride, options: .storageModeShared)
      : list.withUnsafeBytes {
        device.makeBuffer(bytes: $0.baseAddress!, length: $0.count, options: .storageModeShared)
      }
    guard let boxes = made else { throw .noBuffer }

    // 2–3. One geometry of boxes, whose hits the table's function 0 (the ribbon test) decides.
    let geometry = MTLAccelerationStructureBoundingBoxGeometryDescriptor()
    geometry.boundingBoxBuffer = boxes
    geometry.boundingBoxStride = stride
    geometry.boundingBoxCount = list.count
    geometry.intersectionFunctionTableOffset = 0
    let descriptor = MTLPrimitiveAccelerationStructureDescriptor()
    descriptor.geometryDescriptors = [geometry]

    // 4. Room for the structure, and scratch: working memory for the build only, let go when init returns.
    let sizes = device.accelerationStructureSizes(descriptor: descriptor)
    guard let structure = device.makeAccelerationStructure(size: sizes.accelerationStructureSize) else {
      throw .accelerationStructure("no room for the structure")
    }
    guard
      let scratch = device.makeBuffer(
        length: max(1, sizes.buildScratchBufferSize),
        options: .storageModePrivate,
      )
    else { throw .accelerationStructure("no scratch buffer") }

    // 5. The build, on the GPU.
    guard let cb = queue.makeCommandBuffer(), let enc = cb.makeAccelerationStructureCommandEncoder() else {
      throw .accelerationStructure("no encoder")
    }
    enc.build(
      accelerationStructure: structure,
      descriptor: descriptor,
      scratchBuffer: scratch,
      scratchBufferOffset: 0,
    )
    enc.endEncoding()
    await withCheckedContinuation { (c: CheckedContinuation<Void, Never>) in
      cb.addCompletedHandler { _ in c.resume() }
      cb.commit()
    }
    if cb.status == .error {
      throw .accelerationStructure(cb.error.map { String(describing: $0) } ?? "the build failed")
    }

    self.structure = structure
    self.boxes = boxes
  }

  /// What the kernel's intersection_function_table holds: the ribbon test at 0, reading the segments at
  /// its buffer(0). The table is the indirection, like a Zig vtable: the structure says "function 0", and
  /// the table says which compiled function that is and which buffers it sees.
  static func functionTable(
    pipeline: MTLComputePipelineState,
    library: MTLLibrary,
    segments: MTLBuffer,
  ) throws(TraceError) -> MTLIntersectionFunctionTable {
    guard let f = library.makeFunction(name: ribbonFunction) else {
      throw .pipeline("no \(ribbonFunction)")
    }
    let d = MTLIntersectionFunctionTableDescriptor()
    d.functionCount = 1
    // The handle comes from the pipeline f was linked into (YarnShaders.pipeline's linking).
    guard let table = pipeline.makeIntersectionFunctionTable(descriptor: d),
      let handle = pipeline.functionHandle(function: f)
    else { throw .pipeline("no intersection function table") }
    table.setFunction(handle, index: 0)
    table.setBuffer(segments, offset: 0, index: 0)
    return table
  }
}
