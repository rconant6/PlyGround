//
//  FabricGeometry.swift
//  PlyKit
//
//  Created by Randy Conant on 12/13/26.
//

import PlyCore

/// A Fabric placed in space: one instance per stitch, and the piece's size.
public struct FabricGeometry: Sendable {
  public let instances: [StitchInstance]  // bottom row first, each row left->right
  public let size: SIMD2<Float>  // cm: widest row's width * all rows' height
  public let stitchSize: SIMD2<Float>  // cm: one cell, (stitchCm, rowCm)

  /// Each row is centered on the widest one, so a crown's shorter rows narrow evenly from both sides. A color
  /// past Palette.capacity takes the last one.
  public init(fabric: Fabric) {
    let w = Float(fabric.stitchCm)
    let h = Float(fabric.rowCm)
    self.size = .init((Float(fabric.widest) * w), Float(fabric.rows.count) * h)
    self.stitchSize = .init(w, h)
    var instances: [StitchInstance] = []
    instances.reserveCapacity(fabric.stitchCount)

    for (r, row) in fabric.rows.enumerated() {
      let n = Float(row.count)
      for (i, s) in row.enumerated() {
        let x = size.x / 2 + (Float(i) - (n - 1) / 2) * w
        let y = (Float(r) + 0.5) * h
        instances.append(
          StitchInstance(
            center: SIMD2<Float>(x, y),
            shape: StitchShape(s.stitch)!.rawValue,
            color: UInt32(min(s.color, Palette.capacity - 1)),
          )
        )
      }
    }

    self.instances = instances
  }
}
