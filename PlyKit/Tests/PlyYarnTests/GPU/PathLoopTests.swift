// Step G4's tests (M4.6): YarnTracer.metal's Params lines up with GPUParams, and tracePassBVH, run
// directly on the test card, adds one finite sample per pixel, the same one for the same pass.
// (Whether its image matches the CPU's is G5's test, through the renderer.)
#if M46_G4
import Foundation
import Metal
import PlyCore
import Testing
import simd

@testable import PlyYarn

@Suite("M4.6 G4: the path loop", .enabled(if: GPU.available))
struct PathLoopTests {
  /// Runs tracePassBVH for these passes onto `sum` (zeroed when nil) and returns the sum.
  private static func trace(_ card: TestCard, passes: [Int], onto sum: MTLBuffer? = nil) -> [SIMD3<Float>] {
    let n = TestCard.width * TestCard.height
    let sum = sum ?? GPU.output(SIMD3<Float>.self, count: n)
    let scene = card.cpu.scene
    let segments = GPU.buffer(scene.segments)
    let nodes = GPU.buffer(scene.bvh.nodes)
    let order = GPU.buffer(scene.bvh.order)
    for pass in passes {
      var p = card.params
      p.pass = UInt32(pass)
      GPU.run("tracePassBVH", width: TestCard.width, height: TestCard.height) {
        $0.setBytes(&p, length: MemoryLayout<GPUParams>.stride, index: 0)
        $0.setBuffer(segments, offset: 0, index: 1)
        $0.setBuffer(nodes, offset: 0, index: 2)
        $0.setBuffer(order, offset: 0, index: 3)
        $0.setBuffer(sum, offset: 0, index: 4)
      }
    }
    return GPU.read(sum, as: SIMD3<Float>.self, count: n)
  }

  @Test func paramsLinesUpWithGPUParams() {
    let l = GPU.layout("probeLayoutG4", count: 7)
    typealias P = GPUParams
    #expect(l[0] == MemoryLayout<P>.stride)
    #expect(l[1] == MemoryLayout<P>.offset(of: \.sigmaA))
    #expect(l[2] == MemoryLayout<P>.offset(of: \.lobes))
    #expect(l[3] == MemoryLayout<P>.offset(of: \.keyCosRadius))
    #expect(l[4] == MemoryLayout<P>.offset(of: \.width))
    #expect(l[5] == MemoryLayout<P>.offset(of: \.nodeCount))
    #expect(l[6] == MemoryLayout<P>.offset(of: \.seed))
  }

  @Test func aPassAddsAFiniteNonNegativeSampleToEveryPixel() {
    let sum = Self.trace(TestCard(), passes: [0])
    #expect(sum.allSatisfy { all($0 .>= 0) && $0.x.isFinite && $0.y.isFinite && $0.z.isFinite })
    // Some pixels are black after one pass, and rightly: a path only adds light when it escapes to
    // the studio, so one that roulette ends adds 0 (about 22% of the test card's pixels on the CPU).
    // Most aren't.
    #expect(sum.filter { $0 == .zero }.count < sum.count / 2, "most pixels are black")
  }

  @Test func passesAccumulate() {
    let card = TestCard()
    let n = TestCard.width * TestCard.height
    let buffer = GPU.output(SIMD3<Float>.self, count: n)
    let one = Self.trace(card, passes: [0], onto: buffer)
    let two = Self.trace(card, passes: [1], onto: buffer)
    #expect(zip(one, two).allSatisfy { all($1 .>= $0) })
    #expect(zip(one, two).filter { $0 == $1 }.count < n / 2, "the second pass added nothing to most pixels")
  }

  @Test func theSamePassGivesTheSameSamples() {
    // Seeded per pixel and pass like the CPU, so a pass is repeatable whatever order the threads run.
    let a = Self.trace(TestCard(), passes: [3])
    let b = Self.trace(TestCard(), passes: [3])
    #expect(a == b)
  }

  @Test func anotherPassGivesOtherSamples() {
    let a = Self.trace(TestCard(), passes: [0])
    let b = Self.trace(TestCard(), passes: [1])
    #expect(a != b)
  }
}
#endif
