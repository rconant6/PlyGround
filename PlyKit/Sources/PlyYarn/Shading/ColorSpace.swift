//
//  ColorSpace.swift
//  PlyKit
//

import Foundation
import PlyCore
import simd

/// sRGB ↔ linear light, and the filmic curve. PlyCore's YarnColor is sRGB; the tracer works in linear.
enum ColorSpace {
  /// The yarn's color as linear light: each sRGB component decoded.
  static func linear(_ color: YarnColor) -> SIMD3<Float> {
    SIMD3(decode(Float(color.red)), decode(Float(color.green)), decode(Float(color.blue)))
  }

  /// sRGB → linear (IEC 61966-2-1): a straight line near black, then a 2.4 power curve.
  static func decode(_ v: Float) -> Float {
    v <= 0.04045 ? v / 12.92 : pow((v + 0.055) / 1.055, 2.4)
  }

  /// linear → sRGB, clamped to 0…1: the inverse of decode. 0.0031308 is decode's 0.04045 seen from
  /// the linear side.
  static func encode(_ v: Float) -> Float {
    let v = simd_clamp(v, 0, 1)
    return v <= 0.0031308 ? 12.92 * v : 1.055 * pow(v, 1 / 2.4) - 0.055
  }

  /// Narkowicz's fit of the ACES filmic curve: rolls highlights off instead of clipping them.
  static func filmic(_ x: SIMD3<Float>) -> SIMD3<Float> {
    let mapped = x * (2.51 * x + 0.03) / (x * (2.43 * x + 0.59) + 0.14)
    return simd_clamp(mapped, .zero, SIMD3(repeating: 1))
  }
}
