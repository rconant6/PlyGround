// Step G1's tests (M4.6): what crosses to the GPU. FiberBSDF's per-scene constants become Lobes
// without changing the CPU's image by a bit, and the structs the GPU reads keep the layout their MSL
// twins expect (the MSL side is checked by G2's to G4's probes).
#if M46_G1
import Foundation
import PlyCore
import Testing
import simd

@testable import PlyYarn

@Suite("M4.6 G1: what crosses the boundary") struct BoundaryTests {
  // MARK: Lobes

  @Test(arguments: [Fiber.wool, .silk, .mohair, .cotton])
  func lobesHoldWhatTheBSDFUsedToWorkOut(_ fiber: Fiber) {
    let look = FiberLook.standard(fiber)
    let l = FiberBSDF.Lobes(look: look)
    // Chiang's variances: TT is a quarter of R's, TRT and the rest four times (pbrt-v4, HairBxDF).
    #expect(l.v[1] == l.v[0] / 4)
    #expect(l.v[2] == 4 * l.v[0] && l.v[3] == 4 * l.v[0])
    #expect(l.s > 0)
    #expect(l.eta == look.eta)
    // α, 2α, 4α: each a unit (sin, cos) pair, and the doubling formulas hold.
    let alpha = look.alphaDegrees * .pi / 180
    for (k, angle) in [alpha, 2 * alpha, 4 * alpha].enumerated() {
      #expect(close(l.sin2kAlpha[k], sin(angle), within: 1e-5))
      #expect(close(l.cos2kAlpha[k], cos(angle), within: 1e-5))
    }
  }

  @Test func theTwoInitsGiveTheSameBSDF() {
    // init(h:sigmaA:look:) is init(h:sigmaA:lobes:) with Lobes(look:): the tests' way and the scene's
    // way must be the same function, to the bit.
    let look = FiberLook.standard(.wool)
    let sigmaA = SIMD3<Float>(0.3, 0.5, 1.2)
    let a = FiberBSDF(h: 0.37, sigmaA: sigmaA, look: look)
    let b = FiberBSDF(h: 0.37, sigmaA: sigmaA, lobes: FiberBSDF.Lobes(look: look))
    var rng = PCG32(seed: 3, stream: 9)
    for _ in 0..<200 {
      let wo = uniformSphere(rng.float2())
      let wi = uniformSphere(rng.float2())
      #expect(a.f(wo, wi) == b.f(wo, wi))
      #expect(a.pdf(wo, wi) == b.pdf(wo, wi))
    }
  }

  @Test func theSceneHoldsItsLooksLobes() {
    let card = SwatchRenderer(
      yarn: worstedWool, color: .natural, width: 4, height: 2, seed: 1,
      look: testLook(), path: testPath(), camera: SwatchCamera(width: 4, height: 2),
    )
    let expected = FiberBSDF.Lobes(look: testLook())
    #expect(card.scene.lobes.v[0] == expected.v[0] && card.scene.lobes.s == expected.s)
  }

  // MARK: the CPU is unchanged

  @Test func theCPUImageIsBitIdenticalToBefore() async {
    // Moving the constants into Lobes moves code without changing an operation, so the image can't
    // change by a bit. 7797a2dd416940a1 is this hash taken on 2026-12-18, before G1, on the same
    // 32 × 16 card RenderTests uses, 2 passes. (FNV-1a over every channel's bits.)
    let r = SwatchRenderer(
      yarn: worstedWool, color: .natural, width: 32, height: 16, seed: 1,
      look: testLook(), path: testPath(),
      camera: SwatchCamera(width: 32, height: 16, lookFrom: [0, -2.9, 10.4]),
    )
    var film = Film(width: 32, height: 16)
    for n in 0..<2 { film = await r.render(pass: n, onto: film) }
    var hash: UInt64 = 0xcbf2_9ce4_8422_2325
    for v in film.sum {
      for c in [v.x, v.y, v.z] { hash = (hash ^ UInt64(c.bitPattern)) &* 0x100_0000_01b3 }
    }
    #expect(String(hash, radix: 16) == "7797a2dd416940a1")
  }

