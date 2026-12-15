//
//  YarnColor.swift
//  PlyKit
//
//  Created by Randy Conant on 12/14/26.
//

import Foundation

/// One color of yarn ina  design's palette. The color is plain sRGB numbers, so PlyCore stays Foundation-only;
/// the app and PlyRender turn it into their own color types.
public struct YarnColor: Hashable, Codable, Sendable {
  public var name: String  // "Natural", "Navy"; may be empty (the letter stands in)
  public var red, green, blue: Double  // sRGB, 0...1

  /// Each component clamped to 0...1; NaN becomes 0. A color picker can hand back wide-gamut values
  public init(name: String, red: Double, green: Double, blue: Double) {
    self.name = name
    self.red = red.isFinite ? min(max(red, 0), 1) : 0
    self.green = green.isFinite ? min(max(green, 0), 1) : 0
    self.blue = blue.isFinite ? min(max(blue, 0), 1) : 0
  }

  /// Undyed wool, the first color of every new design.
  public static let natural: YarnColor = .init(name: "Natural", red: 0.92, green: 0.88, blue: 0.80)
  /// What "Add Color" offers, in order: classic Fair Isle shades, approximate. Not a yarn database (to confirm).
  /// natural, Navy, Red, Gold, Moss, Charcoal, Sky, Rose
  public static let suggested: [YarnColor] = [
    Self.natural,
    .init(name: "Navy", red: 0.15, green: 0.20, blue: 0.38),
    .init(name: "Red", red: 0.68, green: 0.13, blue: 0.15),
    .init(name: "Gold", red: 0.85, green: 0.65, blue: 0.20),
    .init(name: "Moss", red: 0.36, green: 0.45, blue: 0.25),
    .init(name: "Charcoal", red: 0.22, green: 0.22, blue: 0.24),
    .init(name: "Sky", red: 0.55, green: 0.72, blue: 0.86),
    .init(name: "Rose", red: 0.85, green: 0.55, blue: 0.60),
  ]

  /// Every component in 0...1: a decoded file isn't clamped by the init
  public func validate() throws(DesignError) {
    let ok = 0.0...1.0
    try ok.require(red, or: .invalidColor)
    try ok.require(green, or: .invalidColor)
    try ok.require(blue, or: .invalidColor)
  }
}
