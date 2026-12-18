// Step G2's tests (M4.6): the kernel's basics against their CPU twins, through YarnProbes.metal.
// The structs line up byte for byte, PCG32 draws the same numbers bit for bit, and the ribbon test
// and the BVH walk find the same fibers.
#if M46_G2
import Foundation
import Metal
import PlyCore
import Testing
import simd

@testable import PlyYarn

@Suite("M4.6 G2: the kernel's basics", .enabled(if: GPU.available))
struct KernelBasicsTests {
  // MARK: layout

  @Test func theStructsLineUpWithSwifts() {
    let l = GPU.layout("probeLayoutG2", count: 16)
    #expect(l[0] == MemoryLayout<FiberSegment>.stride)
    #expect(l[1] == MemoryLayout<FiberSegment>.offset(of: \.radius))
    #expect(l[2] == MemoryLayout<FiberSegment>.offset(of: \.fiber))
    #expect(l[3] == MemoryLayout<FiberSegment>.offset(of: \.index))
    #expect(l[4] == MemoryLayout<BVH.Node>.stride)
    #expect(l[5] == MemoryLayout<BVH.Node>.offset(of: \.start))
    #expect(l[6] == MemoryLayout<BVH.Node>.offset(of: \.count))
    #expect(l[7] == MemoryLayout<BVH.Node>.offset(of: \.right))
    #expect(l[8] == MemoryLayout<GPURay>.stride)
    #expect(l[9] == MemoryLayout<GPURay>.offset(of: \.hasSkip))
    #expect(l[10] == MemoryLayout<GPURay>.offset(of: \.skipFiber))
    #expect(l[11] == MemoryLayout<GPURay>.offset(of: \.skipHi))
    #expect(l[12] == MemoryLayout<GPUFiberHit>.stride)
    #expect(l[13] == MemoryLayout<GPUFiberHit>.offset(of: \.segment))
    #expect(l[14] == MemoryLayout<GPUFiberHit>.offset(of: \.t))
    #expect(l[15] == MemoryLayout<GPUFiberHit>.offset(of: \.h))
  }

  // MARK: PCG32

