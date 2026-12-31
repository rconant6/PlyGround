//
//  CableShape.swift
//  PlyGround
//
//  Created by Randy Conant on 12/27/26.
//

import PlyCore
import SwiftUI

/// A cable's marks inside its cells, in drawing coordinates (y runs down).
struct CableShape {
  let cable: Cable
  let rect: CGRect  // the cable's cells together, already inset

  /// One strand as the chart draws it.
  struct Band {
    let area: Path  // what it covers, closed
    let sides: Path  // its two long edges
    let twisted: Bool  // shaded: its stitches are twisted
  }

  /// Bottom to top, as cable.strands.
  var bands: [Band] {
    cable.strands.map { strand in
      Band(
        area: area(of: strand),
        sides: sides(of: strand),
        twisted: cable.twisted && !strand.purled,
      )
    }
  }
  /// One per purled stitch, near the top where it ends up.
  var dots: [CGPoint] {
    let cell = rect.width / CGFloat(cable.span)
    return cable.strands.filter(\.purled).flatMap(\.to).map { x in
      CGPoint(x: at(x, top: true).x + cell * 0.5, y: rect.minY + rect.height * 0.2)
    }
  }

  /// The left edge of place x, on the rect's top or bottom.
  private func at(_ x: Int, top: Bool) -> CGPoint {
    CGPoint(
      x: rect.minX + rect.width * CGFloat(x) / CGFloat(cable.span),
      y: top ? rect.minY : rect.maxY,
    )
  }
  private func area(of strand: Cable.Strand) -> Path {
    var p = Path()

    p.move(to: at(strand.from.lowerBound, top: false))
    p.addLine(to: at(strand.to.lowerBound, top: true))
    p.addLine(to: at(strand.to.upperBound, top: true))
    p.addLine(to: at(strand.from.upperBound, top: false))
    p.closeSubpath()

    return p
  }
  private func sides(of strand: Cable.Strand) -> Path {
    var p = Path()

    p.move(to: at(strand.from.lowerBound, top: false))
    p.addLine(to: at(strand.to.lowerBound, top: true))

    p.move(to: at(strand.to.upperBound, top: true))
    p.addLine(to: at(strand.from.upperBound, top: false))

    return p
  }
}
