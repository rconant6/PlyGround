//
//  EvenSpread.swift
//  PlyKit
//
//  Created by Randy Conant on 12/10/26.
//

/// Spread a change from `from` to `to` stitches across one row or round, as evenly as possible.
public struct EvenSpread: Hashable, Sendable {
  /// One instruction of the spread, in worked order.
  public enum Step: Hashable, Sendable {
    case knit(Int)  // plain stitches
    case decrease  // k2tog: 2 stitches become 1
    case increase  // m1 (make one): a new stitch between 2
  }

  public let from: Int
  public let to: Int
  public let construction: Construction
  public let steps: [Step]

  /// The stitches this spread makes, in worked order. A decrease makes one k2tog. An increase (m1)
  /// makes one new stitch, drawn as a plain knit though a real m1 is twisted (to confirm).
  public var worked: [Stitch] {
    steps.flatMap { s -> [Stitch] in
      switch s {
      case .knit(let n): Array(repeating: .knit, count: n)
      case .decrease: [.k2tog]
      case .increase: [.knit]
      }
    }
  }

  /// The counts a spread takes. The limit is only against slips and overflow: even the widest scarf at the
  /// finest gauge allowed is 3000 stitches.
  public static let okCount = 1...10_000

  /// Throws .invalidShaping for a count outside okCount, or for more changes than one row can hold: a decrease
  /// needs 2 stitches of its own, an increase one to follow.
  public init(from: Int, to: Int, construction: Construction) throws(DesignError) {
    guard Self.okCount.contains(from), Self.okCount.contains(to) else { throw .invalidShaping }

    self.from = from
    self.to = to
    self.construction = construction
    self.steps = try Self.buildSteps(from: from, to: to, construction: construction)
  }

  /// The Bresenham-style spread: place each change after a running total of plain stitches,
  /// so the gaps always add up to exactly `plain` (rounding each gap separately could drift by one).
  private static func buildSteps(
    from: Int,
    to: Int,
    construction: Construction,
  ) throws(DesignError) -> [Step] {
    let changes = abs(to - from)
    guard changes > 0 else { return [.knit(from)] }

    let isDecreasing = from > to
    let action: Step = isDecreasing ? .decrease : .increase
    let plainCount: Int

    if isDecreasing {
      // every k2tog needs 2 stitches of its own
      guard changes <= from / 2 else { throw .invalidShaping }
      plainCount = from - 2 * changes
    } else {
      // at most one m1 per stitch
      guard changes <= from else { throw .invalidShaping }
      plainCount = from
    }

    // At most: one plain group before each change, plus a trailing group.
    var steps: [Step] = []
    steps.reserveCapacity(changes * 2 + 1)

    var placed = 0
    for i in 0..<changes {
      // Exact integer form of floor((i + φ) · plain / changes), where φ is where the first
      // change sits inside its gap:
      //   .round (φ = 1):   a full gap before each change; the round closes on itself, so no tail.
      //   .flat  (φ = 1/2): half a gap at each edge, so the row is symmetric.
      // Integer `/` truncates toward zero, which equals floor only because every term is
      // non-negative here (init keeps from and to in okCount). Keep that true if this ever takes signed input.
      // The switch is exhaustive on purpose: a new Construction must choose its φ here.
      let upto =
        switch construction {
        case .round: ((i + 1) * plainCount) / changes
        case .flat: ((2 * i + 1) * plainCount) / (2 * changes)
        }

      if upto > placed {
        steps.append(.knit(upto - placed))
        placed = upto
      }
      steps.append(action)
    }

    if plainCount > placed {
      steps.append(.knit(plainCount - placed))
    }

    return steps
  }
}
