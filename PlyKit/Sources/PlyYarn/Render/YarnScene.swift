//
//  YarnScene.swift
//  PlyKit
//
//  Created by Randy Conant on 12/15/26.
//

import PlyCore

/// What a ray can meet: the strand's fibers and the card, under the studio light. Built once per yarn.
struct YarnScene: Sendable {
  let segments: [FiberSegment]
  let bvh: BVH
  let look: FiberLook
  let sigmaA: SIMD3<Float>  // FiberBSDF.sigmaA(reflectance: linear color, betaN: look.betaN)
  let cardAlbedo: SIMD3<Float> = .init(repeating: 0.75)  // 0.75: light grey paper, linear
  let studio: Studio
  let lobes: FiberBSDF.Lobes

  /// What was hit. `h` is where across the fiber, −1…1.
  enum Surface {
    case card
    case fiber(
      segment: UInt32,
      h: Float,
    )
  }

  /// Where a ray landed: `t` along it, and that point.
  struct Hit {
    let t: Float
    let point: SIMD3<Float>
    let surface: Surface
  }

  /// Builds the fibers and the BVH: slow. The same seed gives the same strand.
  init(
    yarn: YarnStructure,
    color: YarnColor,
    look: FiberLook,
    path: StrandPath,
    studio: Studio,
    seed: UInt64,
  ) {
    self.segments = YarnGeometry.strand(yarn, look: look, path: path, seed: seed)
    self.bvh = BVH(segments)
    self.sigmaA = FiberBSDF.sigmaA(reflectance: ColorSpace.linear(color), betaN: look.betaN)
    self.look = look
    self.studio = studio
    self.lobes = FiberBSDF.Lobes(look: look)
  }

  /// The nearest thing the ray meets: a fiber, else the card (the plane z = 0), else nil.
  func intersect(_ ray: Ray) -> Hit? {
    let tCard = ray.direction.z < 0 ? -ray.origin.z / ray.direction.z : .infinity

    if let (seg, t, h) = bvh.intersect(ray, segments, tMin: 1e-4, tMax: tCard) {
      return Hit(t: t, point: ray.at(t), surface: .fiber(segment: seg, h: h))
    }
    // No fiber before the card: the card if the ray reaches it, else the ray escapes to the studio.
    return tCard.isFinite ? Hit(t: tCard, point: ray.at(tCard), surface: .card) : nil
  }
}
