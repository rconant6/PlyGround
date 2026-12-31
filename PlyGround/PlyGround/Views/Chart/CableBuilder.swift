//
//  CableBuilder.swift
//  PlyGround
//
//  Created by Randy Conant on 12/27/26.
//

import PlyCore
import SwiftUI

/// Any cable, from its numbers: for the ones the picker doesn't list
struct CableBuilder: View {
  @Binding var brush: ChartBrush

  @State private var cable = Cable(over: 3, under: 1, cross: .front, purled: true)

  var body: some View {
    VStack(alignment: .leading, spacing: 8) {
      Text("Other cable").font(.headline)

      Stepper("On top: \(cable.over)", value: $cable.over, in: Cable.okSide)
      Stepper("Held in the middle: \(cable.middle)", value: $cable.middle, in: Cable.okMiddle)
      Stepper("Underneath: \(cable.under)", value: $cable.under, in: Cable.okSide)
      Picker("Crosses", selection: $cable.cross) {
        Text("Left").tag(Cable.Cross.front)
        Text("Right").tag(Cable.Cross.back)
      }
      .pickerStyle(.segmented)
      Toggle(
        cable.middle == 0 ? "Purl the stitches underneath" : "Purl the middle stitches",
        isOn: $cable.purled,
      )
      Toggle("Twist the knit stitches", isOn: $cable.twisted)

      BuiltStitch(stitch: .cable(cable), brush: $brush)
    }
  }
}
