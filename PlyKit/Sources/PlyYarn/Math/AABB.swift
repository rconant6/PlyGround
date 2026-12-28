//
//  AABB.swift
//  PlyKit
//
//  Created by Randy Conant on 12/15/26.
//

import simd

/// An axis-aligned box: a fiber segment's bounds, and every BVH node's.
struct AABB: Sendable {
  var lo, hi: SIMD3<Float>

  /// lo = +∞, hi = −∞: the union's identity, so folding boxes can start from it.
  static let empty = AABB(lo: SIMD3(repeating: .infinity), hi: SIMD3(repeating: -.infinity))

  /// The box with these corners as they are: only `empty` needs lo above hi.
  private init(lo: SIMD3<Float>, hi: SIMD3<Float>) {
    self.lo = lo
    self.hi = hi
  }

  /// The box around two points, in either order.
  init(_ a: SIMD3<Float>, _ b: SIMD3<Float>) {
    lo = pointwiseMin(a, b)
    hi = pointwiseMax(a, b)
  }

  /// The box around both.
  func union(_ other: AABB) -> AABB {
    AABB(lo: pointwiseMin(lo, other.lo), hi: pointwiseMax(hi, other.hi))
  }

  /// Grown by r on every side.
  func padded(by r: Float) -> AABB {
    AABB(lo: lo - r, hi: hi + r)
  }

  var centroid: SIMD3<Float> { (lo + hi) * 0.5 }

  /// 0, 1 or 2: the axis the box is longest along (the first, on a tie).
  var longestAxis: Int {
    let size = hi - lo
    if size.x >= size.y && size.x >= size.z { return 0 }
    return size.y >= size.z ? 1 : 2
  }

  /// The slab test. `inverse` is 1 / ray.direction, worked out once per ray. A zero direction
  /// component gives ±∞ there, which the min and max handle.
  func hit(_ ray: Ray, inverse: SIMD3<Float>, tMin: Float, tMax: Float) -> Bool {
    let t0 = (lo - ray.origin) * inverse
    let t1 = (hi - ray.origin) * inverse
    let near = max(pointwiseMin(t0, t1).max(), tMin)
    let far = min(pointwiseMax(t0, t1).min(), tMax)
    return near <= far
  }
}