  // MARK: layouts the GPU depends on

  @Test func lobesIs48BytesInDeclarationOrder() {
    typealias L = FiberBSDF.Lobes
    #expect(MemoryLayout<L>.size == 48)
    #expect(MemoryLayout<L>.offset(of: \.v) == 0)
    #expect(MemoryLayout<L>.offset(of: \.sin2kAlpha) == 16)
    #expect(MemoryLayout<L>.offset(of: \.cos2kAlpha) == 28)
    #expect(MemoryLayout<L>.offset(of: \.s) == 40)
    #expect(MemoryLayout<L>.offset(of: \.eta) == 44)
  }

  @Test func gpuParamsIs240BytesAsThePageLaysItOut() {
    // Ten float3s (16 bytes each) from 0, Lobes from 160, the scalars from 208, the seed at 232
    // (8-aligned after 228), and 240 overall (a multiple of 16).
    typealias P = GPUParams
    #expect(MemoryLayout<P>.stride == 240)
    #expect(MemoryLayout<P>.offset(of: \.origin) == 0)
    #expect(MemoryLayout<P>.offset(of: \.down) == 48)
    #expect(MemoryLayout<P>.offset(of: \.keyRadiance) == 112)
    #expect(MemoryLayout<P>.offset(of: \.sigmaA) == 128)
    #expect(MemoryLayout<P>.offset(of: \.cardAlbedo) == 144)
    #expect(MemoryLayout<P>.offset(of: \.lobes) == 160)
    #expect(MemoryLayout<P>.offset(of: \.keyCosRadius) == 208)
    #expect(MemoryLayout<P>.offset(of: \.width) == 212)
    #expect(MemoryLayout<P>.offset(of: \.height) == 216)
    #expect(MemoryLayout<P>.offset(of: \.pass) == 220)
    #expect(MemoryLayout<P>.offset(of: \.nodeCount) == 224)
    #expect(MemoryLayout<P>.offset(of: \.seed) == 232)
  }

  @Test func theArraysUploadAsTheyAre() {
    // FiberSegment and BVH.Node are 48 bytes with their scalars at 32, as MSL's Segment and Node.
    #expect(MemoryLayout<FiberSegment>.stride == 48)
    #expect(MemoryLayout<FiberSegment>.offset(of: \.radius) == 32)
    #expect(MemoryLayout<FiberSegment>.offset(of: \.fiber) == 36)
    #expect(MemoryLayout<FiberSegment>.offset(of: \.index) == 40)
    #expect(MemoryLayout<BVH.Node>.stride == 48)
    #expect(MemoryLayout<BVH.Node>.offset(of: \.start) == 32)
    #expect(MemoryLayout<BVH.Node>.offset(of: \.count) == 36)
    #expect(MemoryLayout<BVH.Node>.offset(of: \.right) == 40)
  }

  // MARK: GPUParams

  @Test func gpuParamsCopiesItsSources() {
    let camera = SwatchCamera(width: 32, height: 16, lookFrom: [0, -2.9, 10.4])
    let card = SwatchRenderer(
      yarn: worstedWool, color: .natural, width: 32, height: 16, seed: 9,
      look: testLook(), path: testPath(), camera: camera,
    )
    let p = GPUParams(scene: card.scene, camera: camera, width: 32, height: 16, seed: 9)
    #expect(p.origin == camera.origin && p.corner == camera.corner)
    #expect(p.across == camera.across && p.down == camera.down)
    let studio = card.scene.studio
    #expect(p.zenith == studio.zenith && p.horizon == studio.horizon)
    #expect(p.keyDirection == studio.keyDirection && p.keyRadiance == studio.keyRadiance)
    #expect(p.keyCosRadius == studio.keyCosRadius)
    #expect(p.sigmaA == card.scene.sigmaA && p.cardAlbedo == card.scene.cardAlbedo)
    #expect(p.lobes.s == card.scene.lobes.s)
    #expect(p.width == 32 && p.height == 16 && p.seed == 9 && p.pass == 0)
    #expect(p.nodeCount == UInt32(card.scene.bvh.nodes.count))
  }
}
#endif
