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
      Stepper("Underneath: \(cable.under)", value: $cable.under, in: Cable.okSide)
      Picker("Crosses", selection: $cable.cross) {
        Text("Left").tag(Cable.Cross.front)
        Text("Right").tag(Cable.Cross.back)
      }
      .pickerStyle(.segmented)
      Toggle("Purl the stitches underneath", isOn: $cable.purled)

      HStack {
        StitchSample(stitch: .cable(cable))
        Text(cable.abbreviation).font(.body.monospaced())
        Button("Use") { brush = .stitch(.cable(cable)) }
      }

      Text(cable.howTo(on: .rs))
        .font(.caption)
        .foregroundStyle(.secondary)
    }
  }
}
