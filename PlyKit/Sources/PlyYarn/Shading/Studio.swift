//
//  Studio.swift
//  PlyKit
//
//  Created by Randy Conant on 12/15/26.
//

import Foundation
import simd

/// The light: a dome from a dim horizon to a bright zenith, plus one round softbox.
/// Linear radiance, by eye.
struct Studio: Sendable {
  var zenith: SIMD3<Float> = .init(0.95, 0.95, 1.0)
  var horizon: SIMD3<Float> = .init(0.30, 0.30, 0.32)
  var keyDirection: SIMD3<Float> = normalize(.init(-0.5, 0.6, 1))
  var keyCosRadius: Float = cos(15 * .pi / 180)  // the softbox's edge, 15° from its center
  var keyRadiance: SIMD3<Float> = .init(6, 5.8, 5.4)

  static let standard: Studio = Studio(
    zenith: .init(0.95, 0.95, 1.0),
    horizon: .init(0.30, 0.30, 0.32),
    keyDirection: normalize(.init(-0.5, 0.6, 1)),
    keyCosRadius: cos(15 * .pi / 180),
    keyRadiance: .init(6, 5.8, 5.4),
  )

  /// The light arriving from `direction` (unit length).
  func radiance(_ direction: SIMD3<Float>) -> SIMD3<Float> {
    // Below the horizon (the card's side) gets the horizon's light; straight up gets the zenith's.
    let base = simd_mix(horizon, zenith, SIMD3(repeating: max(direction.z, 0)))
    return dot(direction, keyDirection) >= keyCosRadius ? base + keyRadiance : base
  }
}
