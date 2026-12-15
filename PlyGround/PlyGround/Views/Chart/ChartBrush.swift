//
//  ChartBrush.swift
//  PlyGround
//
//  Created by Randy Conant on 12/14/26.
//

import PlyCore

/// What a drag paints: a stitch or a yarn, never both, so lace and color are painted independently.
enum ChartBrush: Hashable {
  case stitch(Stitch)  // sets the stitch, keeps the cell color
  case color(Int)  // sets the color, keeps the cell stitch

  func apply(to cell: inout ColorStitch) {
    switch self {
    case .stitch(let s): cell.stitch = s
    case .color(let c): cell.color = c
    }
  }
}
