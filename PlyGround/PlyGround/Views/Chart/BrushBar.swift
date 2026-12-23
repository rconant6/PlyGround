//
//  BrushBar.swift
//  PlyGround
//
//  Created by Randy Conant on 12/14/26.
//

// BrushBar: the strip under the chart. Stitch tiles, then a tile per palette color; the brush is highlighted.
import PlyCore
import SwiftUI

struct BrushBar: View {
  @Binding var brush: ChartBrush
  let colors: [YarnColor]

  var body: some View {
    HStack(spacing: 2) {
      ForEach(Stitch.allCases, id: \.self) { s in
        BrushTile(
          label: s.paletteLabel,
          help: s.name,  // tooltip: "Knit two together"
          picked: brush == .stitch(s),
          action: { brush = .stitch(s) },
        ) {
          // The swatch looks exactly like a chart cell.
          ZStack {
            Rectangle().fill(s.swatchFill)
            Text(s.swatchText).font(s.swatchFont).foregroundStyle(.black)
          }
        }
      }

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
        }
      }
    }
    .padding(3)
    .background(RoundedRectangle(cornerRadius: 8).fill(.quaternary))
  }
}

/// One tile: a 22-point swatch over a short label, tinted when picked. Serves only BrushBar.
fileprivate struct BrushTile<Swatch: View>: View {
  let label: String
  let help: String
  let picked: Bool
  let action: () -> Void
  @ViewBuilder let swatch: Swatch

  var body: some View {
    Button(action: action) {
      VStack(spacing: 3) {
        swatch
          .frame(width: 22, height: 22)
          .overlay { Rectangle().strokeBorder(.black.opacity(0.3), lineWidth: 0.5) }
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

extension Stitch {
  /// A stitch swatch is white, like an empty cell; no stitch is grey, as in the chart.
  fileprivate var swatchFill: Color {
    self == .noStitch ? Color.gray.opacity(0.45) : Color.white
  }

  /// What the swatch shows: the chart symbol. A cable has no one-cell symbol (the chart draws its
  /// crossing over every cell), so its tile shows the abbreviation ("C4F") in small type instead.
  fileprivate var swatchText: String {
    span > 1 ? abbreviation(on: .rs) : symbol
  }
  /// Small enough that "C4F" fits the 22-point swatch; nil keeps the symbol's usual size.
  fileprivate var swatchFont: Font? {
    span > 1 ? .system(size: 7, weight: .bold) : nil
  }

  /// The tile's short name: the stitch's right-side abbreviation, as a chart key lists it
  /// (k, p, yo, k2tog, ssk). No stitch has no abbreviation, since it isn't worked.
  fileprivate var paletteLabel: String {
    self == .noStitch ? "no st" : abbreviation(on: .rs)
  }
}

#Preview {
  @Previewable @State var brush: ChartBrush = .stitch(.purl)
  BrushBar(brush: $brush, colors: [.natural, YarnColor.suggested[1]]).padding()
}
