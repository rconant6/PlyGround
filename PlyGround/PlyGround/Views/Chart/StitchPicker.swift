//
//  StitchPicker.swift
//  PlyGround
//
//  Created by Randy Conant on 12/27/26.
//

import PlyCore
import SwiftUI

/// Every stitch in its group, and a builder each for cables, bobbles and wraps. Shown in a popover.
struct StitchPicker: View {
  @Binding var brush: ChartBrush

  var body: some View {
    ScrollView {
      VStack(alignment: .leading, spacing: 12) {
        ForEach(StitchGroup.allCases, id: \.self) { group in
          Text(group.name).font(.headline)
          LazyVGrid(columns: columns(for: group), alignment: .leading) {
            ForEach(group.stitches, id: \.self) { stitch in
              StitchTile(stitch: stitch, brush: $brush)
            }
          }
        }
        Divider()
        CableBuilder(brush: $brush)
        Divider()
        BobbleBuilder(brush: $brush)
        Divider()
        WrapBuilder(brush: $brush)
      }
      .padding()
    }
    .frame(width: 420, height: 560)
  }

  /// As many columns as fit, each wide enough for the group's widest stitch.
  private func columns(for group: StitchGroup) -> [GridItem] {
    let span = group.stitches.map(\.span).max() ?? 1
    let widest = CGFloat(span) * ChartDrawing.baseCell + 12  // 12: the tile's padding, plus air
    return [GridItem(.adaptive(minimum: max(64, widest)))]  // 64: room for the label "sl1 wyib"
  }
}

#Preview {
  @Previewable @State var brush: ChartBrush = .stitch(.purl)
  StitchPicker(brush: $brush)
}
