//
//  Stitch+Moves.swift
//  PlyKit
//
//  Created by Randy Conant on 12/31/26.
//

extension Stitch {
  var isOneMove: Bool {
    switch self {
    case .cable(_), .bobble(_), .wrap(_), .slip, .noStitch: false
    case .knit, .purl, .yo, .k2tog, .ssk, .ktbl, .p2tog,
      .ssp, .k3tog, .sssk, .sk2p, .cdd, .m1L, .m1R, .kfb:
      true
    }
  }
  var isPurled: Bool {
    switch self {
    case .purl, .p2tog, .ssp: true
    case .k2tog, .k3tog, .ssk, .sssk, .sk2p, .knit, .yo, .noStitch,
      .ktbl, .slip, .cdd, .m1L, .m1R, .kfb, .cable, .bobble, .wrap:
      false
    }
  }

  /// How `count` of it are worked on a row of that side.
  public func moves(on side: Side, count: Int = 1, color: Int = 0) -> [Move] {
    let once: [Move]
    switch self {
    case .noStitch: return []
    case .cable(let c): once = c.moves(on: side, color: color)
    case .bobble(let b): once = b.moves(color: color)
    case .wrap(let w): once = w.moves(color: color)
    case .slip:
      // The strand it leaves hides on the WS: behind on an RS row, in front on a WS one (to confirm).
      once = [.yarn(side == .rs ? .back : .front), .slip(1, from: .left, to: .right)]
    default: return [.work(self, count: count, color: color)]
    }
    return Array(repeating: once, count: count).flatMap { $0 }
  }
  /// How to work it, on the side it's worked from. Nil for a stitch its name already explains.
  public func howTo(on side: Side) -> String? {
    switch self {
    case .cable, .bobble, .wrap: moves(on: side).sentence(on: side)
    default: nil
    }
  }
}
