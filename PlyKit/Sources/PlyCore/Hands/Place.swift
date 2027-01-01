//
//  Place.swift
//  PlyKit
//
//  Created by Randy Conant on 12/31/26.
//

/// Where a tool or the yarn is, as knitter faces the work
public enum Place: Hashable, Sendable {
  case leftHand, rightHand  // held, one needle in each
  case front, back  // toward and away
  case resting  // set down with loops still on it: stitch holder

  public var turned: Place {
    switch self {
    case .leftHand: .rightHand
    case .rightHand: .leftHand
    case .front: .back
    case .back: .front
    case .resting: self
    }
  }
}
