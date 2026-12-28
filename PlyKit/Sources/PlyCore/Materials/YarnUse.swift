//
//  YarnUse.swift
//  PlyKit
//
//  Created by Randy Conant on 12/11/26.
//

/// The yarn one color of a piece takes: its stitches, and the meters and whole skeins they need.
public struct YarnUse: Hashable, Sendable {
  public let stitches: Int  // every stitch worked in it, first row to last
  public let carried: Int  // stitches it floats behind; 0 in a one-color piece
  public let meters: Double
  public let skeins: Int  // 0 for a color the piece doesn't use

  public init(stitches: Int, carried: Int = 0, materials: Materials) {
    self.stitches = stitches
    self.carried = carried
    self.meters =
      materials.gauge.meters(forStitches: stitches) + materials.gauge.meters(carrying: carried)
    self.skeins = materials.yarn.skeins(forMeters: self.meters)
  }
}
