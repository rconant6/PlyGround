//
//  Tool.swift
//  PlyKit
//
//  Created by Randy Conant on 12/31/26.
//

/// A thing that holds loops
public struct Tool: Hashable, Sendable {
  public enum Kind: Hashable, Sendable {
    case needle, doublePointed, cableNeedle, stitchHolder, wasteYarn

    public var name: String {
      switch self {
      case .needle: "needle"
      case .doublePointed: "double-pointed needle"
      case .cableNeedle: "cable needle"
      case .stitchHolder: "stitch holder"
      case .wasteYarn: "waste yarn"
      }
    }

  }

  public let id: Int  // tells tools of one kind apart: two needles are 0 and 1
  public let kind: Kind

  public static let cableNeedle: Tool =
    Self.init(id: 0, kind: .cableNeedle)

  public init(id: Int, kind: Kind) {
    self.id = id
    self.kind = kind
  }
}
