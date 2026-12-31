//
//  WindowModel.swift
//  PlyGround
//
//  Created by Randy Conant on 12/24/26.
//

import PlyCore
import SwiftUI

/// One window's state: what it shows and what's in hand. Views and menu items change this same object.
/// None of it is part of the design, so none of it is undoable or saved in the file.
@Observable final class WindowModel {
  /// What the More button opens. iPad only.
  enum Sheet: String, Identifiable {
    case settings, symbols
    var id: Self {
      self
    }
  }

  static let zoomRange: ClosedRange<Double> = 0.5...3  // 12 to 72 points a cell around the base 24 (a look)
  static let zoomStep = 1.25  // one Zoom In: four presses go from 1 to 2.4 (a look)

  let document: KnitDocument
  @ObservationIgnored weak var undo: UndoManager?  // the window's; menus have none of their own
  var center: Center = .chart
  var showSetup = true
  var brush = BrushMemory(.stitch(.purl))
  private(set) var zoom: Double  // always inside zoomRange
  var confirmRestart = false  // the Knit tab's "Start over?" is showing
  var confirmExport = false  // "Export anyway?" is showing
  var exporting = false  // the export panel is showing
  var sheet: Sheet?  // nil when none

  init(document: KnitDocument, zoom: Double = 1) {
    self.document = document
    self.zoom = Self.held(zoom)
  }

  /// Opens the export panel, or asks first when a chart mistake makes the pattern wrong.
  func export() {
    if document.derived.blocking.isEmpty { exporting = true } else { confirmExport = true }
  }

  /// `zoom` held inside zoomRange.
  static func held(_ zoom: Double) -> Double {
    guard zoom < Self.zoomRange.upperBound else { return Self.zoomRange.upperBound }
    guard zoom > Self.zoomRange.lowerBound else { return Self.zoomRange.lowerBound }

    return zoom
  }

  func setZoom(_ zoom: Double) {
    self.zoom = Self.held(zoom)
  }
  func zoomIn() {
    setZoom(zoom * Self.zoomStep)
  }
  func zoomOut() {
    setZoom(zoom / Self.zoomStep)
  }

  var canZoomIn: Bool { zoom < Self.zoomRange.upperBound }
  var canZoomOut: Bool { zoom > Self.zoomRange.lowerBound }
}
