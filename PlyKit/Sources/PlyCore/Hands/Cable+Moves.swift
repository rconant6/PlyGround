//
//  Cable+Moves.swift
//  PlyKit
//
//  Created by Randy Conant on 12/31/26.
//

extension Cable {
  /// How it's worked on a row of that side. The group reached first waits on the cable needle: the bottom right
  /// of the picture on an RS row, the bottom left on a WS row.
  public func moves(on side: Side, color: Int = 0) -> [Move] {
    let knit: Stitch = twisted ? .ktbl : .knit
    let top = (stitch: knit, count: over)
    // With a middle, `purled` means the middle, and the bottom strand is knit.
    let bottom = (stitch: purled && middle == 0 ? .purl : knit, count: under)

    // From the WS the picture is mirrored, so the strand reached first is the other one.
    let topWaits = (cross == .front) == (side == .rs)
    let (first, waiting) = topWaits ? (bottom, top) : (top, bottom)
    let needle = Held.tool(.cableNeedle)

    var moves: [Move] = [
      .slip(waiting.count + middle, from: .left, to: needle),
      .put(.cableNeedle, cross == .front ? .front : .back),  // the same place from either side
      .work(first.stitch, count: first.count, color: color),
    ]
    if middle > 0 {
      moves += [
        .slip(middle, from: needle, to: .left),
        .work(purled ? .purl : knit, count: middle, color: color),
      ]
    }
    moves.append(.work(waiting.stitch, count: waiting.count, color: color, from: needle))
    return moves
  }
  /// Its moves in one sentence. The wording is to confirm.
  public func howTo(on side: Side) -> String {
    moves(on: side).sentence(on: side)
  }
}
