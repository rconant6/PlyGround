// Step Y4's tests (M4.5): the fiber BSDF conserves energy and samples what it evaluates, as pbrt's own
// hair tests check; absorption from color; sRGB and the filmic curve; the studio light.
// The Monte Carlo counts are as small as the tolerances allow, so `test` stays quick in Debug.
import PlyCore
import Testing
import simd

@testable import PlyYarn

#if M45_Y4
  @Suite("Shading") struct ShadingTests {
    /// A look with these roughnesses, no scale tilt, and keratin's index.
    private func look(betaM: Float, betaN: Float, alpha: Float = 0) -> FiberLook {
      var l = FiberLook.standard(.wool)
      l.betaM = betaM
      l.betaN = betaN
      l.alphaDegrees = alpha
      return l
    }

    static let roughness: [(Float, Float)] = [
      (0.2, 0.2), (0.2, 0.8), (0.5, 0.5), (0.8, 0.2), (0.8, 0.8),
    ]

    // MARK: the BSDF

    @Test(arguments: roughness.indices)
    func whiteFurnace(_ i: Int) {
      // With nothing absorbed, ∫ f · |cos θi| dωi over the sphere is 1: no light made or lost.
      // Uniform wi over the sphere (pdf 1 / 4π), averaged over random h and wo.
      let (bm, bn) = Self.roughness[i]
      let l = look(betaM: bm, betaN: bn)
      var rng = PCG32(seed: 5, stream: UInt64(i))
      let n = 60_000
      var sum: Float = 0
      for _ in 0..<n {
        let bsdf = FiberBSDF(h: -1 + 2 * rng.float(), sigmaA: .zero, look: l)
        let wo = uniformSphere(rng.float2())
        let wi = uniformSphere(rng.float2())
        sum += bsdf.f(wo, wi).y * abs(wi.z)
      }
      let estimate = sum / Float(n) * 4 * .pi
      #expect(abs(estimate - 1) <= 0.05, "βm \(bm), βn \(bn): \(estimate)")
    }

    @Test(arguments: [(Float(0.3), Float(0.3)), (0.3, 0.8), (0.6, 0.5), (0.9, 0.9)])
    func withNothingAbsorbedEverySampleWeighsOne(_ bm: Float, _ bn: Float) {
      // pbrt's own check: with no absorption the lobes' shares add to exactly 1, so sampling them
      // in proportion leaves a weight of 1, whatever direction comes out.
      let l = look(betaM: bm, betaN: bn, alpha: 2)
      var rng = PCG32(seed: 6, stream: 1)
      for _ in 0..<2_000 {
        let bsdf = FiberBSDF(h: -1 + 2 * rng.float(), sigmaA: .zero, look: l)
        let wo = uniformSphere(rng.float2())
        guard let (_, weight) = bsdf.sample(wo, rng.float4()) else { continue }
        #expect(all(weight .>= 0.99) && all(weight .<= 1.01), "\(weight)")
      }
    }

    @Test func samplingAgreesWithThePdf() {
      // An absorbing fiber: ∫ f · |cos θi| dωi estimated two ways, from `sample`'s weights and from
      // uniform directions, agrees within 5%.
      let l = look(betaM: 0.4, betaN: 0.5, alpha: 2)
      let sigmaA = SIMD3<Float>(0.25, 0.5, 1)
      var rng = PCG32(seed: 8, stream: 1)
      let n = 60_000
      var sampled = SIMD3<Float>.zero
      var uniform = SIMD3<Float>.zero
      for _ in 0..<n {
        let bsdf = FiberBSDF(h: -1 + 2 * rng.float(), sigmaA: sigmaA, look: l)
        let wo = uniformSphere(rng.float2())
        if let (_, weight) = bsdf.sample(wo, rng.float4()) { sampled += weight }
        let wi = uniformSphere(rng.float2())
        uniform += bsdf.f(wo, wi) * abs(wi.z) * 4 * .pi
      }
      let ratio = sampled / uniform
      #expect(
        all(simd_abs(ratio - 1) .<= 0.05),
        "\(sampled / Float(n)) against \(uniform / Float(n))",
      )
    }

    @Test func theBSDFIsNeverNegative() {
      let l = look(betaM: 0.3, betaN: 0.3, alpha: 3)
      var rng = PCG32(seed: 9, stream: 1)
      for _ in 0..<2_000 {
        let bsdf = FiberBSDF(h: -1 + 2 * rng.float(), sigmaA: [0.1, 0.4, 2], look: l)
        let wo = uniformSphere(rng.float2())
        let wi = uniformSphere(rng.float2())
        #expect(all(bsdf.f(wo, wi) .>= 0))
        #expect(bsdf.pdf(wo, wi) >= 0)
      }
    }

    // MARK: absorption from color

    @Test func whiteAbsorbsNothing() {
      #expect(FiberBSDF.sigmaA(reflectance: [1, 1, 1], betaN: 0.6) == .zero)
    }

    @Test func aDarkerChannelAbsorbsMore() {
      let a = FiberBSDF.sigmaA(reflectance: [0.8, 0.4, 0.1], betaN: 0.6)
      #expect(a.x < a.y && a.y < a.z)
      #expect(all(a .> 0))
    }

    @Test func navyAbsorbsMoreRedThanBlue() {
      let navy = YarnColor.suggested.first { $0.name == "Navy" }!
      let a = FiberBSDF.sigmaA(reflectance: ColorSpace.linear(navy), betaN: 0.6)
      #expect(a.x > a.z)
    }

    @Test func blackDoesntBreakTheFit() {
      let a = FiberBSDF.sigmaA(reflectance: .zero, betaN: 0.6)
      #expect(all(a .> 0) && a.x.isFinite)
    }

    // MARK: color space

    @Test func encodeUndoesDecode() {
      for i in 0...100 {
        let v = Float(i) / 100
        #expect(close(ColorSpace.encode(ColorSpace.decode(v)), v))
      }
    }

    @Test func midGreyEncodes() {
      #expect(close(ColorSpace.encode(0.5), 0.7354, within: 1e-4))
      #expect(close(ColorSpace.encode(2), 1) && ColorSpace.encode(-1) == 0)  // clamped
    }

    @Test func decodeIsLinearAtTheBottom() {
      #expect(close(ColorSpace.decode(0.04), 0.04 / 12.92))
      #expect(close(ColorSpace.decode(0.02), 0.02 / 12.92))
    }

    @Test func linearDecodesEachComponent() {
      let c = YarnColor(name: "", red: 1, green: 0.5, blue: 0)
      #expect(close(ColorSpace.linear(c), [1, ColorSpace.decode(0.5), 0]))
    }

    @Test func theFilmicCurveRisesFromZeroAndStaysUnderOne() {
      #expect(ColorSpace.filmic(.zero) == .zero)
      let xs = stride(from: Float(0), through: 4, by: 0.25).map {
        ColorSpace.filmic(SIMD3(repeating: $0)).x
      }
      #expect(zip(xs, xs.dropFirst()).allSatisfy { $0 < $1 })
      #expect(xs.allSatisfy { $0 < 1 })
      #expect(ColorSpace.filmic(SIMD3(repeating: 100)).x <= 1)  // clamped far out
    }

    // MARK: the studio

    @Test func theKeyIsBrighterThanAwayFromIt() {
      let s = Studio.standard
      let away = simd_normalize(SIMD3<Float>(0.5, -0.6, 1))
      #expect(s.radiance(s.keyDirection).x > s.radiance(away).x)
    }

    @Test func upIsBrighterThanTheHorizon() {
      let s = Studio.standard
      #expect(s.radiance([0, 0, 1]).y > s.radiance([1, 0, 0]).y)
    }

    @Test func theStudioIsNeverNegative() {
      var rng = PCG32(seed: 10, stream: 1)
      for _ in 0..<1_000 {
        #expect(all(Studio.standard.radiance(uniformSphere(rng.float2())) .>= 0))
      }
    }
  }
#endif
