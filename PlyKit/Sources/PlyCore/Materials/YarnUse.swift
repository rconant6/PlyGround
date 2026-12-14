//
//  YarnUse.swift
//  PlyKit
//
//  Created by Randy Conant on 12/11/26.
//

/// The yarn a plan takes: every stitch it makes, and the meters and whole skeins those need
public struct YarnUse: Hashable, Sendable {
  public let stitches: Int  // every stitch worked, cast-on round to the last
  public let meters: Double
  public let skeins: Int

  public init(stitches: Int, materials: Materials) {
    self.stitches = stitches
    self.meters = materials.gauge.meters(forStitches: stitches)
    self.skeins = materials.yarn.skeins(forMeters: meters)
  }
}
