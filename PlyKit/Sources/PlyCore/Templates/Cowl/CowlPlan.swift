//
//  CowlPlan.swift
//  PlyKit
//
//  Created by Randy Conant on 12/10/26.
//

/// What to knit for a cowl: counts, and the real size after rounding to whole repeats. borderRounds is at each
/// edge.
public struct CowlPlan: Hashable, Sendable {
  public let castOn, repeatsAround, repeatsUp, borderRounds, bodyRounds, totalRounds: Int
  public let circumferenceCm, heightCm: Double  // as knitted
}
