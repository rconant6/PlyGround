//
//  BobbleBuilder.swift
//  PlyGround
//
//  Created by Randy Conant on 12/31/26.
//

import PlyCore
import SwiftUI

/// Any bobble, from its numbers: for the ones the picker doesn't list.
struct BobbleBuilder: View {
  @Binding var brush: ChartBrush

  @State private var bobble = Bobble(stitches: 5, rows: 4)

  var body: some View {
    VStack(alignment: .leading, spacing: 8) {
      Text("Other bobble").font(.headline)

      Stepper(
        "Stitches: \(bobble.stitches)", value: $bobble.stitches, in: Bobble.okStitches, step: Bobble.step,
      )
      Stepper(
        "Rows: \(bobble.rows)", value: $bobble.rows, in: Bobble.okRows, step: Bobble.step,
      )

      BuiltStitch(stitch: .bobble(bobble), brush: $brush)
    }
  }
}
