//
//  BrushBar.swift
//  PlyGround
//
//  Created by Randy Conant on 12/14/26.
//

import PlyCore
import SwiftUI

/// The strip under the chart: everyday stitches, the last other one picked, More, then the colors.
struct BrushBar: View {
  @Binding var brush: ChartBrush
  let colors: [YarnColor]

  @State private var showPicker = false
  @State private var recent: Stitch?  // the last stitch picked that isn't everyday

  static let everyday: [Stitch] = [.knit, .purl, .yo, .k2tog, .ssk, .noStitch]

  /// The stitch tiles, in order. A function of its inputs, so a test can call it w/o a view.
  static func tiles(brush: ChartBrush, recent: Stitch?) -> [Stitch] {
    // The brush comes first, so the tile is right on the same frame as the pick.
    if case .stitch(let s) = brush, !everyday.contains(s) { return everyday + [s] }
    if let recent { return everyday + [recent] }
    return everyday
  }

  /// The picker's brush: setting it also closes the popover.
  private var picked: Binding<ChartBrush> {
    Binding(
      get: { brush },
      set: {
        brush = $0
        showPicker = false
      },
    )
  }

  var body: some View {
    HStack(spacing: 2) {
      ForEach(Self.tiles(brush: brush, recent: recent), id: \.self) { stitch in
        // Four cells at most, so a 12-stitch cable can't push the colors off the iPad.
        StitchTile(stitch: stitch, brush: $brush, widest: 4 * ChartDrawing.baseCell)
      }

      Button("More stitches", systemImage: "ellipsis.circle") { showPicker = true }
        .labelStyle(.iconOnly)
        .buttonStyle(.plain)
        .padding(.horizontal, 6)
        .help("More stitches")
        .popover(isPresented: $showPicker) { StitchPicker(brush: picked) }

      Divider().frame(height: 36)

      ForEach(colors.indices, id: \.self) { i in
        let yarn = colors[i]
        BrushTile(
          label: PatternWriter.letter(i),
          help: yarn.name.isEmpty ? "Color \(PatternWriter.letter(i))" : yarn.name,
          picked: brush == .color(i),
          action: { brush = .color(i) },
        ) {
          ZStack {
            Rectangle().fill(yarn.color)
            Text(PatternWriter.letter(i)).foregroundStyle(yarn.ink)
          }
          .frame(width: ChartDrawing.baseCell, height: ChartDrawing.baseCell)
        }
      }
    }
    .padding(3)
    .background(RoundedRectangle(cornerRadius: 8).fill(.quaternary))
    .onChange(of: brush, initial: true) {
      if case .stitch(let s) = brush, !Self.everyday.contains(s) { recent = s }
    }
  }
}

#Preview {
  @Previewable @State var brush: ChartBrush = .stitch(.purl)
  BrushBar(brush: $brush, colors: [.natural, YarnColor.suggested[1]]).padding()
}
