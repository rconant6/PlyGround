//
//  OrbitCamera.swift
//  PlyKit
//
//  Created by Randy Conant on 12/16/26.
//

import simd

/// A camera circling a target: yaw round the vertical, pitch above the horizontal, at a distance.
public struct OrbitCamera: Hashable, Sendable {
  public var target: SIMD3<Float>  // cm: what it looks at and turns around
  public var yaw: Float  // radians: 0 looks at the front (from +z)
  public var pitch: Float  // radians: + is above
  public var distance: Float  // cm from the target

  // a normal lens: little distortion close up (look)
  public static let fovY: Float = 35 * .pi / 180
  public static let near: Float = 1, far: Float = 1000  // cm
  public static let closest: Float = 12  // cm: about a hand's width from the yarn
  // never straight up or down, where lookAt's "up" fails
  public static let pitchLimit: Float = 80 * .pi / 180

  /// Where the camera is, in model space.
  public var eye: SIMD3<Float> {
    target + distance * [cos(pitch) * sin(yaw), sin(pitch), cos(pitch) * cos(yaw)]
  }

  /// The box in view at a three-quarter angle, with 15% to spare.
  public static func framing(
    lo: SIMD3<Float>,
    hi: SIMD3<Float>,
    aspect: Float,
  ) -> OrbitCamera {
    let center = (lo + hi) / 2
    // a sphere around the box
    let radius = max(length(hi - lo) / 2, 1)
    // the narrower of the two half-angles
    let half = min(fovY / 2, atan(tan(fovY / 2) * aspect))

    return OrbitCamera(
      target: center,
      yaw: 25 * .pi / 180,
      pitch: 12 * .pi / 180,
      distance: 1.15 * radius / sin(half),
    )
  }

  /// Drag: right turns the model right (the camera goes left); up lifts its front, as if you tipped it back.
  public mutating func orbit(byPoints d: SIMD2<Float>) {
    yaw -= d.x * 0.01
    pitch = simd_clamp(pitch - d.y * 0.01, -Self.pitchLimit, Self.pitchLimit)
  }

  /// Zoom: factor > 1 is closer; distance stays within closest…farthest.
  public mutating func zoom(by factor: Float, farthest: Float) {
    distance = simd_clamp(distance / factor, Self.closest, max(Self.closest, farthest))
  }

  /// World → camera: the camera at the origin, looking down −z.
  public func view() -> simd_float4x4 {
    let f = normalize(target - eye)
    let s = normalize(cross(f, [0, 1, 0]))
    let u = cross(s, f)

    return simd_float4x4(
      columns: (
        SIMD4<Float>(s.x, u.x, -f.x, 0),
        SIMD4<Float>(s.y, u.y, -f.y, 0),
        SIMD4<Float>(s.z, u.z, -f.z, 0),
        SIMD4<Float>(-dot(s, eye), -dot(u, eye), dot(f, eye), 1),
      )
    )
  }

  /// Camera → clip, with Metal's depth 0…1.
  public func projection(aspect: Float) -> simd_float4x4 {
    let ys = 1 / tan(Self.fovY / 2)
    let xs = ys / aspect
    let zs = Self.far / (Self.near - Self.far)

    return simd_float4x4(
      columns: (
        SIMD4<Float>(xs, 0, 0, 0),
        SIMD4<Float>(0, ys, 0, 0),
        SIMD4<Float>(0, 0, zs, -1),
        SIMD4<Float>(0, 0, zs * Self.near, 0),
      )
    )
  }

  /// World → clip, for the vertex shader: projection · view.
  public func viewProjection(aspect: Float) -> simd_float4x4 {
    return projection(aspect: aspect) * view()
  }
}
