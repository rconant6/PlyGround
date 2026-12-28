//
//  RoundSizing.swift
//  PlyKit
//
//  Created by Randy Conant on 12/10/26.
//

/// Sizing a tube, for the templates worked in the round (the cowl and the hat).
enum RoundSizing {
  /// The cast-on nearest `aroundCm` that every repeat in `widths` divides (the chart's, and a hat's rib), and
  /// never less than one of their common multiple.
  static func castOn(aroundCm: Double, gauge: Gauge, repeats widths: [Int]) -> Int {
    let step = widths.reduce(1, lcm)
    let ideal = gauge.stitches(forCm: aroundCm)
    let n = max(1, Int((ideal / Double(step)).rounded()))

    return n * step
  }

  /// Greatest common divisor, by Euclid's algorithm.
  private static func gcd(_ a: Int, _ b: Int) -> Int {
    var x = abs(a)
    var y = abs(b)
    while y != 0 {
      (x, y) = (y, x % y)
    }
    return x
  }

  /// Least common multiple: the smallest count both divide. 0 if either is 0.
  internal static func lcm(_ a: Int, _ b: Int) -> Int {
    guard a != 0, b != 0 else { return 0 }
    return (abs(a) / gcd(a, b)) * abs(b)
  }
}
