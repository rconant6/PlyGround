//
//  Wrap+Moves.swift
//  PlyKit
//
//  Created by Randy Conant on 12/31/26.
//

extension Wrap {
  /// The same from either side: the stitches show as knits on the RS.
  public func moves(color: Int = 0) -> [Move] {
    let needle = Held.tool(.cableNeedle)
    return [
      .slip(stitches, from: .left, to: needle),
      .wrap(.cableNeedle, turns: turns),
      .work(.knit, count: stitches, color: color, from: needle),
    ]
  }
  /// Its moves in one sentence. The wording is to confirm.
  public func howTo(on side: Side) -> String {
    moves().sentence(on: side)
  }
}
