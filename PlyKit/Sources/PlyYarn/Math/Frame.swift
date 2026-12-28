//
//  Frame.swift
//  PlyKit
//
//  Created by Randy Conant on 12/15/26.
//

import simd

/// A right-handed orthonormal basis. Local coordinates are the components along x, y and z.
struct Frame {
  let x, y, z: SIMD3<Float>

  /// pbrt's fiber frame: x along the fiber, z the outgoing direction with its along-fiber part removed
  /// (the ribbon faces it), y = z × x. In it, sin(theta) is a direction's x, and phi is atan2(its z, its y).
  /// When wo runs along the fiber, any perpendicular stands in for z.
  init(fiber tangent: SIMD3<Float>, toward wo: SIMD3<Float>) {
    x = normalize(tangent)
    var p = wo - dot(wo, x) * x
    if length_squared(p) < 1e-12 {
      p = cross(x, abs(x.z) < 0.9 ? SIMD3<Float>(0, 0, 1) : SIMD3<Float>(1, 0, 0))
    }
    z = normalize(p)
    y = cross(z, x)
  }

  /// A world direction in this frame.
  func local(_ v: SIMD3<Float>) -> SIMD3<Float> {
    SIMD3(x: dot(v, x), y: dot(v, y), z: dot(v, z))
  }
  /// A direction in this frame, back in the world: local's inverse.
  func world(_ v: SIMD3<Float>) -> SIMD3<Float> {
    return v.x * x + v.y * y + v.z * z
  }
}
