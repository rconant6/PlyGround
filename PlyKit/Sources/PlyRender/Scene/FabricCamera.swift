//
//  FabricCamera.swift
//  PlyKit
//
//  Created by Randy Conant on 12/14/26.
//

import simd

/// Where the view looks and how close. View points have their origin at the view's bottom-left, y up,
/// the same way up as the piece: an NSView's points as they come, a UIView's with y flipped
/// (FabricMTKView does it).
public struct FabricCamera: Hashable, Sendable {
  public var center: SIMD2<Float>  // cm: the piece point at the view's centre
  public var cmPerPoint: Float  // zoom: larger shows more of the piece
  // the memberwise init(center:cmPerPoint:) stays: the tests build cameras with it

  public static let closest: Float = 0.005  // 1 cm = 200 pt: a 0.5 cm stitch is 100 pt across
  public static let margin: Float = 1.05  // fit leaves 5% around the piece

  /// The whole piece in view, centred. A zero-sized view (before layout) gives 1 cm per point.
  public static func fit(_ size: SIMD2<Float>, in viewSize: SIMD2<Float>) -> FabricCamera {
    guard viewSize.x > 0, viewSize.y > 0 else {
      return self.init(center: size / 2, cmPerPoint: 1)
    }

    return self.init(
      center: size / 2,
      cmPerPoint: max(size.x / viewSize.x, size.y / viewSize.y) * margin,
    )
  }

  /// The piece follows the pointer: moving it right by d points moves the view's centre left.
  public mutating func pan(byPoints d: SIMD2<Float>) {
    center -= d * cmPerPoint
  }
  /// Zoom in by `factor` (> 1 is closer), keeping the piece point under `point` where it is.
  /// cmPerPoint stays within closest…farthest.
  public mutating func zoom(
    by factor: Float,
    around point: SIMD2<Float>,
    viewSize: SIMD2<Float>,
    farthest: Float,
  ) {
    let anchor = world(atPoint: point, viewSize: viewSize)  // the piece point under the pointer

    cmPerPoint = simd_clamp(cmPerPoint / factor, Self.closest, max(Self.closest, farthest))
    center = anchor - (point - viewSize / 2) * cmPerPoint
  }

  /// The piece point under a view point.
  public func world(atPoint p: SIMD2<Float>, viewSize: SIMD2<Float>) -> SIMD2<Float> {
    center + (p - viewSize / 2) * cmPerPoint
  }

  /// Piece cm → clip space (−1…1 both ways), for the vertex shader.
  public func viewProjection(viewSize: SIMD2<Float>) -> simd_float4x4 {
    let s = 2 / (viewSize * cmPerPoint)  // cm -> clip: the view's width is 2 clip units
    return simd_float4x4(
      columns: (
        SIMD4(s.x, 0, 0, 0),
        SIMD4(0, s.y, 0, 0),
        SIMD4(0, 0, 1, 0),
        SIMD4(-center.x * s.x, -center.y * s.y, 0, 1),
      )
    )
  }
}
