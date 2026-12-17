//
//  PieceMesh+Hat.swift
//  PlyKit
//
//  Created by Randy Conant on 12/16/26.
//

import PlyCore
import simd

extension PieceMesh {
  /// One ring per round, up the head from the brim line; the last round closes to a point.
  static func hat(_ fabric: Fabric, _ figure: Figure) -> Mesh {
    let rounds = fabric.rows.count
    let w = Float(fabric.stitchCm)
    let h = Float(fabric.rowCm)
    let size = SIMD2(Float(fabric.widthCm), Float(fabric.heightCm))

    // Ring k is the bottom of round k; the top ring (k = rounds) uses the last round's count.
    func count(_ k: Int) -> Int { fabric.rows[min(k, rounds - 1)].count }

    // The head's profile at arc s up from the brim line. A hat longer than the head goes straight up
    // from the top.
    func headAt(_ s: Float) -> (radius: Float, y: Float) {
      s <= figure.crownArc
        ? figure.headPoint(arc: s)
        : (radius: 0, y: figure.topY + (s - figure.crownArc))
    }

    // Rings 0…rounds, then one more: the point the last round is gathered to.
    return Mesh.grid(rows: rounds + 1, columns: columns, wraps: true) { k, j in
      let theta = 2 * .pi * Float(j) / Float(columns)

      if k == rounds + 1 {
        let top = SIMD3<Float>(0, headAt(Float(rounds) * h).y + thickness, 0)
        return (position: top, uv: [0.5, 1 - (size.y - h / 2) / size.y])
      }

      let s = Float(k) * h  // arc up the head so far
      let (head, y) = headAt(s)
      // The round's own radius, unstretched: its stitches laid in a circle.
      let natural = Float(count(k)) * w / (2 * .pi)
      // Stretched onto the head, or standing off it where the head narrows faster than the decreases.
      let rho = max(head, natural) + thickness
      // This round's stitches only, centered, as the Fabric tab draws them. At the front (θ = π) a
      // larger θ is further left, so the fabric reads left to right from outside.
      let x = size.x / 2 + (0.5 - Float(j) / Float(columns)) * Float(count(k)) * w

      return (
        position: [rho * sin(theta), y, -rho * cos(theta)], uv: [x / size.x, 1 - s / size.y],
      )
    }
  }
}
