//
//  MarkLayout.swift
//  PlyKit
//
//  Created by Randy Conant on 12/30/26.
//

import PlyCore

/// Where the marks for a crossing, a bobble and a wrap go on the piece.
struct MarkLayout {
  let stitchSize: SIMD2<Float>  // cm: one cell, (w, h)
  let pieceHeight: Float  // cm: crossings stay inside the piece

  // Looks, tuned by eye on a rendered sampler (to confirm), not knitting values.
  static let rowsPerStitch: Float = 0.7  // rows a crossing spreads over, per stitch
  static let crossingRows: ClosedRange<Float> = 2...4  // and its limits, in rows

  /// The bed, then its knit strands, bottom to top.
  func crossing(_ cable: Cable, left: Float, row: Int, color: UInt32) -> [MarkInstance] {
    let limits = Self.crossingRows
    let rows = min(max(Float(cable.span) * Self.rowsPerStitch, limits.lowerBound), limits.upperBound)
    let mid = (Float(row) + 0.5) * stitchSize.y
    let y0 = max(0, mid - rows * stitchSize.y * 0.5)
    let y1 = min(pieceHeight, mid + rows * stitchSize.y * 0.5)

    let bed = mark(0..<cable.span, 0..<cable.span, cable.purled ? .purlBed : .knitBed)
    let strands = cable.strands.filter { !$0.purled }.map { mark($0.from, $0.to, .strand) }

    return [bed] + strands

    func mark(_ from: Range<Int>, _ to: Range<Int>, _ look: MarkLook) -> MarkInstance {
      let fromMid = Float(from.lowerBound + from.upperBound) * 0.5
      let toMid = Float(to.lowerBound + to.upperBound) * 0.5
      let bottom = SIMD2(left + fromMid * stitchSize.x, y0)
      let top = SIMD2(left + toMid * stitchSize.x, y1)
      let width = Float(from.count) * stitchSize.x

      return MarkInstance(
        bottom: bottom,
        top: top,
        width: width,
        look: look.rawValue,
        color: color,
        count: UInt32(from.count),
      )
    }
  }

  /// A ball in the middle of its stitch, as tall as it is wide.
  func bobble(_ bobble: Bobble, left: Float, row: Int, color: UInt32) -> MarkInstance {
    // Stitches across: a look, tuned by eye (to confirm). 1.75 for the usual bobble.
    let d = stitchSize.x * (0.8 + 0.15 * Float(bobble.stitches) + 0.1 * Float(bobble.rows))
    let r = d * 0.5
    let mid = (Float(row) + 0.5) * stitchSize.y
    let x = left + stitchSize.x * 0.5

    return MarkInstance(
      bottom: SIMD2(x, mid - r),
      top: SIMD2(x, mid + r),
      width: d,
      look: MarkLook.bobble.rawValue,
      color: color,
      count: 1,
    )
  }

  /// A belt across its stitches, around the middle of the row.
  func wrap(_ wrap: Wrap, left: Float, row: Int, color: UInt32) -> MarkInstance {
    // 0.3 rows per turn: a look, tuned by eye (to confirm).
    let radius = Float(wrap.turns) * 0.3 * stitchSize.y * 0.5
    let mid = (Float(row) + 0.5) * stitchSize.y
    let y0 = mid - radius
    let y1 = mid + radius
    let width = Float(wrap.stitches) * stitchSize.x
    let x = left + width * 0.5

    return MarkInstance(
      bottom: SIMD2(x, y0),
      top: SIMD2(x, y1),
      width: width,
      look: MarkLook.wrap.rawValue,
      color: color,
      count: UInt32(wrap.turns),
    )
  }
}
