//
//  Mannequin.swift
//  PlyKit
//
//  Created by Randy Conant on 12/16/26.
//

import simd

/// The figure as a mesh: head, neck and torso, each a surface of revolution. No uv: it's drawn in one tint.
enum Mannequin {
  static let columns = 48  // around: smooth enough at this size
  static let tint = SIMD4<Float>(0.80, 0.78, 0.76, 1)  // a pale grey dress form (look)

  /// The three parts as one mesh. They overlap where they meet, so no gap shows.
  static func mesh(_ figure: Figure) -> Mesh {
    // The head: the lower head, chin to brim line, as a quarter ellipse (headRadius across, `low` high),
    // then the brim line over the crown to the top by arc length, the same curve the hat is draped on.
    let r = figure.headRadius
    let low = 0.2 * figure.headCm  // the lower head's height, chin to brim line
    var head: [(radius: Float, y: Float)] = (0...16).map { i in
      let phi = -.pi / 2 + (.pi / 2) * Float(i) / 16  // −π/2 at the chin up to 0 at the brim line
      return (radius: r * cos(phi), y: figure.bandY + low * sin(phi))
    }
    head += (1...24).map { k in figure.headPoint(arc: figure.crownArc * Float(k) / 24) }

    // The neck: a plain cylinder, sunk 2 cm into the torso and 4 cm into the head so no gap shows.
    let neck: [(radius: Float, y: Float)] = [
      (radius: figure.neckRadius, y: -2),
      (radius: figure.neckRadius, y: Figure.neckHeight + 4),
    ]

    // The torso: 25 heights from the bust's lower edge up to the neck's base, squared so they bunch
    // near the top, where the shoulders curve.
    let torso: [(radius: Float, y: Float)] = (0...24).map { i in
      let t = Float(i) / 24
      let y = -figure.torsoCm * (1 - t) * (1 - t)
      return (radius: figure.torsoShare(y: y), y: y)
    }

    var mesh = revolve(head)
    mesh.append(revolve(neck))
    mesh.append(revolve(torso, scale: [figure.shoulderCm / 2, figure.chestDepthCm / 2]))
    return mesh
  }

  /// A profile (radius, y), bottom to top, turned round the y axis; `scale` stretches x and z (the torso is
  /// wider than deep).
  static func revolve(
    _ profile: [(radius: Float, y: Float)],
    scale: SIMD2<Float> = [1, 1],
  ) -> Mesh {
    Mesh.grid(rows: profile.count - 1, columns: columns, wraps: true) { i, j in
      // θ = 0 at the back, turning counterclockwise from above.
      let theta = 2 * .pi * Float(j) / Float(columns)
      let (rho, y) = profile[i]
      let position = SIMD3<Float>(scale.x * rho * sin(theta), y, -scale.y * rho * cos(theta))
      return (position: position, uv: .zero)
    }
  }
}
