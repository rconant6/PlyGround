//
//  SizeMiss.swift
//  PlyKit
//
//  Created by Randy Conant on 12/31/26.
//

/// A size that comes out further from what was asked than SizeMiss.tolerance, because a piece is worked in
/// whole repeats. With what would bring it closer, when something would.
public struct SizeMiss: Hashable, Sendable {
  /// Which measurement: around a tube, across a flat piece, its length, a tube's height, a shawl's depth.
  public enum Dimension: Hashable, Sendable { case around, width, length, height, depth }

  /// How far off a size can be, in percent, before it's worth saying. A starting guess, about 3 cm on a hat;
  /// the knitter sets it (to confirm).
  public static let tolerance = 5.0

  public let dimension: Dimension
  public let askedCm: Double
  public let knitCm: Double
  /// Repeat widths, in stitches, that come out inside the tolerance: the nearest narrower than the chart's
  /// and the nearest wider. Empty for a miss in rows.
  public let repeatWidths: [Int]
  /// The stitches at each side that make up the width with this chart's own repeat. Flat pieces only.
  public let edgeStitches: Int?

  /// How far off, as a share of the asked size: above 0 when it's knit too big.
  public var percent: Double { Self.percent(asked: askedCm, knit: knitCm) }

  /// Nil when the size is inside the tolerance.
  init?(
    _ dimension: Dimension,
    askedCm: Double,
    knitCm: Double,
    repeatWidths: [Int] = [],
    edgeStitches: Int? = nil,
  ) {
    guard !Self.isClose(askedCm: askedCm, knitCm: knitCm) else { return nil }
    self.dimension = dimension
    self.askedCm = askedCm
    self.knitCm = knitCm
    self.repeatWidths = repeatWidths
    self.edgeStitches = edgeStitches
  }

  /// Whether a size is inside the tolerance.
  static func isClose(askedCm: Double, knitCm: Double) -> Bool {
    abs(percent(asked: askedCm, knit: knitCm)) <= tolerance
  }

  private static func percent(asked: Double, knit: Double) -> Double { (knit - asked) / asked * 100 }
}
