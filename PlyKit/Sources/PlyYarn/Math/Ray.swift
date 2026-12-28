//
//  Ray.swift
//  PlyKit
//
//  Created by Randy Conant on 12/15/26.
//

/// A ray through the scene, in mm.
struct Ray {
  var origin: SIMD3<Float>
  var direction: SIMD3<Float>  // unit length

  /// A ray leaving a fiber ignores these segments of that fiber, so it can't hit its own ribbon at t ~ 0.
  var skip: Skip? = nil

  /// A run of one fiber's segments, by their index along it.
  struct Skip {
    let fiber: UInt32
    let segments: ClosedRange<UInt32>
  }

  /// The point t mm along the ray.
  func at(_ t: Float) -> SIMD3<Float> { origin + t * direction }
}
