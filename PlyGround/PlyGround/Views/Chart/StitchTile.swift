//
//  StitchTile.swift
//  PlyGround
//
//  Created by Randy Conant on 12/27/26.
//

import PlyCore
import SwiftUI

/// A stitch's tile, in the bar and in the picker.
struct StitchTile: View {
  let stitch: Stitch

  @Binding var brush: ChartBrush

  var widest: CGFloat = .infinity  // points the swatch may take

  var body: some View {
    BrushTile(
      label: stitch == .noStitch ? "no st" : stitch.abbreviation(on: .rs),
      help: stitch.howTo(on: .rs) ?? stitch.name,
      picked: brush == .stitch(stitch),
      action: { brush = .stitch(stitch) },
    ) {
      StitchSample(
        stitch: stitch,
        cellSize: min(ChartDrawing.baseCell, widest / CGFloat(stitch.span)),
      )
      .frame(height: ChartDrawing.baseCell)  // a shrunk cable still lines up with its neighbors
    }
  }
}
