//
//  BrushTile.swift
//  PlyGround
//
//  Created by Randy Conant on 12/27/26.
//

import SwiftUI

/// One tile: a swatch over a short label, tinted when picked.
struct BrushTile<Swatch: View>: View {
  let label: String
  let help: String
  let picked: Bool
  let action: () -> Void

  @ViewBuilder let swatch: Swatch

  var body: some View {
    Button(action: action) {
      VStack(spacing: 3) {
        swatch
          .overlay {
            Rectangle()
              .strokeBorder(.black.opacity(0.3), lineWidth: 0.5)
          }
        Text(label)
          .font(.caption2.monospaced())
          .foregroundStyle(picked ? .primary : .secondary)
      }
      .frame(minWidth: 40)
      .padding(4)
      .background {
        RoundedRectangle(cornerRadius: 6)
          .fill(picked ? Color.accentColor.opacity(0.25) : .clear)
      }
      .contentShape(Rectangle())  // the whole tile is clickable, not just the swatch and text
    }
    .buttonStyle(.plain)
    // No keyboard focus ring: the tinted tile already shows the brush, and the ring
    // stayed on whichever tile had focus, so the two could disagree.
    .focusEffectDisabled()
    .help(help)
  }
}
