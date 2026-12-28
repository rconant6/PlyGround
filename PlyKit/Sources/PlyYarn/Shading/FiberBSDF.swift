//
//  FiberBSDF.swift
//  PlyKit
//

import Foundation
import simd

/// A port of pbrt-v4's HairBxDF (Chiang, Bitterli, Tappan, Burley 2016, "A practical and controllable
/// hair and fur model for production path tracing"). Directions are in the fiber frame
/// (Frame(fiber:toward:)): a direction's x is sinθ (along the fiber), and its azimuth is
/// φ = atan2(z, y). Lobe p = 0 is R (reflected off the surface), 1 is TT (through and out the far side),
/// 2 is TRT (in, bounced once inside, back out), and 3 is everything after, lumped together.
struct FiberBSDF {
  let h: Float  // where across the fiber the ray landed, −1…1
  let gammaO: Float  // asin(h): the angle inside the fiber's cross-section where the ray landed
  let sigmaA: SIMD3<Float>  // absorption per unit length, in fiber radii (pbrt's units)
  let lobes: Lobes  // everything that doesn't depend on h, worked out once per look

  init(h: Float, sigmaA: SIMD3<Float>, lobes: Lobes) {
    self.h = h
    self.sigmaA = sigmaA
    self.lobes = lobes
    gammaO = asin(simd_clamp(h, -1, 1))
  }

  /// Lobes worked out from the look on the spot: for the tests, which build one BSDF at a time.
  init(h: Float, sigmaA: SIMD3<Float>, look: FiberLook) {
    self.init(h: h, sigmaA: sigmaA, lobes: Lobes(look: look))
  }

  /// pbrt's f: already divided by |cosθi| (wi.z), so a caller multiplies by |wi.z| and gets the plain lobe sum.
  func f(_ wo: SIMD3<Float>, _ wi: SIMD3<Float>) -> SIMD3<Float> {
    let o = Outgoing(self, wo)
    let sinThetaI = wi.x
    let cosThetaI = safeSqrt(1 - sqr(sinThetaI))
    let phi = atan2(wi.z, wi.y) - o.phi

    var sum = SIMD3<Float>.zero
    for p in 0..<3 {
      let m = mp(
        cosThetaI: cosThetaI,
        cosThetaO: o.cosThetaP[p],
        sinThetaI: sinThetaI,
        sinThetaO: o.sinThetaP[p],
        v: lobes.v[p],
      )
      sum += m * o.a[p] * np(phi: phi, p: p, s: lobes.s, gammaO: gammaO, gammaT: o.gammaT)
    }
    let m3 = mp(
      cosThetaI: cosThetaI,
      cosThetaO: o.cosTheta,
      sinThetaI: sinThetaI,
      sinThetaO: o.sinTheta,
      v: lobes.v[3],
    )
    sum += m3 * o.a[3] / (2 * .pi)  // the lumped lobe is spread evenly around the fiber

    let cosine = abs(wi.z)
    return cosine > 0 ? sum / cosine : sum
  }

  /// How likely `sample` is to pick wi: the same lobes as f, each by its share of the light instead of its color.
  func pdf(_ wo: SIMD3<Float>, _ wi: SIMD3<Float>) -> Float {
    let o = Outgoing(self, wo)
    let sinThetaI = wi.x
    let cosThetaI = safeSqrt(1 - sqr(sinThetaI))
    let phi = atan2(wi.z, wi.y) - o.phi
    let share = o.lobeShares

    var sum: Float = 0
    for p in 0..<3 {
      let m = mp(
        cosThetaI: cosThetaI,
        cosThetaO: o.cosThetaP[p],
        sinThetaI: sinThetaI,
        sinThetaO: o.sinThetaP[p],
        v: lobes.v[p],
      )
      sum += m * share[p] * np(phi: phi, p: p, s: lobes.s, gammaO: gammaO, gammaT: o.gammaT)
    }
    let m3 = mp(
      cosThetaI: cosThetaI,
      cosThetaO: o.cosTheta,
      sinThetaI: sinThetaI,
      sinThetaO: o.sinTheta,
      v: lobes.v[3],
    )
    sum += m3 * share[3] / (2 * .pi)
    return sum
  }

