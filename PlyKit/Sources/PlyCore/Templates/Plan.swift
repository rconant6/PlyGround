//
//  Plan.swift
//  PlyKit
//
//  Created by Randy Conant on 12/9/26.
//

/// One template's plan, plus the numbers every plan has (for the schematic's summary)
public enum Plan: Hashable, Sendable {
  case scarf(ScarfPlan)  // cowl(CowlPlan), hat(HatPlan)

  public var castOn: Int {
    switch self {
    case .scarf(let s): s.castOn
    }
  }
  public var meters: Double {
    switch self {
    case .scarf(let s): s.meters
    }
  }
  public var skeins: Int {
    switch self {
    case .scarf(let s): s.skeins
    }
  }
}
