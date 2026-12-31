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

  /// The repeat widths nearest `width` that come out close to `aroundCm`. `rib` is the brim's repeat, which
  /// must divide the cast-on too; 1 for none.
  static func fitting(near width: Int, aroundCm: Double, gauge: Gauge, rib: Int = 1) -> [Int] {
    RepeatFit.widths(near: width) { w in
      let n = castOn(aroundCm: aroundCm, gauge: gauge, repeats: [w, rib])
      return SizeMiss.isClose(askedCm: aroundCm, knitCm: gauge.widthCm(ofStitches: n))
    }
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
