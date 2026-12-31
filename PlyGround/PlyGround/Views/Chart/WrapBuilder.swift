//
//  WrapBuilder.swift
//  PlyGround
//
//  Created by Randy Conant on 12/31/26.
//

import PlyCore
import SwiftUI

/// Any wrap, from its numbers: for the ones the picker doesn't list.
struct WrapBuilder: View {
  @Binding var brush: ChartBrush

  @State private var wrap = Wrap(stitches: 4, turns: 2)

  var body: some View {
    VStack(alignment: .leading, spacing: 8) {
      Text("Other wrap").font(.headline)

      Stepper("Stitches: \(wrap.stitches)", value: $wrap.stitches, in: Wrap.okStitches)
      Stepper("Turns: \(wrap.turns)", value: $wrap.turns, in: Wrap.okTurns)

      BuiltStitch(stitch: .wrap(wrap), brush: $brush)
    }
  }
}
