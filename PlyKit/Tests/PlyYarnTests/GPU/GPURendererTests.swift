// Step G5's tests (M4.6): driving the kernel from Swift. The engines and their default, Film taking
// the GPU's sum, and GPUSwatchRenderer's image matching the CPU renderer's, tile by tile.
#if M46_G5
import Foundation
import Metal
import PlyCore
import Testing
import simd

@testable import PlyYarn

@Suite("M4.6 G5: driving it from Swift")
struct GPURendererTests {
  private static func gpu(_ card: TestCard = TestCard(), _ traversal: GPUSwatchRenderer.Traversal = .bvh)
    async throws -> GPUSwatchRenderer
  {
    try await GPUSwatchRenderer(
      scene: card.cpu.scene,
      camera: card.cpu.camera,
      width: TestCard.width,
      height: TestCard.height,
      seed: card.params.seed,
      traversal: traversal,
    )
  }

  // MARK: the engines

  @Test func threeEnginesInOrderWithTheirLabels() {
    #expect(SwatchEngine.allCases == [.cpu, .gpu, .gpuRayTracing])
    #expect(SwatchEngine.allCases.map(\.label) == ["CPU", "GPU", "GPU ray tracing"])
  }

  @Test func theDefaultFollowsTheHardware() {
    // No Metal: the CPU. GPU family 9 (M3 and later) traces in hardware: ray tracing. Earlier
    // (this M2 Max): the hand BVH. Provisional until both Macs have run the bench.
    #expect(SwatchEngine.preferred(for: nil) == .cpu)
    if let device = MTLCreateSystemDefaultDevice() {
      #expect(SwatchEngine.preferred(for: device) == (device.supportsFamily(.apple9) ? .gpuRayTracing : .gpu))
    }
  }

  // MARK: Film

  @Test func replaceSumCopiesTheGPUsSumAndCountsAPass() {
    var film = Film(width: 2, height: 3)
    let gpu: [SIMD3<Float>] = (0..<6).map { SIMD3(Float($0), 2 * Float($0), 1) }
    gpu.withUnsafeBytes { film.replaceSum(from: $0.baseAddress!) }
    #expect(film.passes == 1)
    #expect(film.mean(x: 1, y: 2) == [5, 10, 1])  // pixel 2 · 2 + 1 = 5
    gpu.map { $0 * 2 }.withUnsafeBytes { film.replaceSum(from: $0.baseAddress!) }  // a running sum, 2 passes in
    #expect(film.passes == 2)
    #expect(film.mean(x: 1, y: 2) == [5, 10, 1])
  }

  // MARK: the renderer

  @Test(.enabled(if: GPU.available)) func eachRenderCountsOnePass() async throws {
    let film = try await render(Self.gpu(), passes: 3)
    #expect(film.passes == 3)
    #expect(film.width == TestCard.width && film.height == TestCard.height)
  }

  @Test(.enabled(if: GPU.available)) func theSameSeedGivesTheSameImage() async throws {
    let a = try await render(Self.gpu(), passes: 2)
    let b = try await render(Self.gpu(), passes: 2)
    #expect(a.sum == b.sum)
  }

  @Test(.enabled(if: GPU.available)) func theGPUsImageMatchesTheCPUsTileByTile() async throws {
    // The GPU's paths start like the CPU's but drift apart after a bounce or two (the last bits of
    // exp and log differ), so the images agree only statistically. The yardstick is the CPU's own
    // noise: the CPU against itself with another seed. The GPU may differ from the CPU by at most
    // twice that, and its overall brightness must be within 3% (a bias would show there first).
    let passes = 64
    let card = TestCard()
    let cpu = await card.cpuFilm(passes: passes)
    let cpuOther = await TestCard(seed: 2).cpuFilm(passes: passes)
    let gpu = try await render(Self.gpu(card), passes: passes)
    let noise = tileDifference(cpu, cpuOther)
    let difference = tileDifference(cpu, gpu)
    #expect(difference <= 2 * noise, "GPU against CPU \(difference), CPU against itself \(noise)")
    #expect(abs(brightness(gpu) / brightness(cpu) - 1) <= 0.03, "\(brightness(gpu)) against \(brightness(cpu))")
  }

  @Test(.enabled(if: GPU.available)) func aRedYarnIsRedOnTheGPU() async throws {
    let red = YarnColor.suggested.first { $0.name == "Red" }!
    let film = try await render(Self.gpu(TestCard(color: red)), passes: 16)
    var c = SIMD3<Float>.zero
    for y in (TestCard.height / 2 - 2)..<(TestCard.height / 2 + 2) {
      for x in (TestCard.width / 2 - 2)..<(TestCard.width / 2 + 2) { c += film.mean(x: x, y: y) }
    }
    #expect(c.x > c.y && c.x > c.z, "\(c)")
  }
}
#endif
