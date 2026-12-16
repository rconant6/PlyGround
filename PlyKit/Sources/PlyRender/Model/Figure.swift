//
//  Figure.swift
//  PlyKit
//
//  Created by Randy Conant on 12/16/26.
//

import simd

/// The mannequin's measurements, and the shape they give: what the pieces are draped on. Centimeters,
/// y up from the base of the neck, the front toward +z. Standard values are an average adult's (to confirm).
public struct Figure: Hashable, Sendable {
  public var headCm: Float = 56  // around the forehead; a hat design uses its own
  public var neckCm: Float = 36  // around the neck
  public var shoulderCm: Float = 40  // shoulder to shoulder
  public var chestDepthCm: Float = 22  // front to back
  public var torsoCm: Float = 50  // from the base of the neck to the bust's lower edge

  public static let standard = Figure()

  public init(headCm: Float = 56) {
    self.headCm = headCm
  }

  public static let neckHeight: Float = 8  // base of the neck to the jaw (look)
  static let shoulderDrop: Float = 8  // how far the shoulders slope below the neck's base (look)

  var neckRadius: Float { neckCm / (2 * .pi) }  // a circle's radius from its circumference
  var headRadius: Float { headCm / (2 * .pi) }  // at the brim line
  var bandY: Float { Self.neckHeight + 0.2 * headCm }
  var band: Float { 0.09 * headCm }
  var dome: Float { 0.17 * headCm }
  var topY: Float { bandY + band + dome }

  /// Arc length over the head from the brim line to the top of the crown: about 0.35 × headCm (19.5 cm
  /// for a 56 cm head), which is what a fitted beanie covers.
  var crownArc: Float {
    band + (1...64).reduce(0) { total, i in total + distance(chord(i - 1), chord(i)) }
  }

  /// Point i of the 64 along the dome, a quarter ellipse headRadius across and `dome` high: i = 0 is the
  /// band's top edge, i = 64 the top of the crown. crownArc and headPoint walk the same points.
  private func chord(_ i: Int) -> SIMD2<Float> {
    let phi = (.pi / 2) * Float(i) / 64
    return SIMD2(headRadius * cos(phi), bandY + band + dome * sin(phi))
  }

  /// The head's profile at arc length s above the brim line: its radius and height. Past the top: (0, topY).
  func headPoint(arc s: Float) -> (radius: Float, y: Float) {
    if s <= 0 { return (radius: headRadius, y: bandY) }
    if s <= band { return (radius: headRadius, y: bandY + s) }

    var left = s - band
    var prev = chord(0)
    for i in 1...64 {
      let next = chord(i)
      let step = distance(prev, next)
      if left <= step {
        let m = mix(prev, next, t: left / step)
        return (radius: m[0], y: m[1])
      }
      left -= step
      prev = next
    }

    return (radius: Float(0), y: topY)
  }

  /// The torso's width share at height y: 0 at the base of the neck, rounding over the shoulders to 1.
  func torsoShare(y: Float) -> Float {
    let ysd = (y + Self.shoulderDrop) / Self.shoulderDrop
    return y >= 0 ? 0 : y <= -Self.shoulderDrop ? 1 : (1 - (ysd * ysd)).squareRoot()
  }
  func torsoFrontZ(y: Float) -> Float {
    chestDepthCm / 2 * torsoShare(y: y)
  }

  /// The torso's front surface at (x, y): its z. nil off the body (beside it, above the neck's base, below the bust).
  func chestZ(x: Float, y: Float) -> Float? {
    guard y > -torsoCm else { return nil }
    let a = shoulderCm / 2 * torsoShare(y: y)
    guard abs(x) < a else { return nil }

    // The cross-section at y is an ellipse a wide and chestDepthCm / 2 · torsoShare deep: its front.
    let u = x / a
    return chestDepthCm / 2 * torsoShare(y: y) * (1 - u * u).squareRoot()
  }
}
