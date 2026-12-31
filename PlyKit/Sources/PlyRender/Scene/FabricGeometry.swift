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
  public let marks: [MarkInstance]  // drawn after the stitches, in this order
  public let size: SIMD2<Float>  // cm: widest row's width * all rows' height
  public let stitchSize: SIMD2<Float>  // cm: one cell, (stitchCm, rowCm)

  /// Each row is centered on the widest one, so a crown's shorter rows narrow evenly from both sides. A cable
  /// or a wrap is drawn as the plain stitch seen at each of its places, in its first cell's color, and
  /// a cable, bobble or wrap adds its marks on top. A color past Palette.capacity takes the last one.
  public init(fabric: Fabric) {
    let w = Float(fabric.stitchCm)
    let h = Float(fabric.rowCm)
    self.size = .init((Float(fabric.widest) * w), Float(fabric.rows.count) * h)
    self.stitchSize = .init(w, h)
    var instances: [StitchInstance] = []
    instances.reserveCapacity(fabric.stitchCount)

    let mLayout = MarkLayout(stitchSize: stitchSize, pieceHeight: size.y)
    var crossings: [MarkInstance] = []
    var raised: [MarkInstance] = []

    for (r, row) in fabric.rows.enumerated() {
      let start = (size.x - Float(row.count) * w) / 2
      let y = (Float(r) + 0.5) * h

      for unit in fabric.units(inRow: r) {
        let color = UInt32(min(unit.color, Palette.capacity - 1))
        let left = start + Float(unit.cols.lowerBound) * w

        for (i, face) in unit.faces.enumerated() {
          instances.append(
            StitchInstance(
              center: SIMD2<Float>(left + (Float(i) + 0.5) * w, y),
              shape: StitchShape(face)!.rawValue,  // nil only for noStitch, which a row never holds
              color: color,
            )
          )
        }

        switch unit.stitch {
        case .cable(let c):
          crossings.append(contentsOf: mLayout.crossing(c, left: left, row: r, color: color))
        case .bobble(let b):
          raised.append(mLayout.bobble(b, left: left, row: r, color: color))
        case .wrap(let wrap):
          raised.append(mLayout.wrap(wrap, left: left, row: r, color: color))
        default: break
        }
      }
    }
    self.instances = instances
    // A crossing reaches into the rows above, so bobbles and wraps are drawn after all of them.
    self.marks = crossings + raised
  }
}