  /// A direction by importance: a lobe, then θ from its Mp, then φ from its Np. weight = f · |wi.z| / pdf.
  /// u: four uniforms in [0, 1). nil when the pdf is 0.
  func sample(_ wo: SIMD3<Float>, _ u: SIMD4<Float>) -> (wi: SIMD3<Float>, weight: SIMD3<Float>)? {
    let o = Outgoing(self, wo)

    // Pick a lobe in proportion to how much light it carries.
    let share = o.lobeShares
    var p = 3
    var cumulative: Float = 0
    for q in 0..<3 {
      cumulative += share[q]
      if u[0] < cumulative {
        p = q
        break
      }
    }

    // θ from the lobe's Mp, around the lobe's tilted θo.
    let u1 = max(u[1], 1e-5)
    let cosTheta = 1 + lobes.v[p] * log(u1 + (1 - u1) * exp(-2 / lobes.v[p]))
    let sinTheta = safeSqrt(1 - sqr(cosTheta))
    let cosPhi = cos(2 * .pi * u[2])
    let sinThetaOP = p < 3 ? o.sinThetaP[p] : o.sinTheta
    let cosThetaOP = p < 3 ? o.cosThetaP[p] : o.cosTheta
    let sinThetaI = -cosTheta * sinThetaOP + sinTheta * cosPhi * cosThetaOP
    let cosThetaI = safeSqrt(1 - sqr(sinThetaI))

    // φ from the lobe's Np, around where that path leaves the fiber.
    let dPhi =
      p < 3
      ? bigPhi(p: p, gammaO: gammaO, gammaT: o.gammaT)
        + sampleTrimmedLogistic(u[3], lobes.s, -.pi, .pi)
      : 2 * .pi * u[3]
    let phiI = o.phi + dPhi
    let wi = SIMD3<Float>(sinThetaI, cosThetaI * cos(phiI), cosThetaI * sin(phiI))

    let density = pdf(wo, wi)
    guard density > 0 else { return nil }
    return (wi, f(wo, wi) * abs(wi.z) / density)
  }

  /// Chiang's fit: the absorption that makes a fiber of this (linear) color under multiple scattering.
  static func sigmaA(reflectance c: SIMD3<Float>, betaN: Float) -> SIMD3<Float> {
    let fit =
      5.969 - 0.215 * betaN + 2.532 * sqr(betaN) - 10.73 * pow(betaN, 3)
      + 5.574 * pow(betaN, 4) + 0.245 * pow(betaN, 5)
    // A channel of 0 would be log 0: 1e-4 stands in for black.
    let safe = simd_clamp(c, SIMD3(repeating: 1e-4), SIMD3(repeating: 1))
    let logC = SIMD3(log(safe.x), log(safe.y), log(safe.z))
    return (logC / fit) * (logC / fit)
  }

  /// Everything the BSDF works out that doesn't depend on h: computed once per scene, sent to the GPU as is.
  /// The field order is the layout: FiberBSDF.metal's Lobes matches it, 48 bytes.
  struct Lobes: Sendable {
    var v: [4 of Float]  // each lobe's longitudinal variance (R, TT, TRT, the rest)
    var sin2kAlpha: [3 of Float]  // sin of α, 2α, 4α
    var cos2kAlpha: [3 of Float]
    var s: Float  // the azimuthal logistic's scale
    var eta: Float  // the fiber's index of refraction
    init(look: FiberLook) {
      eta = look.eta
      let betaM = look.betaM
      let betaN = look.betaN

      // Chiang's fits from roughness to variance and scale (pbrt-v4, HairBxDF's constructor). Rough
      // lobes are wider; TT is half as wide as R, TRT twice.
      let v0 = sqr(0.726 * betaM + 0.812 * sqr(betaM) + 3.7 * pow(betaM, 20))
      v = [v0, v0 / 4, 4 * v0, 4 * v0]
      s =
        (Float.pi / 8).squareRoot() * (0.265 * betaN + 1.194 * sqr(betaN) + 5.372 * pow(betaN, 22))

      // α, then 2α and 4α by the double-angle formulas.
      let alpha = look.alphaDegrees * .pi / 180
      var sines: [3 of Float] = .init(repeating: 0)
      var cosines: [3 of Float] = .init(repeating: 0)
      sines[0] = sin(alpha)
      cosines[0] = safeSqrt(1 - sqr(sines[0]))
      for i in 1...2 {
        sines[i] = 2 * cosines[i - 1] * sines[i - 1]
        cosines[i] = sqr(cosines[i - 1]) - sqr(sines[i - 1])
      }
      sin2kAlpha = sines
      cos2kAlpha = cosines
    }
  }
}

