//
//  StitchUnit.swift
//  PlyKit
//
//  Created by Randy Conant on 12/20/26.
//

/// One stitch as the knitter works it: one cell, or a whole cable or wrap. Made by units(of:from:), from a
/// chart's row or a fabric's.
public struct StitchUnit: Hashable, Sendable {
  public let cols: Range<Int>  // chart columns or places in a fabric's row: span of them, or 1
  public let stitch: Stitch
  public let color: Int  // its first cell's color: a cable is worked in one yarn
  public let broken: Bool  // a leftover cell of a cable or wrap, too few to make a whole one

  public init(cols: Range<Int>, stitch: Stitch, color: Int, broken: Bool) {
    self.cols = cols
    self.stitch = stitch
    self.color = color
    self.broken = broken
  }

  /// What it shows in the fabric, left to right from the RS. One entry for each stitch it makes.
  public var shown: [Stitch] {
    switch stitch {
    case .noStitch: []
    case .kfb: [.purl, .knit]
    default: broken ? [.knit] : Array(repeating: stitch, count: cols.count)
    }
  }

  /// The plain stitch seen at each of its places, left to right from the RS.
  public var faces: [Stitch] {
    switch stitch {
    case .cable(let c) where !broken:
      c.strands
        .sorted { $0.to.lowerBound < $1.to.lowerBound }
        .flatMap { Array(repeating: $0.purled ? Stitch.purl : .knit, count: $0.to.count) }
    case .cable, .bobble, .wrap:
      Array(repeating: .knit, count: cols.count)
    default: [stitch]  // not `shown`: a kfb read back from a row would count twice
    }
  }

  /// Cuts a row of cells into stitches, left to right. A run of one cable or wrap splits into whole ones from
  /// its left end; the cells left over come out one by one as broken. `first` is the place of cells[0].
  static func units(of cells: [some ChartCell], from first: Int = 0) -> [StitchUnit] {
    var units: [StitchUnit] = []
    units.reserveCapacity(cells.count)

    var i = 0
    while i < cells.count {
      let stitch = cells[i].stitch
      let span = stitch.span
      let end = cells[i...].firstIndex { $0.stitch != stitch } ?? cells.count

      while i < end {
        let whole = i + span <= end
        let n = whole ? span : 1
        units.append(
          StitchUnit(
            cols: (first + i)..<(first + i + n),
            stitch: stitch,
            color: cells[i].color,
            broken: !whole,
          )
        )
        i += n
      }
    }

    return units
  }
}
