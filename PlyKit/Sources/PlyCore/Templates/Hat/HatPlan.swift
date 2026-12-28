//
//  HatPlan.swift
//  PlyKit
//
//  Created by Randy Conant on 12/12/26.
//

/// What to knit for a hat: counts, and the real size after rounding to whole repeats. heightCm is the whole
/// hat, brim edge to crown top; crownCm is the crown's part of it.
public struct HatPlan: Hashable, Sendable {
  /// The crown: `sections` equal wedges, each losing a stitch every other round until one is left.
  public struct Crown: Hashable, Sendable {
    public let setup: EvenSpread?  // nil when body count already divides into sections
    public let sections: Int
    public let perSection: Int  // stitches in each section when the decreases start
    public let rounds: Int  // the setup round included
    public let stitchesMade: Int  // every stitch its rounds make, the setup round's included
    public var endStitches: Int { sections }  // one per section after the last decrease: what the yarn threads through
  }

  public let castOn, brimRounds, repeatsAround, repeatsUp, bodyRounds, totalRounds: Int
  public let crown: Crown
  public let circumferenceCm, heightCm, crownCm: Double
}
