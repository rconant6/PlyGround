//
//  ColorStitch.swift
//  PlyKit
//
//  Created by Randy Conant on 12/14/26.
//

/// A stitch worked in one of the design's colors: the cell of a design's chart, and every stitch of its fabric.
/// Codable as { "color", "stitch" }.
public struct ColorStitch: ChartCell {
  public var stitch: Stitch
  public var color: Int // index into Materials.colors; 0 is A

  public init(_ stitch: Stitch) {
    self.init(stitch, color: 0)
  }
  public init(_ stitch: Stitch, color: Int) {
    self.stitch = stitch
    self.color = color
  }
}
