//
//  SwatchCamera.swift
//  PlyKit
//
//  Created by Randy Conant on 12/15/26.
//

import simd

/// A pinhole camera above the card, tipped toward it, framing the strand's middle 50 mm.
struct SwatchCamera: Sendable {
  let origin: SIMD3<Float>
  let corner: SIMD3<Float>  // pixel (0, 0)'s top-left corner on the viewport
  let across: SIMD3<Float>, down: SIMD3<Float>  // one pixel's step right and down

  /// The viewport goes through lookAt, square to the view: vfovDegrees tall, and as wide as the image's shape.
  init(
    width: Int,
    height: Int,
    lookFrom: SIMD3<Float> = [0, -25, 90],
    lookAt: SIMD3<Float> = [0, 0, 0],
    up: SIMD3<Float> = [0, 1, 0],
    vfovDegrees: Float = 16,
  ) {
    let w = normalize(lookFrom - lookAt)
    let u = normalize(cross(up, w))
    let v = cross(w, u)
    let focus = length(lookFrom - lookAt)
    let vh = 2 * tan(vfovDegrees * .pi / 360) * focus  // half the field of view, in radians
    let vw = vh * Float(width) / Float(height)

    self.origin = lookFrom
    self.corner = lookFrom - w * focus - (vw / 2) * u + (vh / 2) * v
    self.across = u * vw / Float(width)
    self.down = -v * vh / Float(height)
  }

  /// The ray through (x, y), in pixels from the top-left: fractional for jitter.
  func ray(_ x: Float, _ y: Float) -> Ray {
    Ray(origin: origin, direction: normalize(corner + x * across + y * down - origin))
  }
}
