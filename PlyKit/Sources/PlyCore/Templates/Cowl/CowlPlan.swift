//
//  CowlPlan.swift
//  PlyKit
//
//  Created by Randy Conant on 12/10/26.
//

public struct CowlPlan: Hashable, Sendable {
  public let castOn, repeatsAround, repeatsUp, borderRounds, chartHeight, totalRounds: Int
  public let circumferenceCm, heightCm: Double  // as knitted
  public let yarn: YarnUse
}
