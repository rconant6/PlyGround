//
//  Rib.swift
//  PlyKit
//
//  Created by Randy Conant on 12/10/26.
//

/// A rib: knit k, purl p, repeated. k2, p2 is the classic hat brim (stretchy, grips the head).
public struct Rib: Hashable, Codable, Sendable {
  public var knit: Int
  public var purl: Int

  public static let k2p2 = Rib(knit: 2, purl: 2)

  /// Each count, knit and purl alike. Wider ribs stop pulling in, so they stop behaving like rib (to confirm).
  public static let okCount = 1...4

  /// One repeat's stitches. A ribbed cast-on must be a multiple of this.
  public var repeatWidth: Int { knit + purl }

  /// Both counts in okCount.
  public func validate() throws(DesignError) {
    // Each count on its own: the sum would pass k0 p2 (no knit column) and refuse k2 p4.
    try Self.okCount.require(knit, or: .invalidSize)
    try Self.okCount.require(purl, or: .invalidSize)
  }

  /// One round of rib in worked order: `knit` knits, then `purl` purls, repeated across `count`.
  /// Precondition: count is a multiple of repeatWidth (the plan makes it one whenever there's a brim).
  public func worked(count: Int) -> [Stitch] {
    precondition(count.isMultiple(of: repeatWidth))

    let one: [Stitch] =
      Array(repeating: .knit, count: knit)
      + Array(repeating: .purl, count: purl)

    return Array(repeating: one, count: count / repeatWidth).flatMap { $0 }
  }
}
