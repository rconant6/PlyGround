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

  var overBand: Path {
    let om = overMove
    return band(from: om.bottom, to: om.top)
  }  // the area the top strand covers, closed: used to hide what's under it
  var overSides: Path {
    let om = overMove
    return sides(from: om.bottom, to: om.top)
  }  // its two edges
  var underSides: Path {
    let um = underMove
    return sides(from: um.bottom, to: um.top)
  }  // the lower strand's two edges
  var dots: [CGPoint] {
    guard cable.purled else { return [] }

    let cell = rect.width / CGFloat(cable.span)
    return underMove.top.map { x in
      CGPoint(x: at(x, top: true).x + cell * 0.5, y: rect.minY + rect.height * 0.2)
    }
  }  // one per purled stitch;

  private var overMove: (bottom: Range<Int>, top: Range<Int>) {
    switch cable.cross {
    case .front:
      (bottom: cable.under..<cable.span, top: 0..<cable.over)
    case .back:
      (bottom: 0..<cable.over, top: cable.under..<cable.span)
    }
  }  // cells it starts and ends in
  private var underMove: (bottom: Range<Int>, top: Range<Int>) {
    switch cable.cross {
    case .front:
      (bottom: 0..<cable.under, top: cable.over..<cable.span)
    case .back:
      (bottom: cable.over..<cable.span, top: 0..<cable.under)
    }
  }

  private func at(_ x: Int, top: Bool) -> CGPoint {
    let cgX = rect.minX + rect.width * CGFloat(x) / CGFloat(cable.span)
    let y = top ? rect.minY : rect.maxY

    return CGPoint(x: cgX, y: y)
  }
  private func band(from bottom: Range<Int>, to top: Range<Int>) -> Path {
    var p = Path()

    p.move(to: at(bottom.lowerBound, top: false))
    p.addLine(to: at(top.lowerBound, top: true))
    p.addLine(to: at(top.upperBound, top: true))
    p.addLine(to: at(bottom.upperBound, top: false))
    p.closeSubpath()

    return p
  }
  private func sides(from bottom: Range<Int>, to top: Range<Int>) -> Path {
    var p = Path()

    p.move(to: at(bottom.lowerBound, top: false))
    p.addLine(to: at(top.lowerBound, top: true))

    p.move(to: at(top.upperBound, top: true))
    p.addLine(to: at(bottom.upperBound, top: false))

    return p
  }
}
