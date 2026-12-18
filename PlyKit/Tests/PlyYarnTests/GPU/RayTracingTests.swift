// Step R1's tests (M4.6): Metal's ray-tracing API over one box per segment, with the ribbon test as
// the intersection function. The boxes hold the capsules, RTScene finds what the hand BVH finds with
// the skip honored, and the two GPU images agree.
#if M46_R1
import Foundation
import Metal
import PlyCore
import Testing
import simd

@testable import PlyYarn

/// Whether the two answers for one ray agree: the same segment, or a tie at a joint. A ray through
/// the joint of segments k and k + 1 of one fiber meets both capsules' round ends at the same t, and
/// which one wins depends only on the order they're visited (measured 2026-12-18: 21 of 4000 rays).
fileprivate func agree(_ rt: GPUFiberHit, _ cpu: (segment: UInt32, t: Float, h: Float)?, _ segments: [FiberSegment]) -> Bool {
  guard let cpu, rt.found else { return (cpu == nil) == !rt.found }
  if rt.segment == cpu.segment { return true }
  let a = segments[Int(rt.segment)], b = segments[Int(cpu.segment)]
  return a.fiber == b.fiber && abs(Int(a.index) - Int(b.index)) == 1 && near(rt.t, cpu.t, rel: 1e-6, abs: 1e-7)
}

@Suite("M4.6 R1: the ray-tracing API", .enabled(if: GPU.available))
struct RayTracingTests {
  /// RTScene.intersect for each ray, through probeRTScene, its pipeline linking the ribbon function.
  private static func rtScene(_ rays: [Ray], _ segments: [FiberSegment]) async throws -> [GPUFiberHit] {
    let accel = try await StrandAccelerator(segments: segments, device: GPU.device!, queue: GPU.queue)
    let segmentBuffer = GPU.buffer(segments)
    let out = GPU.output(GPUFiberHit.self, count: rays.count)
    GPU.runLinked("probeRTScene", width: rays.count, linking: [StrandAccelerator.ribbonFunction]) { enc, pipeline in
      let table = try! StrandAccelerator.functionTable(
        pipeline: pipeline, library: GPU.library, segments: segmentBuffer)
      enc.setAccelerationStructure(accel.structure, bufferIndex: 0)
      enc.setBuffer(segmentBuffer, offset: 0, index: 1)
      enc.setBuffer(GPU.buffer(rays.map(GPURay.init)), offset: 0, index: 2)
      enc.setBuffer(out, offset: 0, index: 3)
      enc.setIntersectionFunctionTable(table, bufferIndex: 4)
    }
    return GPU.read(out, as: GPUFiberHit.self, count: rays.count)
  }

  // MARK: the boxes

  @Test func aSegmentsBoxIsItsEndsWidenedByItsRadius() {
    // (0, 0, 1) to (1, 0.5, 1), radius 0.1: the box runs 0.1 past each end on every axis.
    let s = FiberSegment(a: [0, 0, 1], b: [1, 0.5, 1], radius: 0.1, fiber: 0, index: 0)
    let box = StrandAccelerator.boxes([s])[0]
    #expect([box.min.x, box.min.y, box.min.z] == [-0.1, -0.1, 0.9])
    #expect([box.max.x, box.max.y, box.max.z] == [1.1, 0.6, 1.1])
    // The descriptor's stride: two packed float3s, no padding.
    #expect(MemoryLayout<MTLAxisAlignedBoundingBox>.stride == 24)
  }

  @Test func everyBoxHoldsItsSegmentsCapsule() {
    let segments = testStrand()
    for (s, box) in zip(segments, StrandAccelerator.boxes(segments)) {
      let lo = SIMD3(box.min.x, box.min.y, box.min.z)
      let hi = SIMD3(box.max.x, box.max.y, box.max.z)
      for end in [s.a, s.b] {
        #expect(all(end - s.radius .>= lo) && all(end + s.radius .<= hi))
      }
    }
  }

  // MARK: the scene

  @Test func rtSceneFindsTheBVHsFibers() async throws {
    // The same ribbon test decides every hit, so the same nearest segment as the BVH, at the same t,
    // but for ties at a joint. Measured 2026-12-18 on the M2: none differ; two may, for the last bits
    // of hardware traversal on the M5.
    let segments = testStrand()
    let bvh = BVH(segments)
    let rays = raysAtTheStrand(segments, count: 4_000).map(\.ray)
    let rt = try await Self.rtScene(rays, segments)
    var differ = 0
    var hits = 0
    for (i, ray) in rays.enumerated() {
      let cpu = bvh.intersect(ray, segments, tMin: 1e-4, tMax: .infinity)
      if !agree(rt[i], cpu, segments) { differ += 1 }
      guard let cpu, rt[i].found, rt[i].segment == cpu.segment else { continue }
      hits += 1
      #expect(near(rt[i].t, cpu.t, rel: 1e-4, abs: 1e-6), "ray \(i): t \(rt[i].t) against \(cpu.t)")
      #expect(near(rt[i].h, cpu.h, rel: 0, abs: 1e-3), "ray \(i): h \(rt[i].h) against \(cpu.h)")
    }
    #expect(hits > 1_000)
    #expect(differ <= 2, "\(differ) of \(rays.count) differ")
  }

  @Test func raysLeavingAFiberSkipItsOwnRunAndFindTheRest() async throws {
    // The skip travels in the payload; the intersection function refuses those segments, and the
    // structure goes on to the next box. No tries to run out of: every ray finds what the BVH finds,
    // ties at a joint aside.
    let segments = testStrand()
    let bvh = BVH(segments)
    let rays = raysLeavingFibers(segments, count: 4_000)
    let rt = try await Self.rtScene(rays, segments)
    var differ = 0
    for (i, ray) in rays.enumerated() {
      let skip = ray.skip!
      if rt[i].found {
        let s = segments[Int(rt[i].segment)]
        #expect(!(s.fiber == skip.fiber && skip.segments.contains(s.index)), "ray \(i) hit a skipped segment")
      }
      if !agree(rt[i], bvh.intersect(ray, segments, tMin: 1e-4, tMax: .infinity), segments) { differ += 1 }
    }
    #expect(differ <= 2, "\(differ) of \(rays.count) differ from the BVH")
  }

  // MARK: the image

  @Test func rtsImageMatchesTheBVHs() async throws {
    // Same RNG, same hits, same BSDF, so the two GPU images match but for the joint ties, whose
    // slightly different tangent turns a path. The yardstick is the BVH's own noise (against itself
    // with another seed): measured 2026-12-18 at 64 passes, ray tracing differed from the BVH by
    // 1/15 of it, and its brightness by 0.16% (another seed: 1.3%).
    let passes = 64
    let card = TestCard()
    func gpu(_ card: TestCard, _ t: GPUSwatchRenderer.Traversal) async throws -> Film {
      try await render(
        GPUSwatchRenderer(
          scene: card.cpu.scene, camera: card.cpu.camera, width: TestCard.width, height: TestCard.height,
          seed: card.params.seed, traversal: t,
        ),
        passes: passes,
      )
    }
    let bvh = try await gpu(card, .bvh)
    let bvhOther = try await gpu(TestCard(seed: 2), .bvh)
    let rt = try await gpu(card, .rayTracing)
    let noise = tileDifference(bvh, bvhOther)
    let difference = tileDifference(bvh, rt)
    #expect(difference <= noise / 4, "ray tracing against BVH \(difference), BVH against itself \(noise)")
    #expect(abs(brightness(rt) / brightness(bvh) - 1) <= 0.005, "\(brightness(rt)) against \(brightness(bvh))")
  }
}
#endif
