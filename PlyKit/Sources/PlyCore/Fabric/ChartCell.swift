//
//  ChartCell.swift
//  PlyKit
//
//  Created by Randy Conant on 12/14/26.
//

/// What a chart cell promises. Chart's grid and it knitting checks use only this, so they are written once
/// for every kind of cell. Used as a generic constraint (Chart<Cell: CharCell>), never as 'any CharCell'
public protocol ChartCell: Hashable, Codable, Sendable {
  /// This stitch in A, the main color: what a new or resized chart fills with
  init(_ stitch: Stitch)
  var stitch: Stitch { get set }

  /// The yarn it's worked in: an index into Materials.colors. 0 is A, the main color.
  var color: Int { get }
}

extension ChartCell {
  /// The cell as a ColorStitch: waht the fabric and the pattern work with, whatever the chart holds
  public var colored: ColorStitch {
    ColorStitch(stitch, color: color)
  }
}
