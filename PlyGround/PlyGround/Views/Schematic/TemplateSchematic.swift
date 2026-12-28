//
//  TemplateSchematic.swift
//  PlyGround
//
//  Created by Randy Conant on 12/13/26.
//
import SwiftUI

/// What each template's drawing provides. SchematicView picks one, fits it, and draws it:
/// the same shape as TemplateSpec in PlyCore, where the switch happens once and each template
/// owns its specifics.
protocol TemplateSchematic {
  /// (across, up) in cm as the piece lies flat, as knitted: what the pen's fit() scales.
  var extentCm: CGSize { get }
  /// Draw the piece into `frame`, which fit() sized to extentCm's proportions.
  func draw(_ ctx: inout GraphicsContext, in frame: CGRect, pen: SchematicPen)
  /// The template's own numbers, shown after the cast-on and before the yarn.
  func lines(pen: SchematicPen) -> [SummaryLine]
}
