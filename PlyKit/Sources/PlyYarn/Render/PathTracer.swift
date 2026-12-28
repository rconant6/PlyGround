//
//  PathTracer.swift
//  PlyKit
//
//  Created by Randy Conant on 12/15/26.
//

import simd

/// The CPU path tracer: one random path per sample, bouncing until it escapes to the studio, is stopped at
/// random, or runs out of bounces. YarnTracer.metal is its GPU twin.
enum PathTracer {
  static let maxDepth = 32  // light yarn needs many bounces inside the strand
  static let rouletteAfter = 4  // bounces before a path may be stopped at random

  /// The light arriving back along `ray`, by one random path.
  static func radiance(_ ray: Ray, in scene: YarnScene, rng: inout PCG32) -> SIMD3<Float> {
    var light = SIMD3<Float>.zero
    var beta = SIMD3<Float>(repeating: 1.0)
    var ray = ray

    blk: for depth in 0..<maxDepth {
      guard let hit = scene.intersect(ray) else {
        light += beta * scene.studio.radiance(ray.direction)
        break
      }

      switch hit.surface {
      case .card:
        let u = rng.float2()
        let r = u.x.squareRoot()
        let theta = 2.0 * .pi * u.y
        let wi = SIMD3<Float>(r * cos(theta), r * sin(theta), (1 - u.x).squareRoot())
        beta *= scene.cardAlbedo
        ray = Ray(origin: hit.point + SIMD3<Float>(0, 0, 1e-4), direction: wi)
      case .fiber(let k, let h):
        let seg = scene.segments[Int(k)]
        let wo = -ray.direction
        let frame = Frame(fiber: seg.tangent, toward: wo)
        let bsdf = FiberBSDF(h: h, sigmaA: scene.sigmaA, lobes: scene.lobes)

        guard let (wi, weight) = bsdf.sample(frame.local(wo), rng.float4()) else { break blk}
        beta *= weight
        ray = Ray(
          origin: hit.point,
          direction: normalize(frame.world(wi)),
          skip: .init(fiber: seg.fiber, segments: max(seg.index, 2) - 2...seg.index + 2),
        )
      }

      if depth >= rouletteAfter {
        let q = max(0.05, 1 - beta.max())  // the dimmer the path, the likelier it stops
        if rng.float() < q { break blk }
        beta /= 1 - q  // survivors stand in for the stopped ones, so the average stays right
      }
    }
    return light
  }
}
