//
//  Bobble+Moves.swift
//  PlyKit
//
//  Created by Randy Conant on 12/31/26.
//

extension Bobble {
  /// The same from either side: `.knit` is the RS name, so the ball is smooth on the RS whichever row it's on.
  public func moves(color: Int = 0) -> [Move] {
    // k1, yo, k1, ...: a yo between each pair of knits, all in one loop.
    let increase = (0..<stitches).map { $0.isMultiple(of: 2) ? Stitch.knit : .yo }
    var moves: [Move] = [.workInOne(increase, color: color)]
    for _ in 0..<rows {
      moves += [.turn, .work(.knit, count: stitches, color: color)]
    }
    moves.append(.passOver(stitches - 1))  // one loop is left
    return moves
  }
  /// Its moves in one sentence. The wording is to confirm.
  public func howTo(on side: Side) -> String {
    moves().sentence(on: side)
  }
}
