//
//  Construction.swift
//  PlyKit
//
//  Created by Randy Conant on 12/9/26.
//

/// How the fabric is worked: back and forth in rows, or around in rounds
public enum Construction: String, Hashable, Codable, Sendable {
  case flat, round

  public func side(ofRow r: Int) -> Side {
    switch self {
    case .flat: Side(row: r)
    case .round: .rs
    }
  }

  public var rowWord: String {
    switch self {
    case .flat: "Row"
    case .round: "Rnd"
    }
  }
  public var rowsWord: String {
    switch self {
    case .flat: "Rows"
    case .round: "Rnds"
    }
  }
}
