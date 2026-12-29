//
//  StitchUnit.swift
//  PlyKit
//
//  Created by Randy Conant on 12/20/26.
//

/// One stitch as the knitter works it: one cell, or a whole cable. Made by
/// Chart.units(inRow:cols:).
public struct StitchUnit: Hashable, Sendable {
  public let cols: Range<Int>  // the chart columns it covers: span cells, or 1
  public let stitch: Stitch
  public let color: Int  // its first cell's color: a cable is worked in one yarn
  public let broken: Bool  // a leftover cable cell, too few to make a whole cable

  /// What it shows in the fabric, left to right from the RS. One entry for each stitch it makes.
  public var shown: [Stitch] {
    switch stitch {
    case .noStitch: [Stitch]()
    case .kfb: [.purl, .knit]
    case .cable(let c):
      if broken {
        [stitch]
      } else {
        switch c.cross {
        case .front:
          Array(repeating: stitch, count: c.over)
            + Array(repeating: c.purled ? .purl : stitch, count: c.under)
        case .back:
          Array(repeating: c.purled ? .purl : stitch, count: c.under)
            + Array(repeating: stitch, count: c.over)
        }
      }
    default: [stitch]
    }
  }

  public init(cols: Range<Int>, stitch: Stitch, color: Int, broken: Bool) {
    self.cols = cols
    self.stitch = stitch
    self.color = color
    self.broken = broken
  }
}