  @Test func pcgDrawsTheCPUsNumbersBitForBit() {
    // The seeds and streams SwatchRenderer.sample makes, and some extremes: pass 0 and 63, pixels 0,
    // 12 345 and the last of 800 × 400, a seed with its top bit set.
    let cases: [(UInt64, UInt64)] = [
      (1, 0), (1 ^ (63 &* 0x9E37_79B9_7F4A_7C15), 12_345), (7, 319_999), (0xFFFF_FFFF_FFFF_FFFF, 1), (0, 0),
    ]
    let ints = GPU.output(UInt32.self, count: 8 * cases.count)
    let floats = GPU.output(Float.self, count: 8 * cases.count)
    GPU.run("probePCG", width: cases.count) {
      $0.setBuffer(GPU.buffer(cases.map(\.0)), offset: 0, index: 0)
      $0.setBuffer(GPU.buffer(cases.map(\.1)), offset: 0, index: 1)
      $0.setBuffer(ints, offset: 0, index: 2)
      $0.setBuffer(floats, offset: 0, index: 3)
    }
    let gi = GPU.read(ints, as: UInt32.self, count: 8 * cases.count)
    let gf = GPU.read(floats, as: Float.self, count: 8 * cases.count)
    for (i, (seed, stream)) in cases.enumerated() {
      var rng = PCG32(seed: seed, stream: stream)
      for k in 0..<8 { #expect(gi[8 * i + k] == rng.next(), "case \(i), draw \(k)") }
      for k in 0..<8 { #expect(gf[8 * i + k].bitPattern == rng.float().bitPattern, "case \(i), float \(k)") }
    }
  }

  // MARK: the ribbon test

  @Test func theRibbonTestMatchesTheCPU() {
    // Each ray against the segment it was aimed near: the same hit or miss, with t and h agreeing to
    // 1e-4 (the GPU may fuse a multiply and add where the CPU doesn't, so the last bits can differ).
    let segments = testStrand()
    let aimed = raysAtTheStrand(segments, count: 4_000)
    let rays = aimed.map(\.ray)
    let paired = aimed.map { segments[$0.aimedAt] }
    let out = GPU.output(GPUFiberHit.self, count: rays.count)
    var range = SIMD2<Float>(1e-4, .infinity)
    GPU.run("probeSegment", width: rays.count) {
      $0.setBuffer(GPU.buffer(paired), offset: 0, index: 0)
      $0.setBuffer(GPU.buffer(rays.map(GPURay.init)), offset: 0, index: 1)
      $0.setBuffer(out, offset: 0, index: 2)
      $0.setBytes(&range, length: MemoryLayout<SIMD2<Float>>.stride, index: 3)
    }
    let gpu = GPU.read(out, as: GPUFiberHit.self, count: rays.count)
    var hits = 0
    var disagreements = 0
    for i in rays.indices {
      let cpu = paired[i].intersect(rays[i], tMin: 1e-4, tMax: .infinity)
      if cpu != nil { hits += 1 }
      // A ray that just touches the radius may land either side of it on the two processors.
      guard (cpu != nil) == gpu[i].found else {
        disagreements += 1
        continue
      }
      if let cpu {
        #expect(near(cpu.t, gpu[i].t, rel: 1e-4), "ray \(i): t \(cpu.t) against \(gpu[i].t)")
        #expect(close(cpu.h, gpu[i].h, within: 1e-3), "ray \(i): h \(cpu.h) against \(gpu[i].h)")
      }
    }
    #expect(hits > rays.count / 4)  // the rays really do find fibers
    #expect(disagreements <= rays.count / 1_000, "\(disagreements) hit on one side only")
  }

  // MARK: the BVH walk

  private func walk(_ rays: [Ray], segments: [FiberSegment], bvh: BVH) -> [GPUFiberHit] {
    let out = GPU.output(GPUFiberHit.self, count: rays.count)
    var nodeCount = UInt32(bvh.nodes.count)
    GPU.run("probeBVH", width: rays.count) {
      $0.setBuffer(GPU.buffer(bvh.nodes), offset: 0, index: 0)
      $0.setBuffer(GPU.buffer(bvh.order), offset: 0, index: 1)
      $0.setBuffer(GPU.buffer(segments), offset: 0, index: 2)
      $0.setBytes(&nodeCount, length: 4, index: 3)
      $0.setBuffer(GPU.buffer(rays.map(GPURay.init)), offset: 0, index: 4)
      $0.setBuffer(out, offset: 0, index: 5)
    }
    return GPU.read(out, as: GPUFiberHit.self, count: rays.count)
  }

  /// How many of the GPU's walks found a different nearest segment from the CPU's. Two segments
  /// at the same t (a fiber's joint) may go either way, so a different segment at the same t counts as agreeing.
  private func disagreements(_ rays: [Ray], segments: [FiberSegment], bvh: BVH) -> (Int, hits: Int) {
    let gpu = walk(rays, segments: segments, bvh: bvh)
    var wrong = 0
    var hits = 0
    for i in rays.indices {
      let cpu = bvh.intersect(rays[i], segments, tMin: 1e-4, tMax: .infinity)
      if cpu != nil { hits += 1 }
      switch (cpu, gpu[i].found) {
      case (nil, false): continue
      case (let c?, true) where c.segment == gpu[i].segment || near(c.t, gpu[i].t, rel: 1e-4):
        #expect(near(c.t, gpu[i].t, rel: 1e-4), "ray \(i)")
      default: wrong += 1
      }
    }
    return (wrong, hits)
  }

  @Test func theBVHWalkFindsTheCPUsFibers() {
    let segments = testStrand()
    let (wrong, hits) = disagreements(raysAtTheStrand(segments, count: 4_000).map(\.ray), segments: segments, bvh: BVH(segments))
    #expect(hits > 1_000)
    #expect(wrong <= 4, "\(wrong) of 4000 rays found another fiber")
  }

  @Test func raysLeavingAFiberSkipItsOwnRibbon() {
    // The path tracer's bounce rays: the skip must work the same, or a ray hits its own fiber at t ≈ 0.
    let segments = testStrand()
    let rays = raysLeavingFibers(segments, count: 4_000)
    let (wrong, _) = disagreements(rays, segments: segments, bvh: BVH(segments))
    #expect(wrong <= 4, "\(wrong) of 4000 rays found another fiber")
    let gpu = walk(rays, segments: segments, bvh: BVH(segments))
    for (i, hit) in gpu.enumerated() where hit.found {
      let s = segments[Int(hit.segment)]
      let skip = rays[i].skip!
      #expect(!(s.fiber == skip.fiber && skip.segments.contains(s.index)), "ray \(i) hit a skipped segment")
    }
  }

  @Test func anEmptyBVHNeverHits() {
    let rays = raysAtTheStrand(testStrand(), count: 64).map(\.ray)
    #expect(walk(rays, segments: [], bvh: BVH([])).allSatisfy { !$0.found })
  }
}
#endif
