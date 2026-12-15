//
//  YarnGeometry.swift
//  PlyKit
//
//  Created by Randy Conant on 12/15/26.
//

import PlyCore
import simd

/// The strand's fibers, after Zhao et al. 2016: plies around the strand's center, fibers around each ply's
/// center turning the other way and drifting in and out, and flyaways leaving the surface.
enum YarnGeometry {
  /// Every fiber as segments: ply 0's fibers, ply 1's…, then the flyaways. Fiber ids count up from 0 in
  /// that order. The same seed gives the same strand.
  static func strand(
    _ yarn: YarnStructure,
    look: FiberLook,
    path: StrandPath,
    seed: UInt64,
  ) -> [FiberSegment] {
    var rng = PCG32(seed: seed, stream: 1)
    let rp = plyRadius(yarn)
    let rf = fiberRadius(yarn, look: look)
    let pi2: Float = 2 * .pi
    var segments: [FiberSegment] = []
    var fiberId: UInt32 = 0

    // Core fibers: each a polyline of `steps` segments along the whole strand.
    let steps = Int(path.lengthMm / look.segmentMm)
    let singlesPerMm = Float(yarn.twistPerCm / 10) * look.singlesRatio  // turns per mm, not per cm
    let singlesSign = Float(yarn.singlesTwist.sign)
    for k in 0..<yarn.plies {
      for _ in 0..<look.fibersPerPly {
        let rho0 = rp * pow(rng.float(), 0.5 * look.centerBias)  // bias 1: uniform over the disk
        let phi0 = pi2 * rng.float()  // start angle
        let psi = pi2 * rng.float()  // migration phase
        let points = (0...steps).map { i in
          let s = path.range.lowerBound + Float(i) * path.lengthMm / Float(steps)
          let (_, n, b) = path.frame(at: s)
          let swing = (cos(pi2 * s / look.migrationPeriodMm + psi) + 1) / 2
          let rho = rho0 * simd_mix(look.migration.lowerBound, look.migration.upperBound, swing)
          let phi = phi0 + singlesSign * pi2 * singlesPerMm * s
          return plyCenter(k, at: s, yarn: yarn, path: path) + rho * (cos(phi) * n + sin(phi) * b)
        }
        for i in 0..<steps {
          segments.append(
            FiberSegment(
              a: points[i],
              b: points[i + 1],
              radius: rf,
              fiber: fiberId,
              index: UInt32(i),
            )
          )
        }
        fiberId += 1
      }
    }

    // Flyaways: hair-type only (Zhao's loop-type is later). Each leaves a ply's surface at a slant and
    // wanders a little over 8 segments.
    let flyaways = Int((look.flyawaysPerMm * path.lengthMm).rounded())
    for _ in 0..<flyaways {
      let s0 = simd_mix(path.range.lowerBound, path.range.upperBound, rng.float())
      let k = min(Int(rng.float() * Float(yarn.plies)), yarn.plies - 1)
      let phi = pi2 * rng.float()
      let (t, n, b) = path.frame(at: s0)
      let out = cos(phi) * n + sin(phi) * b  // away from the ply's center
      var p = plyCenter(k, at: s0, yarn: yarn, path: path) + rp * out
      let slant = simd_mix(Float(10), Float(40), rng.float()) * .pi / 180
      let along = rng.float() < 0.5 ? t : -t
      var d = normalize(cos(slant) * along + sin(slant) * out)
      let length = simd_mix(
        look.flyawayLengthMm.lowerBound,
        look.flyawayLengthMm.upperBound,
        rng.float(),
      )
      let step = length / 8
      for i in 0..<8 {
        var q = p + step * d
        q.z = max(q.z, rf)  // never through the card
        segments.append(FiberSegment(a: p, b: q, radius: rf, fiber: fiberId, index: UInt32(i)))
        p = q
        let jitter = SIMD3(rng.float(), rng.float(), rng.float()) - 0.5
        d = normalize(d + 0.15 * jitter)
      }
      fiberId += 1
    }

    return segments
  }

  /// A ply's radius: plies circles packed in the yarn's circle. One ply fills it.
  static func plyRadius(_ yarn: YarnStructure) -> Float {
    let r: Float = Float(yarn.diameterMm / 2.0)
    let p: Float = Float(yarn.plies)
    let pip = .pi / p  // half the angle each ply takes up

    return yarn.plies == 1 ? r : r * sin(pip) / (1 + sin(pip))
  }

  /// Ply k's center at s: on a circle of radius (yarn radius − ply radius) around the axis, turning with the ply twist.
  static func plyCenter(
    _ k: Int,
    at s: Float,
    yarn: YarnStructure,
    path: StrandPath,
  ) -> SIMD3<Float> {
    let (_, n, b) = path.frame(at: s)
    let p: Float = Float(yarn.plies)
    // The plies touch the yarn's edge: their centers sit at yarn radius − ply radius.
    let offset: Float = yarn.plies == 1 ? 0 : Float(yarn.diameterMm / 2) - plyRadius(yarn)
    let turnsPerMm = Float(yarn.twistPerCm / 10.0)
    let pi2: Float = .pi * 2.0
    let theta = pi2 * Float(k) / p + Float(yarn.plyTwist.sign) * pi2 * turnsPerMm * s

    return path.point(at: s) + offset * (cos(theta) * n + sin(theta) * b)
  }

  /// N fibers of radius r cover fill of the ply when N·r² = fill·rp², so r = rp·√(fill / N).
  static func fiberRadius(_ yarn: YarnStructure, look: FiberLook) -> Float {
    plyRadius(yarn) * sqrt(look.fill / Float(look.fibersPerPly))
  }
}
