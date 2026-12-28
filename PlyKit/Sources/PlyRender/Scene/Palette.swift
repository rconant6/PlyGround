//
//  Palette.swift
//  PlyKit
//
//  Created by Randy Conant on 12/13/26.
//
import PlyCore

/// The yarn colors a fabric is drawn in, by index: the design's palette, or one yarn.
public struct Palette: Hashable, Sendable {
  /// The shader's array size: the most colors a design can have.
  public static let capacity = Materials.okColors.upperBound
  public private(set) var colors: [SIMD4<Float>]  // sRGB, alpha 1; never empty, never above capacity

  /// One yarn for everything, as sRGB with alpha 1.
  public init(yarn: SIMD4<Float>) {
    colors = [yarn]
  }
  /// A design's colors, in palette order, as sRGB with alpha 1. Empty gives Natural; past capacity is cut off.
  public init(colors: [YarnColor]) {
    let yarns = colors.isEmpty ? [.natural] : Array(colors.prefix(Self.capacity))
    self.colors = yarns.map { SIMD4(Float($0.red), Float($0.green), Float($0.blue), 1) }
  }

  /// Exactly `capacity` entries for the shader, padded with the last color.
  public var padded: [SIMD4<Float>] {
    colors + Array(repeating: colors.last!, count: (Self.capacity - colors.count))
  }
}
