//
//  Construction.swift
//  PlyKit
//
//  Created by Randy Conant on 12/9/26.
//

/// What the piece is made from. Shared by every template, so switching templates keeps it.
public struct Materials: Hashable, Codable, Sendable {
  public var gauge: Gauge
  public var yarn: Yarn

  public static let standard: Materials = {
    let weight: YarnWeight = .worsted
    let yarn = Yarn(weight: weight, metersPerSkein: 200.0)

    return .init(gauge: weight.typicalGauge, yarn: yarn)
  }()

  public func validate() throws(DesignError) {
    try gauge.validate()
    try yarn.validate()
  }
}
