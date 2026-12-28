//
//  ShawlPlan.swift
//  PlyKit
//
//  Created by Randy Conant on 12/21/26.
//

/// What to knit for a shawl: counts, and the blocked size (washed and pinned out to dry, which opens the
/// lace) after rounding to whole passes.
public struct ShawlPlan: Hashable, Sendable {
  public let castOn: Int
  public let edgeStitches: Int
  public let passes: Int            // times the box rows are worked
  public let added: Int             // repeats each half gains per pass
  public let totalRows: Int
  public let finalStitches: Int     // on the needle before the bind-off
  public let spineCm: Double        // depth, blocked
  public let wingspanCm: Double     // top edge, blocked

  /// The box's repeats in each half during pass p: 1 in the first.
  public func repeats(inPass p: Int) -> Int {
    return 1 + added * p
  }
}
