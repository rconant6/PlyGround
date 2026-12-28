//
//  Construction.swift
//  PlyKit
//
//  Created by Randy Conant on 12/9/26.
//

/// How the fabric is worked: back and forth in rows, or around in rounds.
public enum Construction: String, Hashable, Codable, Sendable {
  case flat, round

  /// The side facing the knitter on row r (from 0). In the round the work is never turned, so always RS.
  public func side(ofRow r: Int) -> Side {
    switch self {
    case .flat: Side(row: r)
    case .round: .rs
    }
  }

  /// What the pattern calls one row.
  public var rowWord: String {
    switch self {
    case .flat: "Row"
    case .round: "Rnd"
    }
  }
  /// What the pattern calls several rows.
  public var rowsWord: String {
    switch self {
    case .flat: "Rows"
    case .round: "Rnds"
    }
  }
}
