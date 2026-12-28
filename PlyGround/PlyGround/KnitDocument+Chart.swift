//
//  KnitDocument+Chart.swift
//  PlyGround
//
//  Created by Randy Conant on 12/25/26.
//

import Foundation
import PlyCore

/// What the chart's buttons and the Chart menu both do.
extension KnitDocument {
  /// Replaces the chart with a library entry's. Can't fail: entries are checked when the library loads.
  func insert(_ entry: StitchLibrary.Entry, undo: UndoManager?) {
    try? edit("Insert \(entry.name)", undo: undo) { design in
      design.chart = Chart(entry.chart)  // every cell in A; the box comes with it
    }
  }

  /// Whether the repeat box already covers every cell.
  var repeatsWholeChart: Bool {
    design.chart.box == wholeBox
  }

  /// Stretches the repeat box over the whole chart. Can't fail: a whole box always fits.
  func repeatWholeChart(undo: UndoManager?) {
    let whole = wholeBox
    try? edit("Change Repeat", undo: undo) { design throws(DesignError) in
      try design.chart.setBox(whole)
    }
  }

  /// The box over every cell of the chart as it is now.
  private var wholeBox: RepeatBox {
    .whole(width: design.chart.width, height: design.chart.height)
  }
}
