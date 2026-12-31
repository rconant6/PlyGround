//
//  BuiltStitch.swift
//  PlyGround
//
//  Created by Randy Conant on 12/31/26.
//

import PlyCore
import SwiftUI

/// What a builder has made: its drawing, its name, a button to paint with it, and how to work it.
/// Two views with no stack around them: the builder's VStack lays them out.
struct BuiltStitch: View {
  let stitch: Stitch

  @Binding var brush: ChartBrush

  /// Points the drawing may take. The widest cable, 6/3/6, has 15 cells and has to leave room in the
  /// picker for its name and the button.
  private static let widest: CGFloat = 220

  var body: some View {
    HStack {
      StitchSample(
        stitch: stitch,
        cellSize: min(ChartDrawing.baseCell, Self.widest / CGFloat(stitch.span)),
      )
      Text(stitch.abbreviation(on: .rs)).font(.body.monospaced())
      Button("Use") { brush = .stitch(stitch) }
    }

    if let howTo = stitch.howTo(on: .rs) {
      Text(howTo)
        .font(.caption)
        .foregroundStyle(.secondary)
    }
  }
}
