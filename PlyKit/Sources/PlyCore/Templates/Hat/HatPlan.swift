//
//  HatPlan.swift
//  PlyKit
//
//  Created by Randy Conant on 12/12/26.
//

public struct HatPlan: Hashable, Sendable {
  public struct Crown: Hashable, Sendable {
    public let setup: EvenSpread?  // nil when body count already divides into sections
    public let sections: Int
    public let perSection: Int  // stitches in each section when the decreases start
    public let rounds: Int
    public let stitchesMade: Int
    public var endStitches: Int { sections }  // one per section after the last decrease: what the yarn threads through
  }

  public let castOn, brimRounds, repeatsAround, repeatsUp, chartHeight, bodyRounds, totalRounds: Int
  public let crown: Crown
  public let circumferenceCm, heightCm, crownCm: Double
  public let yarn: YarnUse  // stitches: brim + body + crown's count
}
