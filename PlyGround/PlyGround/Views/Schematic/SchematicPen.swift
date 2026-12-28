//
//  SchematicPen.swift
//  PlyGround
//
//  Created by Randy Conant on 12/13/26.
//
import PlyCore
import SwiftUI

/// The marks every schematic shares, so the templates look like one app. Carries the units: every conversion
/// goes through PlyCore's Units.
struct SchematicPen {
  let units: Units

  /// Clear space around the whole drawing.
  static let pad: CGFloat = 16
  /// Space right of the shape (the up label) and below it (the across label).
  static let labelRoom = CGSize(width: 90, height: 40)
  /// Half the length of the tick across a dimension line's end.
  static let tick: CGFloat = 5
  /// Below about one stitch width (10 / 18 ≈ 0.56 cm at worsted, from Gauge.stitchWidthCm),
  /// the gap between asked and knitted size isn't worth pointing out.
  static let showTargetOver = 0.5  // cm

  // Shadings are computed, not stored: GraphicsContext.Shading isn't Sendable, so a stored
  // static would be a Swift 6 error, and making one per draw costs nothing.
  /// The knitted fabric.
  static var fabric: GraphicsContext.Shading { .color(.accentColor.opacity(0.12)) }
  /// Garter borders.
  static var garter: GraphicsContext.Shading { .color(.accentColor.opacity(0.28)) }
  /// A rib brim: darker than garter, so the two read as different stitches.
  static var rib: GraphicsContext.Shading { .color(.accentColor.opacity(0.45)) }
  static var outline: GraphicsContext.Shading { .color(.primary.opacity(0.6)) }

  /// The largest rect with the piece's proportions that leaves room for the labels.
  func fit(_ canvas: CGSize, extentCm: CGSize) -> CGRect {
    let room = CGSize(
      width: max(1, canvas.width - 2 * Self.pad - Self.labelRoom.width),
      height: max(1, canvas.height - 2 * Self.pad - Self.labelRoom.height),
    )
    // points per cm, the same on both axes so the shape keeps its real proportions
    let scale = min(room.width / extentCm.width, room.height / extentCm.height)
    let w = extentCm.width * scale
    let h = extentCm.height * scale
    return CGRect(x: Self.pad, y: Self.pad + (room.height - h) / 2, width: w, height: h)
  }

  /// A dimension line under `r`, its label below the middle.
  func across(_ ctx: inout GraphicsContext, _ r: CGRect, _ label: Text) {
    let y = r.maxY + 10
    ctx.stroke(
      dimensionLine(from: CGPoint(x: r.minX, y: y), to: CGPoint(x: r.maxX, y: y)),
      with: .color(.secondary),
      lineWidth: 1,
    )
    ctx.draw(label, at: CGPoint(x: r.midX, y: y + 4), anchor: .top)
  }

  /// A dimension line right of `r`, its label beside the middle.
  func up(_ ctx: inout GraphicsContext, _ r: CGRect, _ label: Text) {
    let x = r.maxX + 10
    ctx.stroke(
      dimensionLine(from: CGPoint(x: x, y: r.minY), to: CGPoint(x: x, y: r.maxY)),
      with: .color(.secondary),
      lineWidth: 1,
    )
    ctx.draw(label, at: CGPoint(x: x + 6, y: r.midY), anchor: .leading)
  }

  /// A straight line with a short tick across each end.
  func dimensionLine(from a: CGPoint, to b: CGPoint) -> Path {
    var p = Path()
    p.move(to: a)
    p.addLine(to: b)
    let across =
      a.x == b.x ? CGSize(width: Self.tick, height: 0) : CGSize(width: 0, height: Self.tick)
    for end in [a, b] {
      p.move(to: CGPoint(x: end.x - across.width, y: end.y - across.height))
      p.addLine(to: CGPoint(x: end.x + across.width, y: end.y + across.height))
    }
    return p
  }

  /// "20.3 cm", with "(asked 20 cm)" in grey under it when rounding moved the size.
  /// `suffix` follows the knitted size: " around" for a tube, so the flat width isn't mistaken for it.
  func dimension(_ knitCm: Double, target targetCm: Double, suffix: String = "") -> Text {
    let knit = Text(length(knitCm) + suffix).font(.callout.monospacedDigit())
    guard abs(knitCm - targetCm) > Self.showTargetOver else { return knit }
    return Text(
      "\(knit)\n\(Text("asked \(length(targetCm))").foregroundStyle(.secondary).font(.caption))"
    )
  }

  /// A cm value in the current units, 1 decimal.
  func length(_ cm: Double) -> String {
    "\(units.show(cm).formatted(.number.precision(.fractionLength(0...1)))) \(units.lengthLabel)"
  }
}
