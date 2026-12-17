//
//  PieceMesh+Scarf.swift
//  PlyKit
//
//  Created by Randy Conant on 12/16/26.
//

import PlyCore
import simd

extension PieceMesh {
  /// Wrapped once round the neck, both ends hanging down the chest.
  static func scarf(_ fabric: Fabric, _ figure: Figure) -> Mesh {
    let length = Float(fabric.heightCm)
    let width = Float(fabric.widthCm)
    let rings = Int(length.rounded(.up))  // a ring every cm or so
    let across = 12

    return Mesh.grid(rows: rings, columns: across, wraps: false) { i, j in
      let s = -length / 2 + length * Float(i) / Float(rings)  // along the scarf, 0 at its middle
      let t = -1 + 2 * Float(j) / Float(across)  // across it, edge to edge

      var (p, a, half) = scarfPath(abs(s), width: width, figure: figure)
      if s < 0 {  // the left half, mirrored
        p.x = -p.x
        a.x = -a.x
      }
      var q = p + t * half * a
      // Over the collarbone the width turns from upright to flat, and its lower edge would dip into
      // the chest: keep every point a centimeter in front of it.
      if let chest = figure.chestZ(x: q.x, y: q.y) { q.z = max(q.z, chest + 1) }

      return (position: q, uv: [(t + 1) / 2, 1 - (s + length / 2) / length])
    }
  }

  /// The right half's centerline at arc u from the middle: where it is, which way its width runs, and
  /// half its width there. The left half is the mirror image in x.
  static func scarfPath(
    _ u: Float,
    width w: Float,
    figure: Figure,
  ) -> (point: SIMD3<Float>, across: SIMD3<Float>, half: Float) {
    let rw = figure.neckRadius + 1.2  // round the neck, with room for bulk (look)
    let yn = Figure.neckHeight / 2  // halfway up the neck
    let bunched = min(w / 2, 0.4 * Figure.neckHeight)  // the width crumples round the neck (look)
    let yTop: Float = -3  // where the ends start down the chest, below the collarbone (look)
    let xh = max(rw, w / 2 + 1)  // each end's centerline, clear of the other

    let p1 = SIMD3<Float>(rw, yn, 0)
    let p2 = SIMD3<Float>(xh, yTop, figure.torsoFrontZ(y: yTop) + 1)
    let a1 = .pi * rw / 2
    let a2 = distance(p1, p2)

    // 1: from the back of the neck round to its side, the width standing up.
    if u <= a1 {
      let phi = u / rw
      return (point: [rw * sin(phi), yn, -rw * cos(phi)], across: [0, 1, 0], half: bunched)
    }

    // 2: over the collarbone, turning flat and widening.
    if u <= a1 + a2 {
      let f = (u - a1) / a2
      let across = normalize(mix(SIMD3<Float>(0, 1, 0), SIMD3<Float>(1, 0, 0), t: f))
      return (point: mix(p1, p2, t: f), across: across, half: bunched + (w / 2 - bunched) * f)
    }

    // 3: straight down the chest, a centimeter off it.
    let y = yTop - (u - a1 - a2)
    let z = figure.torsoFrontZ(y: max(y, -figure.torsoCm)) + 1
    return (point: [xh, y, z], across: [1, 0, 0], half: w / 2)
  }
}
