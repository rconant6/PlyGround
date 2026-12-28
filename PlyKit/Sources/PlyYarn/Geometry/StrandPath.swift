//
//  StrandPath.swift
//  PlyKit
//
//  Created by Randy Conant on 12/15/26.
//

import simd

/// The swatch's centerline: a gentle S across the card, lying on it. It's planar (z = radius), so its
/// frame is the tangent, the in-plane normal and the card's normal, and never needs a twist correction.
struct StrandPath: Sendable {
  var lengthMm: Float = 60
  var amplitudeMm: Float = 3  // the S's sideways swing
  var radiusMm: Float  // the yarn's radius: the axis rests this high on the card

  /// The x values the strand runs over, centered on 0.
  var range: ClosedRange<Float> { (-lengthMm / 2)...(lengthMm / 2) }

  /// The axis at x = s. Parameterized by x, not arc length: the S is gentle enough (arc length
  /// 1.5% longer) that the twist's spacing error doesn't show.
  func point(at s: Float) -> SIMD3<Float> {
    let k = 2 * .pi / lengthMm

    return SIMD3<Float>(s, amplitudeMm * sin(k * s), radiusMm)
  }

  /// The right-handed frame at s: t along the strand, n in the card's plane, b = t × n = +z.
  func frame(at s: Float) -> (t: SIMD3<Float>, n: SIMD3<Float>, b: SIMD3<Float>) {
    let k = 2 * .pi / lengthMm

    let t = normalize(SIMD3<Float>(1, amplitudeMm * k * cos(k * s), 0))
    let b = SIMD3<Float>(0, 0, 1)
    let n = cross(b, t)

    return (t, n, b)
  }
}
