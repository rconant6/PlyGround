//
//  Materials.swift
//  PlyKit
//
//  Created by Randy Conant on 12/9/26.
//

/// What the piece is made from. Shared by every template, so switching templates keeps it.
public struct Materials: Hashable, Codable, Sendable {
  public var gauge: Gauge
  public var yarn: Yarn
  public var colors: [YarnColor] = [.natural]

  /// Stranded work uses two colors a row, but a piece can use many across its rows; 8 is generous (to confirm).
  /// PlyRender's Palette.capacity is this upper bound.
  public static let okColors = 1...8

  /// What a new design is made from: worsted, the middling weight most patterns use (to confirm).
  public static let standard: Materials = standard(.worsted)

  /// What a new design in this weight starts with: the weight's typical gauge and one natural yarn.
  public static func standard(_ weight: YarnWeight) -> Materials {
    // 200 m a skein is a common length for worsted, used here for every weight. Real skeins differ:
    // bulky ones are usually shorter (to confirm).
    let yarn = Yarn(weight: weight, metersPerSkein: 200.0)

    return .init(gauge: weight.typicalGauge, yarn: yarn)
  }

  /// Gauge, yarn, the number of colors and each color in range.
  public func validate() throws(DesignError) {
    try gauge.validate()
    try yarn.validate()
    try Self.okColors.require(colors.count, or: .invalidColor)
    for c in colors { try c.validate() }
  }
}
