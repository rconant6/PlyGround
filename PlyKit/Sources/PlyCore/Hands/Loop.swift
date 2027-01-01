//
//  Loop.swift
//  PlyKit
//
//  Created by Randy Conant on 12/31/26.
//

/// One loop on a tool.
public struct Loop: Hashable, Sendable {
  public let stitch: Stitch  // what made it, by its RS name. A cast-on loop counts as .knit
  public let color: Int  // the yarn's index in the design's colors
  public let wale: Int?  // the cast-on column it grew from (a wale is a column of stitches); nil when it
  // grew from none, as a yo does
}
