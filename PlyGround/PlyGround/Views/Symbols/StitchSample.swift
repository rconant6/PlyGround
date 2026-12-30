//
//  StitchSample.swift
//  PlyGround
//
//  Created by Randy Conant on 12/25/26.
//

import PlyCore
import SwiftUI

/// One stitch as the chart draws it: one cell, or a cable's whole run.
struct StitchSample: View {
  let stitch: Stitch

  var cellSize: CGFloat = ChartDrawing.baseCell

  var body: some View {
    if let chart = try? Chart(
      width: stitch.span,
      height: 1,
      fill: ColorStitch(stitch),
    ) {
      let drawing = ChartDrawing(
        chart: chart,
        colors: [.natural],
        construction: .flat,
        cellSize: cellSize,
      )
      Canvas { ctx, _ in drawing.drawCellsOnly(&ctx) }
        .frame(width: drawing.gridSize.width, height: drawing.gridSize.height)
    }
  }
}
