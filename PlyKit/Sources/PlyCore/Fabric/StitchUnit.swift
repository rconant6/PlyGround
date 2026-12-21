//
//  StitchUnit.swift
//  PlyKit
//
//  Created by Randy Conant on 12/20/26.
//

/// One stitch as the knitter works it: one cell, or a whole cable. Used by Chart, PatternWriter and the
/// chart editor, so it has its own file.
public struct StitchUnit: Hashable, Sendable {
  public let cols: Range<Int>  // the chart columns it covers: span cells, or 1
  public let stitch: Stitch
  public let color: Int  // its first cell's color: a cable is worked in one yarn
  public let broken: Bool  // a leftover cable cell, too few to make a whole cable

  public init(cols: Range<Int>, stitch: Stitch, color: Int, broken: Bool) {
    self.cols = cols
    self.stitch = stitch
    self.color = color
    self.broken = broken
  }
}
