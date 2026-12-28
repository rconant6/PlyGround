//
//  YarnStructure.swift
//  PlyKit
//
//  Created by Randy Conant on 12/15/26.
//

import Foundation

/// How a yarn is built: what it's spun from, how many plies, how they're twisted, how thick it is.
/// Knitting facts, for drawing yarn now and for substitution warnings later. No Design holds one yet.
public struct YarnStructure: Hashable, Codable, Sendable {
  public var fiber: Fiber
  public var plies: Int  // 1 is a single
  public var plyTwist: Twist  // how the plies are twisted together
  public var twistPerCm: Double  // turns of the plies around each other per cm
  public var diameterMm: Double

  /// The singles are twisted the other way from the plying.
  public var singlesTwist: Twist { plyTwist.opposite }

  /// The ranges validate() checks: sanity limits with room around the standard builds, which run from 0.29
  /// to 1.6 turns per cm and from 1.2 to 6.4 mm thick (jumbo to lace, lace to jumbo).
  public static let okPlies = 1...8
  public static let okTwistPerCm = 0.1...10.0
  public static let okDiameterMm = 0.3...20.0

  /// The standard ply angle: the plies lie 30° off the strand's axis. Commercial knitting yarns sit
  /// roughly between 20° and 40° (to confirm).
  public static let plyAngleDegrees = 30.0

  public init(
    fiber: Fiber,
    plies: Int,
    plyTwist: Twist,
    twistPerCm: Double,
    diameterMm: Double,
  ) {
    self.fiber = fiber
    self.plies = plies
    self.plyTwist = plyTwist
    self.twistPerCm = twistPerCm
    self.diameterMm = diameterMm
  }

  /// A weight's usual build: 3 plies, plied S, the weight's diameter, twist from plyAngleDegrees (to confirm).
  public static func standard(_ weight: YarnWeight, fiber: Fiber = .wool) -> YarnStructure {
    let d = weight.diameterMm
    let twist = tan(Self.plyAngleDegrees.degreesToRadians) / (Double.pi * d / 10)
    return YarnStructure(
      fiber: fiber,
      plies: 3,
      plyTwist: .s,
      twistPerCm: twist,
      diameterMm: d,
    )
  }

  /// Each field in its range, else .invalidYarn.
  public func validate() throws(DesignError) {
    try Self.okPlies.require(plies, or: .invalidYarn)
    try Self.okTwistPerCm.require(twistPerCm, or: .invalidYarn)
    try Self.okDiameterMm.require(diameterMm, or: .invalidYarn)
  }
}

extension FloatingPoint {
  fileprivate var degreesToRadians: Self { self * .pi / 180 }
  fileprivate var radiansToDegrees: Self { self * 180 / .pi }
}