/// The geometry f, pdf and sample all need from wo: its angles, the refracted path through the fiber,
/// each lobe's share of the light, and θo as each lobe sees it, shifted by the scales' tilt.
fileprivate struct Outgoing {
  let sinTheta: Float, cosTheta: Float, phi: Float
  let gammaT: Float  // the refracted ray's angle inside the cross-section
  let a: [4 of SIMD3<Float>]  // each lobe's attenuation
  let sinThetaP: [3 of Float], cosThetaP: [3 of Float]

  init(_ bsdf: FiberBSDF, _ wo: SIMD3<Float>) {
    sinTheta = wo.x
    cosTheta = safeSqrt(1 - sqr(sinTheta))
    phi = atan2(wo.z, wo.y)

    // Refraction into the fiber: θ by Snell's law, and γ by the modified index Bravais found for
    // a tilted cylinder.
    let sinThetaT = sinTheta / bsdf.lobes.eta
    let cosThetaT = safeSqrt(1 - sqr(sinThetaT))
    let etaP = safeSqrt(sqr(bsdf.lobes.eta) - sqr(sinTheta)) / cosTheta
    let sinGammaT = bsdf.h / etaP
    let cosGammaT = safeSqrt(1 - sqr(sinGammaT))
    gammaT = asin(simd_clamp(sinGammaT, -1, 1))

    // One pass through the fiber: the chord is 2 cosγt across, stretched by 1 / cosθt along it.
    let d = bsdf.sigmaA * (2 * cosGammaT / cosThetaT)
    let transmittance = SIMD3(exp(-d.x), exp(-d.y), exp(-d.z))
    a = ap(cosThetaO: cosTheta, eta: bsdf.lobes.eta, h: bsdf.h, transmittance: transmittance)

    // R sees θo tilted by −2α, TT by +α, TRT by +4α.
    let (s2, c2) = (bsdf.lobes.sin2kAlpha, bsdf.lobes.cos2kAlpha)
    var sines: [3 of Float] = .init(repeating: 0)
    var cosines: [3 of Float] = .init(repeating: 0)
    sines[0] = sinTheta * c2[1] - cosTheta * s2[1]
    cosines[0] = cosTheta * c2[1] + sinTheta * s2[1]
    sines[1] = sinTheta * c2[0] + cosTheta * s2[0]
    cosines[1] = cosTheta * c2[0] - sinTheta * s2[0]
    sines[2] = sinTheta * c2[2] + cosTheta * s2[2]
    cosines[2] = cosTheta * c2[2] - sinTheta * s2[2]
    for p in 0..<3 { cosines[p] = abs(cosines[p]) }
    sinThetaP = sines
    cosThetaP = cosines
  }

  /// Each lobe's share of the light, by the mean of its three channels; the shares add to 1.
  var lobeShares: [4 of Float] {
    var means: [4 of Float] = .init(repeating: 0)
    var total: Float = 0
    for p in 0..<4 {
      means[p] = (a[p].x + a[p].y + a[p].z) / 3
      total += means[p]
    }
    for p in 0..<4 { means[p] = total > 0 ? means[p] / total : 0 }
    return means
  }
}

/// Mp, the longitudinal lobe: how light spreads along the fiber (pbrt's form, stable for small v).
fileprivate func mp(
  cosThetaI: Float,
  cosThetaO: Float,
  sinThetaI: Float,
  sinThetaO: Float,
  v: Float,
)
  -> Float
{
  let a = cosThetaI * cosThetaO / v
  let b = sinThetaI * sinThetaO / v
  return v <= 0.1
    ? exp(logI0(a) - b - 1 / v + 0.6931 + log(1 / (2 * v)))  // 0.6931 = ln 2
    : exp(-b) * i0(a) / (sinh(1 / v) * 2 * v)
}

/// Np, the azimuthal lobe: how light spreads around the fiber, centered where lobe p leaves it.
fileprivate func np(phi: Float, p: Int, s: Float, gammaO: Float, gammaT: Float) -> Float {
  var dPhi = phi - bigPhi(p: p, gammaO: gammaO, gammaT: gammaT)
  while dPhi > .pi { dPhi -= 2 * .pi }
  while dPhi < -.pi { dPhi += 2 * .pi }
  return trimmedLogistic(dPhi, s, -.pi, .pi)
}

