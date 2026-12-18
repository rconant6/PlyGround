// Step G3's tests (M4.6): FiberBSDF.metal against FiberBSDF.swift, through probeBSDF. The same f, pdf
// and samples for the same inputs, and the same energy checks ShadingTests makes on the CPU.
#if M46_G3
import Foundation
import Metal
import PlyCore
import Testing
import simd

@testable import PlyYarn

/// YarnProbes.metal's BSDFCase: 80 bytes.
fileprivate struct BSDFCase {
  var wo: SIMD3<Float>
  var wi: SIMD3<Float>
  var sigmaA: SIMD3<Float>
  var u: SIMD4<Float>
  var h: Float
}

/// YarnProbes.metal's BSDFResult: 64 bytes.
fileprivate struct BSDFResult {
  var f: SIMD3<Float>
  var wi: SIMD3<Float>
  var weight: SIMD3<Float>
  var pdf: Float
  var ok: UInt32
}

@Suite("M4.6 G3: the fiber's shine", .enabled(if: GPU.available))
struct FiberShineTests {
  /// ShadingTests' looks: these roughnesses, scales tilted 2°, keratin's index.
  static let roughness: [(Float, Float)] = [(0.2, 0.2), (0.2, 0.8), (0.5, 0.5), (0.8, 0.2), (0.8, 0.8)]

  private static func look(_ i: Int, alpha: Float = 2) -> FiberLook {
    var l = FiberLook.standard(.wool)
    (l.betaM, l.betaN) = roughness[i]
    l.alphaDegrees = alpha
    return l
  }

  /// Random cases: h, wo, wi and u uniform, with this absorption.
  private static func cases(_ n: Int, sigmaA: SIMD3<Float>, seed: UInt64) -> [BSDFCase] {
    var rng = PCG32(seed: seed, stream: 2)
    return (0..<n).map { _ in
      BSDFCase(
        wo: uniformSphere(rng.float2()),
        wi: uniformSphere(rng.float2()),
        sigmaA: sigmaA,
        u: rng.float4(),
        h: -1 + 2 * rng.float(),
      )
    }
  }

  private static func run(_ cases: [BSDFCase], lobes: FiberBSDF.Lobes) -> [BSDFResult] {
    var lobes = lobes
    let out = GPU.output(BSDFResult.self, count: cases.count)
    GPU.run("probeBSDF", width: cases.count) {
      $0.setBytes(&lobes, length: MemoryLayout<FiberBSDF.Lobes>.stride, index: 0)
      $0.setBuffer(GPU.buffer(cases), offset: 0, index: 1)
      $0.setBuffer(out, offset: 0, index: 2)
    }
    return GPU.read(out, as: BSDFResult.self, count: cases.count)
  }

  // MARK: layout

  @Test func lobesAndTheProbesLineUp() {
    let l = GPU.layout("probeLayoutG3", count: 5)
    typealias L = FiberBSDF.Lobes
    #expect(l[0] == MemoryLayout<L>.size)
    #expect(l[1] == MemoryLayout<L>.offset(of: \.sin2kAlpha))
    #expect(l[2] == MemoryLayout<L>.offset(of: \.cos2kAlpha))
    #expect(l[3] == MemoryLayout<L>.offset(of: \.s))
    #expect(l[4] == MemoryLayout<L>.offset(of: \.eta))
    #expect(MemoryLayout<BSDFCase>.stride == 80 && MemoryLayout<BSDFResult>.stride == 64)
  }

  // MARK: the same numbers

  @Test(arguments: roughness.indices)
  func fAndPdfMatchTheCPU(_ i: Int) {
    // Tolerance: 1e-4 relative, as the page says. exp, log and the Bessel series may differ in their
    // last bits between the CPU's libm and Metal's safe math; measured 2026-12-18, 1e-4 holds.
    let lobes = FiberBSDF.Lobes(look: Self.look(i))
    for sigmaA in [SIMD3<Float>.zero, [0.3, 0.5, 1.2]] {
      let cases = Self.cases(2_000, sigmaA: sigmaA, seed: UInt64(i))
      let gpu = Self.run(cases, lobes: lobes)
      for (k, c) in cases.enumerated() {
        let cpu = FiberBSDF(h: c.h, sigmaA: sigmaA, lobes: lobes)
        #expect(near(cpu.f(c.wo, c.wi), gpu[k].f, rel: 1e-4, abs: 1e-6), "case \(k): f")
        #expect(near(cpu.pdf(c.wo, c.wi), gpu[k].pdf, rel: 1e-4, abs: 1e-6), "case \(k): pdf")
      }
    }
  }

  @Test(arguments: roughness.indices)
  func samplesMatchTheCPU(_ i: Int) {
    // The same u picks the same lobe and direction. A u right at a lobe's boundary may pick the
    // neighbor on one side only, so a few cases in a thousand may differ, never more.
    let lobes = FiberBSDF.Lobes(look: Self.look(i))
    let sigmaA = SIMD3<Float>(0.3, 0.5, 1.2)
    let cases = Self.cases(2_000, sigmaA: sigmaA, seed: 100 + UInt64(i))
    let gpu = Self.run(cases, lobes: lobes)
    var differ = 0
    for (k, c) in cases.enumerated() {
      let cpu = FiberBSDF(h: c.h, sigmaA: sigmaA, lobes: lobes).sample(c.wo, c.u)
      guard let (wi, weight) = cpu, gpu[k].ok == 1 else {
        if (cpu != nil) != (gpu[k].ok == 1) { differ += 1 }
        continue
      }
      if !near(wi, gpu[k].wi, rel: 1e-3, abs: 1e-4) || !near(weight, gpu[k].weight, rel: 1e-3, abs: 1e-5) {
        differ += 1
      }
    }
    #expect(differ <= cases.count / 200, "\(differ) of \(cases.count) samples differ")
  }

  // MARK: energy, as ShadingTests checks it on the CPU

  @Test(arguments: roughness.indices)
  func whiteFurnaceOnTheGPU(_ i: Int) {
    // With nothing absorbed, ∫ f · |cos θi| dωi over the sphere is 1. Uniform wi (pdf 1/4π), random h and wo.
    let lobes = FiberBSDF.Lobes(look: Self.look(i, alpha: 0))
    let cases = Self.cases(60_000, sigmaA: .zero, seed: 200 + UInt64(i))
    let gpu = Self.run(cases, lobes: lobes)
    let sum = zip(cases, gpu).reduce(Float(0)) { $0 + $1.1.f.y * abs($1.0.wi.z) }
    let estimate = sum / Float(cases.count) * 4 * .pi
    #expect(abs(estimate - 1) <= 0.05, "\(Self.roughness[i]): \(estimate)")
  }

  @Test func withNothingAbsorbedEverySampleWeighsOne() {
    let lobes = FiberBSDF.Lobes(look: Self.look(2))
    let gpu = Self.run(Self.cases(2_000, sigmaA: .zero, seed: 300), lobes: lobes)
    for r in gpu where r.ok == 1 {
      #expect(all(r.weight .>= 0.99) && all(r.weight .<= 1.01), "\(r.weight)")
    }
  }
}
#endif
