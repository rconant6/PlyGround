//
//  SymbolKey.swift
//  PlyGround
//
//  Created by Randy Conant on 12/25/26.
//

import PlyCore
import SwiftUI

/// The key to the chart: every stitch, its symbol, its abbreviation on each side, and its name.
/// All the wording here is to confirm with the knitter. The symbols, abbreviations and names are
/// PlyCore's, so a correction there fixes the chart, the pattern and this key together.
struct SymbolKey: View {
  /// The chart's own marks (ChartDrawing draws them), in words.
  private static let marks: [(name: String, meaning: String)] = [
    (
      "Red outline",
      "The repeat box: its columns repeat across the piece, its rows repeat up it."
    ),
    (
      "Red band and number",
      "The row makes more or fewer stitches than it uses."
    ),
    (
      "Orange band and number",
      "The row doesn't use the number of stitches the row below made."
    ),
    (
      "Purple outline",
      "A long float: the unused yarn crosses too many stitches (over \(ChartIssue.longestFloat))."
    ),
    (
      "Accent-colored outline (usually blue)",
      "In the Knit tab, the row to work now."
    ),
  ]

  var body: some View {
    ScrollView {
      VStack(alignment: .leading, spacing: 16) {
        Grid(alignment: .leading, horizontalSpacing: 20, verticalSpacing: 8) {
          GridRow {
            Text("Symbol")
            Text("RS")
            Text("WS")
            Text("Stitch")
          }
          .font(.headline)

          ForEach(StitchGroup.allCases, id: \.self) { group in
            Text(group.name).font(.subheadline.bold())  // not in a GridRow, so it spans them all

            ForEach(group.stitches, id: \.self) { stitch in
              GridRow {
                StitchSample(stitch: stitch)
                Text(stitch.abbreviation(on: .rs))
                Text(stitch.abbreviation(on: .ws))
                VStack(alignment: .leading, spacing: 2) {
                  Text(stitch.name)
                  if let rs = stitch.howTo(on: .rs), let ws = stitch.howTo(on: .ws) {
                    Group {
                      Text(rs)
                      Text("On a WS row: \(ws)")
                    }
                    .font(.caption)
                    .foregroundStyle(.secondary)
                  }
                }
              }
            }
          }
        }
        Text(
          "RS is the right side, the one that shows. WS is the wrong side. In the round, every row is RS."
        )
        .font(.caption)
        .foregroundStyle(.secondary)

        Divider()

        Text("Marks on the chart").font(.headline)
        ForEach(Self.marks, id: \.name) { mark in
          VStack(alignment: .leading, spacing: 2) {
            Text(mark.name)
            Text(mark.meaning).foregroundStyle(.secondary)
          }
        }
      }
      .padding()
      .frame(maxWidth: .infinity, alignment: .leading)
    }
  }
}
