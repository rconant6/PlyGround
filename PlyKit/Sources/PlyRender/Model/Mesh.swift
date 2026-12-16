//
//  Mesh.swift
//  PlyKit
//
//  Created by Randy Conant on 12/15/26.
//

import simd

/// Triangles: three indices into `vertices` each. Every mesh here is built as one or more grids.
public struct Mesh: Sendable {
  public var vertices: [ModelVertex] = []
  public var indices: [UInt32] = []

  /// A (rows + 1) × (columns + 1) grid of points, two triangles per cell. `point(i, j)` gives row i's
  /// column j: its position and uv. With `wraps`, column `columns` is column 0 again (a tube's seam):
  /// its own vertex, so the uv can differ, but its normal is worked out across the seam.
  public static func grid(
    rows: Int,
    columns: Int,
    wraps: Bool,
    point: (Int, Int) -> (position: SIMD3<Float>, uv: SIMD2<Float>),
  ) -> Mesh {
    let across = columns + 1
    func k(_ i: Int, _ j: Int) -> Int { i * across + j }  // vertex (i, j)'s place in `vertices`

    // Full length from the start, written by index: the vertices are the scratch space.
    var mesh = Mesh()
    mesh.vertices = [ModelVertex](
      repeating: ModelVertex(position: .zero, normal: .zero, uv: .zero),
      count: (rows + 1) * across,
    )
    mesh.indices.reserveCapacity(rows * columns * 6)

    // Pass 1: every point's position and uv. The normals need neighbors, so they all come first.
    for i in 0...rows {  // ... is inclusive: rows + 1 rows of points
      for j in 0...columns {  // columns + 1 points per row
        let p = point(i, j)
        mesh.vertices[k(i, j)].position = p.position
        mesh.vertices[k(i, j)].uv = p.uv
      }
    }

    // Pass 2: normals, in place. Reads only positions and writes only normals, so the order doesn't
    // matter, except for the pole's fallback, which reads row i − 1's normal: already done.
    for i in 0...rows {
      for j in 0...columns {
        // The grid's two directions here, by central differences (one-sided at an open edge).
        let up = mesh.vertices[k(min(i + 1, rows), j)].position
        let down = mesh.vertices[k(max(i - 1, 0), j)].position
        // Wrapping, column `columns` counts as 0.
        let jn = wraps ? (j + 1) % columns : min(j + 1, columns)
        let jp = wraps ? (j - 1 + columns) % columns : max(j - 1, 0)
        let dI = up - down
        let dJ = mesh.vertices[k(i, jn)].position - mesh.vertices[k(i, jp)].position
        // Rows going up, columns turning counterclockwise from above: outward.
        let n = simd_cross(dI, dJ)
        // A closed top or a pole has no direction of its own: it takes the ring below's normal.
        mesh.vertices[k(i, j)].normal =
          simd_length(n) > 1e-6
          ? simd_normalize(n)
          : (i > 0 ? mesh.vertices[k(i - 1, j)].normal : [0, 1, 0])
      }
    }

    // Pass 3: two triangles per cell, appended; reserved, so no regrowth.
    for i in 0..<rows {
      for j in 0..<columns {
        let a = UInt32(k(i, j))
        let b = UInt32(k(i + 1, j))
        let c = UInt32(k(i, j + 1))
        let d = UInt32(k(i + 1, j + 1))
        mesh.indices += [a, b, c, c, b, d]
      }
    }

    return mesh
  }

  /// Adds another mesh's triangles after these.
  public mutating func append(_ other: Mesh) {
    let base = UInt32(vertices.count)
    vertices += other.vertices
    indices += other.indices.map { $0 + base }
  }

  /// The smallest box around every vertex; zero for an empty mesh.
  public var bounds: (lo: SIMD3<Float>, hi: SIMD3<Float>) {
    if self.vertices.isEmpty { return (lo: .zero, hi: .zero) }

    var lo = SIMD3<Float>(repeating: Float.infinity)
    var hi = SIMD3<Float>(repeating: -Float.infinity)
    for vert in self.vertices {
      lo = pointwiseMin(vert.position, lo)
      hi = pointwiseMax(vert.position, hi)
    }

    return (lo: lo, hi: hi)
  }
}