/// The azimuth where lobe p leaves, relative to where it came in: 2p·γt − 2γo + pπ.
fileprivate func bigPhi(p: Int, gammaO: Float, gammaT: Float) -> Float {
  let p = Float(p)
  return 2 * p * gammaT - 2 * gammaO + p * .pi
}

/// How much light leaves after p internal paths: reflected once, then through, then bounced back
/// once more, then the geometric series of everything after.
fileprivate func ap(cosThetaO: Float, eta: Float, h: Float, transmittance t: SIMD3<Float>)
  -> [4 of SIMD3<Float>]
{
  let cosGammaO = safeSqrt(1 - sqr(h))
  let fr = frDielectric(cosThetaI: cosThetaO * cosGammaO, eta: eta)
  var a: [4 of SIMD3<Float>] = .init(repeating: .zero)
  a[0] = SIMD3(repeating: fr)
  a[1] = sqr(1 - fr) * t
  a[2] = a[1] * t * fr
  let rest = SIMD3<Float>(repeating: 1) - t * fr
  a[3] = a[2] * fr * t / rest  // 1 − T·fr > 0 whenever fr < 1
  return a
}

/// The unpolarized Fresnel reflectance of a dielectric.
fileprivate func frDielectric(cosThetaI: Float, eta: Float) -> Float {
  var c = simd_clamp(cosThetaI, -1, 1)
  var e = eta
  if c < 0 {  // leaving the fiber: flip the interface
    e = 1 / e
    c = -c
  }
  let sin2T = (1 - sqr(c)) / sqr(e)
  if sin2T >= 1 { return 1 }  // total internal reflection
  let ct = safeSqrt(1 - sin2T)
  let rParl = (e * c - ct) / (e * c + ct)
  let rPerp = (c - e * ct) / (c + e * ct)
  return (sqr(rParl) + sqr(rPerp)) / 2
}

/// I0, the modified Bessel function of the first kind, by its first ten series terms:
/// Σ x^{2i} / (4^i (i!)²).
fileprivate func i0(_ x: Float) -> Float {
  var sum: Float = 0
  var x2i: Float = 1
  var factorial: Float = 1
  var fourI: Float = 1
  for i in 0..<10 {
    if i > 1 { factorial *= Float(i) }
    sum += x2i / (fourI * sqr(factorial))
    x2i *= x * x
    fourI *= 4
  }
  return sum
}

/// log I0, by its asymptotic form past 12, where I0 itself would overflow a Float soon after.
fileprivate func logI0(_ x: Float) -> Float {
  x > 12 ? x + 0.5 * (-log(2 * .pi) + log(1 / x) + 1 / (8 * x)) : log(i0(x))
}

/// The logistic distribution's density at x, with scale s: a bell with longer tails than a Gaussian.
fileprivate func logistic(_ x: Float, _ s: Float) -> Float {
  let e = exp(-abs(x) / s)
  return e / (s * sqr(1 + e))
}

/// Its cumulative distribution: the share below x.
fileprivate func logisticCDF(_ x: Float, _ s: Float) -> Float {
  1 / (1 + exp(-x / s))
}

/// The logistic, cut to a…b and rescaled to integrate to 1 there.
fileprivate func trimmedLogistic(_ x: Float, _ s: Float, _ a: Float, _ b: Float) -> Float {
  logistic(x, s) / (logisticCDF(b, s) - logisticCDF(a, s))
}

/// Inverts the trimmed logistic's CDF: u in 0…1 to x in a…b.
fileprivate func sampleTrimmedLogistic(_ u: Float, _ s: Float, _ a: Float, _ b: Float) -> Float {
  let k = logisticCDF(b, s) - logisticCDF(a, s)
  let x = -s * log(1 / (u * k + logisticCDF(a, s)) - 1)
  return simd_clamp(x, a, b)
}

/// √x, with rounding errors just below 0 counted as 0.
fileprivate func safeSqrt(_ x: Float) -> Float { max(0, x).squareRoot() }

fileprivate func sqr(_ x: Float) -> Float { x * x }
