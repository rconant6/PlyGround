//
//  PieceMesh+Cowl.swift
//  PlyKit
//
//  Created by Randy Conant on 12/16/26.
//

import PlyCore
import simd

extension PieceMesh {
  /// A tube hung from the back of the neck: its bottom edge on the shoulders, its front sagging, a tall
  /// one gathered into folds.
  static func cowl(_ fabric: Fabric, _ figure: Figure) -> Mesh {
    let c = Float(fabric.widthCm)  // around
    let height = Float(fabric.heightCm)
    let rn = figure.neckRadius

    let r = max(c / (2 * .pi), rn + thickness)  // it can't be tighter than the neck
    let zc = -(rn + thickness) + r  // the center, pushed forward so the back just touches the neck
    let sag = min(0.6 * (r - rn), height / 2)  // slack lets the front drop (look, to confirm)

    // A cowl taller than the neck would cover the face standing straight, so it's gathered to below the
    // jaw (look), in a fold for each 6 cm or so of fabric (look).
    let worn = min(height, Figure.neckHeight + 2)
    let folds = height > worn ? max(1, Int((height / 6).rounded())) : 0
    // How far a fold stands out: each slant is the hypotenuse of (worn / 2·folds, depth), so the fabric's
    // length up the cowl stays exactly `height` and the texture isn't squashed.
    let depth: Float =
      folds > 0
      ? height / Float(2 * folds) * (1 - (worn / height) * (worn / height)).squareRoot() : 0
    // 8 rings a fold, else a ring every cm or so.
    let rings = folds > 0 ? 8 * folds : Int(height.rounded(.up))

    return Mesh.grid(rows: rings, columns: columns, wraps: true) { k, j in
      let theta = 2 * .pi * Float(j) / Float(columns)
      let along = height * Float(k) / Float(rings)  // up the fabric, 0 at the cast-on
      let drop = sag * (1 - cos(theta)) / 2  // 0 at the back, all of it at the front

      // Out to the fold's crest and back: a triangle wave, 0 at each fold's ends and 1 at its middle.
      let p = along * Float(folds) / height
      let f = p - p.rounded(.down)
      let rho = r + depth * (1 - abs(2 * f - 1))

      let position = SIMD3<Float>(
        rho * sin(theta),
        along * worn / height - drop,
        zc - rho * cos(theta),
      )
      return (position: position, uv: [1 - Float(j) / Float(columns), 1 - along / height])
    }
  }
}
