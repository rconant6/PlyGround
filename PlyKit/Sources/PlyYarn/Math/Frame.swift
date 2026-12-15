//
//  Frame.swift
//  PlyKit
//
//  Created by Randy Conant on 12/15/26.
//

import simd

struct Frame {
  /// A right-handed orthonormal basis. Local coordinates are the components along x, y, and z.
  let x, y, z: SIMD3<Float>

  /// pbrt's fiber frame: x along the fiber, z the outgoing direction with its along-fiber part removed
  /// (the ribbon faces it), y = z * x. In it, sin(theta) is a direction's x, and phi is atan2(its, z, its, y).
  init(fiber tangent: SIMD3<Float>, toward wo: SIMD3<Float>) {
    x = normalize(tangent)
    var p = wo - dot(wo, x) * x
    if length_squared(p) < 1e-12 {
      p = cross(x, abs(x.z) < 0.9 ? SIMD3<Float>(0, 0, 1) : SIMD3<Float>(1, 0, 0))
    }
    z = normalize(p)
    y = cross(z, x)
  }

  func local(_ v: SIMD3<Float>) -> SIMD3<Float> {
    SIMD3(x: dot(v, x), y: dot(v, y), z: dot(v, z))
  }
  func world(_ v: SIMD3<Float>) -> SIMD3<Float> {
    return v.x * x + v.y * y + v.z * z
  }
}
