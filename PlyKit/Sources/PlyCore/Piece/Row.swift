//
//  Row.swift
//  PlyKit
//
//  Created by Randy Conant on 12/31/26.
//

/// One row or round.
public struct Row: Hashable, Sendable {
  public let work: [Work]  // as worked from the RS: right to left across the fabric
  public let chartRow: Int?  // the chart row it works, from 0
  public let saysCount: Bool  // the pattern ends it with "— 88 sts"

  public init(_ work: [Work], chartRow: Int? = nil, saysCount: Bool = false) {
    self.work = work.filter { $0 != .plain(0) }
    self.chartRow = chartRow
    self.saysCount = saysCount
  }

  public func worked(on side: Side) -> [Work] {
    switch side {
    case .rs: work
    case .ws: work.map { $0.reversed }.reversed()
    }
  }
  public func seen(on side: Side, pass: Int = 0) -> [ColorStitch] {
    work.reversed().flatMap { $0.seen(on: side, pass: pass) }
  }
  public func moves(on side: Side, pass: Int = 0) -> [Move] {
    worked(on: side).flatMap { $0.moves(on: side, pass: pass) }
  }
  public func takes(pass: Int = 0) -> Int {
    work.map { $0.takes(pass: pass) }.reduce(0, +)
  }
  public func makes(pass: Int = 0) -> Int {
    work.map { $0.makes(pass: pass) }.reduce(0, +)
  }
  var isColored: Bool { work.contains(where: { $0.isColored }) }
  var gains: Int { work.map { $0.gains }.max() ?? 0 }
}
