//
//  RepeatBoxControls.swift
//  PlyGround
//
//  Created by Randy Conant on 12/22/26.
//
// The repeat box's controls: which columns repeat across and which rows repeat up.
import PlyCore
import SwiftUI

/// Four steppers: the box's first and last column and row, 1-based as the chart's numbers show them.
struct RepeatBoxControls: View {
  @Bindable var document: KnitDocument
  @Environment(\.undoManager) private var undo

  var body: some View {
    HStack(spacing: 12) {
      // Columns are numbered right to left from 1 (stitch 1 starts an RS row at the right edge),
      // so the box's rightmost column is its first number and its leftmost its last.
      HStack(spacing: 2) {
        Text("Cols \(colFrom)–\(colTo)").monospacedDigit()
        Stepper("First column", value: colFromBinding, in: 1...colTo).labelsHidden()
        Stepper("Last column", value: colToBinding, in: colFrom...chart.width).labelsHidden()
      }
      HStack(spacing: 2) {
        Text("Rows \(rowFrom)–\(rowTo)").monospacedDigit()
        Stepper("First row", value: rowFromBinding, in: 1...rowTo).labelsHidden()
        Stepper("Last row", value: rowToBinding, in: rowFrom...chart.height).labelsHidden()
      }
      Button("Whole chart") {
        setBox(.whole(width: chart.width, height: chart.height))
      }
      .disabled(chart.box == .whole(width: chart.width, height: chart.height))
    }
    .fixedSize()  // the labels never squeeze: "Cols 2–3" must stay readable
    .help("The repeat box: the columns worked again across the piece, and the rows worked again up it.")
  }

  private var chart: Chart<ColorStitch> { document.design.chart }
  private var box: RepeatBox { chart.box }

  // Shown numbers. Column c (0 at the left) shows as width − c; row r (0 at the bottom) as r + 1.
  private var colFrom: Int { chart.width - (box.cols.upperBound - 1) }
  private var colTo: Int { chart.width - box.cols.lowerBound }
  private var rowFrom: Int { box.rows.lowerBound + 1 }
  private var rowTo: Int { box.rows.upperBound }

  // Each stepper's range keeps from <= to, so the box can't come out empty; setBox's check is
  // the backstop.
  private var colFromBinding: Binding<Int> {
    Binding(
      get: { colFrom },
      set: { shown in
        setBox(RepeatBox(cols: box.cols.lowerBound..<(chart.width - shown + 1), rows: box.rows))
      },
    )
  }
  private var colToBinding: Binding<Int> {
    Binding(
      get: { colTo },
      set: { shown in
        setBox(RepeatBox(cols: (chart.width - shown)..<box.cols.upperBound, rows: box.rows))
      },
    )
  }
  private var rowFromBinding: Binding<Int> {
    Binding(
      get: { rowFrom },
      set: { shown in setBox(RepeatBox(cols: box.cols, rows: (shown - 1)..<box.rows.upperBound)) },
    )
  }
  private var rowToBinding: Binding<Int> {
    Binding(
      get: { rowTo },
      set: { shown in setBox(RepeatBox(cols: box.cols, rows: box.rows.lowerBound..<shown)) },
    )
  }

  private func setBox(_ newBox: RepeatBox) {
    try? document.edit("Change Repeat", undo: undo) { design throws(DesignError) in
      try design.chart.setBox(newBox)
    }
  }
}

#Preview {
  RepeatBoxControls(document: KnitDocument()).padding()
}
