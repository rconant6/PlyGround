//
//  Plan.swift
//  PlyKit
//
//  Created by Randy Conant on 12/9/26.
//

/// One template's plan, plus the numbers every plan has (for the schematic's summary)
public enum Plan: Hashable, Sendable {
  case scarf(ScarfPlan)
  case cowl(CowlPlan)
  case hat(HatPlan)
  case shawl(ShawlPlan)

  public var castOn: Int {
    switch self {
    case .scarf(let s): s.castOn
    case .cowl(let c): c.castOn
    case .hat(let h): h.castOn
    case .shawl(let s): s.castOn
    }
  }
}
