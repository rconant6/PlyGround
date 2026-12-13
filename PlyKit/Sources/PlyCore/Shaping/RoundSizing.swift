//
//  RoundSizing.swift
//  PlyKit
//
//  Created by Randy Conant on 12/10/26.
//

/// The cast-on for a tube: whole number of every repeat that has to fit around it.
enum RoundSizing {  // internal things like cowl and hat use
  static func castOn(aroundCm: Double, gauge: Gauge, repeats widths: [Int]) -> Int {
    let step = widths.reduce(1, lcm)
    let ideal = gauge.stitches(forCm: aroundCm)
    let n = max(1, Int((ideal / Double(step)).rounded()))

    return n * step
  }

  private static func gcd(_ a: Int, _ b: Int) -> Int {
    var x = abs(a)
    var y = abs(b)
    while y != 0 {
      (x, y) = (y, x % y)
    }
    return x
  }

  internal static func lcm(_ a: Int, _ b: Int) -> Int {
    guard a != 0, b != 0 else { return 0 }
    return (abs(a) / gcd(a, b)) * abs(b)
  }
}
