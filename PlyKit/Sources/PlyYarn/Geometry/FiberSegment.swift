//
//  FiberSegment.swift
//  PlyKit
//
//  Created by Randy Conant on 12/15/26.
//

import simd

/// One straight piece of one fiber. Copied to the GPU as is: 48 bytes, YarnGeometry.metal's Segment.
struct FiberSegment: Sendable {
  var a, b: SIMD3<Float>
  var radius: Float
  var fiber: UInt32  // which fiber
  var index: UInt32  // its place along that fiber, from 0

  var bounds: AABB {
    AABB(a, b).padded(by: radius)
  }
  var tangent: SIMD3<Float> { normalize(b - a) }

  /// The segment as a ribbon facing the ray: a hit where the ray passes within `radius` of the axis.
  /// t is along the ray at the closest approach; h is the signed offset across the fiber, −1…1, in the
  /// fiber frame's y (Frame(fiber: tangent, toward: −ray.direction)).
  func intersect(_ ray: Ray, tMin: Float, tMax: Float) -> (t: Float, h: Float)? {
    // Closest points between the ray o + t·d (|d| = 1) and the axis a + s·u, s in 0…1.
    let d = ray.direction
    let u = b - a
    let w = ray.origin - a
    let du = dot(d, u)
    let uu = dot(u, u)
    let dw = dot(d, w)
    let uw = dot(u, w)

    let denom = uu - du * du  // ≥ 0; 0 when the ray runs along the segment
    let s = simd_clamp(denom > 1e-12 * uu ? (uw - du * dw) / denom : 0, 0, 1)
    let axis = a + s * u  // the closest point on the segment, ends included
    let t = dot(axis - ray.origin, d)  // the ray's closest point to it

    guard t > tMin, t < tMax else { return nil }
    let q = ray.at(t) - axis  // from the axis to the ray

    guard dot(q, q) <= radius * radius else { return nil }
    let y = Frame(fiber: u, toward: -d).y

    return (t, simd_clamp(dot(q, y) / radius, -1, 1))
  }
}
